require "json"
require "open3"
require "ostruct"
require "pty"

module Tasks
  class Runner
    def initialize(status_entry, trigger: "auto", task_kind: TaskConfig::KIND_STATUS, task_name: nil)
      @status_entry = status_entry
      @ticket = status_entry.ticket
      @project = @ticket.project
      @trigger = trigger
      @task_kind = task_kind.presence || TaskConfig::KIND_STATUS
      @task_name = task_name
    end

    def call
      config = resolve_task_config
      unless runnable?(config)
        message = @task_kind == TaskConfig::KIND_CUSTOM ? "Task not configured for this action." : "Task not configured for this status."
        return create_run(result: "skipped", error_message: message, config: config)
      end

      resolution = resolve_working_dir
      if resolution[:error].present?
        return create_run(result: "skipped", error_message: resolution[:error], config: config)
      end
      @working_dir = resolution[:path]

      command, env, instruction_override = command_for(config)
      started_at = Time.current
      run = TaskRun.create!(
        ticket: @ticket,
        ticket_status_entry: @status_entry,
        status: @status_entry.status,
        task_kind: @task_kind,
        task_name: @task_name,
        agent_provider: config.agent_provider,
        agent_model: config.agent_model,
        trigger: @trigger,
        started_at: started_at,
        result: "failure"
      )

      instruction = instruction_override.nil? ? config.instruction.to_s : instruction_override
      stdout, stderr, status = execute(command, env, instruction, @working_dir)
      finished_at = Time.current
      logs = [ stdout, stderr ].reject(&:blank?).join("\n")
      response_events = parse_response_events(logs)
      usage = extract_usage(response_events)
      result = status.success? ? "success" : "failure"
      run.update!(
        finished_at: finished_at,
        duration_seconds: (finished_at - started_at).round,
        result: result,
        logs: logs,
        response_events: response_events,
        usage: usage || {},
        error_message: (status.success? ? nil : stderr.presence || "Task command failed.")
      )
      apply_response_effects(config, response_events, usage, success: result == "success")
      broadcast_completion(run)
      run
    rescue StandardError => e
      run = create_run(result: "failure", error_message: e.message)
      broadcast_completion(run)
      run
    end

    private

    def runnable?(config)
      return false if config.nil?
      return false unless config.runnable?

      true
    end

    def resolve_task_config
      if @task_kind == TaskConfig::KIND_CUSTOM
        return nil if @task_name.to_s.strip.empty?

        TaskConfig.effective_custom_for(project: @project, name: @task_name)
      else
        @task_name ||= @status_entry.status
        TaskConfig.effective_for(project: @project, status: @status_entry.status)
      end
    end

    def create_run(result:, error_message: nil, config: nil)
      TaskRun.create!(
        ticket: @ticket,
        ticket_status_entry: @status_entry,
        status: @status_entry.status,
        task_kind: @task_kind,
        task_name: @task_name || @status_entry.status,
        agent_provider: config&.agent_provider,
        agent_model: config&.agent_model,
        trigger: @trigger,
        started_at: Time.current,
        finished_at: Time.current,
        duration_seconds: 0,
        result: result,
        error_message: error_message
      )
    end

    def broadcast_completion(run)
      return if run.result == "skipped"

      payload = {
        task_run_id: run.id,
        ticket_id: @ticket.id,
        ticket_title: @ticket.title,
        result: run.result,
        status: run.status,
        task_kind: run.task_kind,
        task_name: run.task_name
      }

      ActionCable.server.broadcast("task_notifications_ticket_#{@ticket.id}", payload)
      ActionCable.server.broadcast("task_notifications", payload)
    end

    def command_for(config)
      provider = config.agent_provider.to_s.strip
      env = {}
      if AiAgent.built_in_provider?(provider)
        command = provider
      else
        custom = AgentProvider.find_by(name: provider)
        command = custom&.command.to_s
        env.merge!(custom&.env_vars || {})
      end

      flags = config.flags.to_s.strip
      case provider
      when "codex"
        env["SELECTED_MODEL"] = config.agent_model.to_s
        env["FLAGS"] = flags
        env["TASK_INSTRUCTION"] = config.instruction.to_s
        env["TICKET_TITLE"] = @ticket.title.to_s
        env["TICKET_DESCRIPTION"] = @ticket.description.to_s
        env["TICKET_CRITERIA"] = @ticket.acceptance_criteria.to_s
        command = <<~'CMD'.strip
          codex exec --model $SELECTED_MODEL $FLAGS --json "$TASK_INSTRUCTION \
            Title: $TICKET_TITLE \
            Description: $TICKET_DESCRIPTION \
            Acceptance Criteria: $TICKET_CRITERIA"
        CMD
        return [ command, env, "" ]
      when "claude"
        env["MODEL"] = config.agent_model.to_s
        env["FLAGS"] = flags
        env["PROMPT"] = build_prompt(config)
        command = 'claude --output-format json --model $MODEL $FLAGS --print "$PROMPT"'
        return [ command, env, "" ]
      end

      command = [ command, flags.presence ].compact.join(" ")

      [ command, env, nil ]
    end

    def build_prompt(config)
      instruction = config.instruction.to_s
      [
        instruction.presence,
        "Title: #{@ticket.title}",
        "Description: #{@ticket.description}",
        "Acceptance Criteria: #{@ticket.acceptance_criteria}"
      ].compact.join("\n")
    end

    def parse_response_events(output)
      events = []
      output.to_s.each_line do |line|
        candidate = line.strip
        next if candidate.empty?
        next unless candidate.start_with?("{") && candidate.end_with?("}")

        begin
          events << JSON.parse(candidate)
        rescue JSON::ParserError
          next
        end
      end
      events
    end

    def extract_usage(events)
      events.reverse_each do |event|
        usage = event["usage"]
        return usage if usage.is_a?(Hash)
      end
      nil
    end

    def apply_response_effects(config, response_events, usage, success:)
      if config&.custom_kind? && config.name == "refine"
        return unless success

        apply_refine_response(response_events)
      elsif config&.status_kind? && config.agent_provider.to_s == "codex"
        agent_texts = extract_agent_messages(response_events)
        if agent_texts.any?
          @ticket.update!(description: agent_texts.join("\n\n"))
        end
      end

      return if usage.blank?

      update_ticket_usage_totals(usage_tracking_key, usage)
    end

    def extract_agent_messages(events)
      events.filter_map do |event|
        next unless event["type"] == "item.completed"
        item = event["item"]
        next unless item.is_a?(Hash) && item["type"] == "agent_message"

        text = item["text"].to_s.strip
        text.presence
      end
    end

    def extract_text_payloads(events)
      texts = []
      events.each do |event|
        if event["type"] == "item.completed"
          item = event["item"]
          if item.is_a?(Hash) && item["type"] == "agent_message"
            texts << item["text"]
          end
        elsif event["content"].is_a?(Array)
          event["content"].each do |content_item|
            next unless content_item.is_a?(Hash)
            next unless content_item["type"] == "text"

            texts << content_item["text"]
          end
        elsif event["text"].is_a?(String)
          texts << event["text"]
        end
      end

      texts.map { |text| text.to_s.strip }.reject(&:blank?)
    end

    def apply_refine_response(response_events)
      payload = extract_refine_payload(response_events)
      return if payload.blank?

      updates = {}
      title = (payload["title"] || payload["Title"]).to_s.strip
      description = (payload["description"] || payload["Description"]).to_s.strip
      criteria = (payload["acceptance_criteria"] || payload["acceptanceCriteria"]).to_s.strip

      updates[:title] = title if title.present?
      updates[:acceptance_criteria] = criteria if criteria.present?
      if description.present?
        existing = @ticket.description.to_s.strip
        updates[:description] = [existing, description].reject(&:blank?).join("\n\n")
      end

      @ticket.update!(updates) if updates.any?
    end

    def extract_refine_payload(response_events)
      response_events.each do |event|
        next unless event.is_a?(Hash)

        if refine_payload?(event)
          return event.slice("title", "description", "acceptance_criteria")
        end
      end

      extract_text_payloads(response_events).each do |text|
        payload = parse_json_payload(text)
        return payload if payload.is_a?(Hash)
      end
      nil
    end

    def refine_payload?(payload)
      payload.key?("title") || payload.key?("Title") ||
        payload.key?("description") || payload.key?("Description") ||
        payload.key?("acceptance_criteria") || payload.key?("acceptanceCriteria")
    end

    def parse_json_payload(text)
      candidate = text.to_s.strip
      return nil if candidate.empty?

      if candidate.start_with?("{") && candidate.end_with?("}")
        return JSON.parse(candidate)
      end

      fenced = candidate.match(/```json\s*(\{.*?\})\s*```/m)
      if fenced
        return JSON.parse(fenced[1])
      end

      inline = candidate.match(/(\{.*\})/m)
      return JSON.parse(inline[1]) if inline

      nil
    rescue JSON::ParserError
      nil
    end

    def update_ticket_usage_totals(key, usage)
      totals = @ticket.task_usage_totals || {}
      usage_key = key.to_s
      status_totals = totals[usage_key] || {}

      usage.each do |key, value|
        next unless value.is_a?(Numeric)

        status_totals[key] = status_totals.fetch(key, 0) + value
      end

      totals[usage_key] = status_totals
      @ticket.update!(task_usage_totals: totals)
    end

    def usage_tracking_key
      return @task_name.to_s if @task_kind == TaskConfig::KIND_CUSTOM

      @status_entry.status.to_s
    end

    def execute(command, env, instruction, working_dir)
      return [ "", "Missing command for provider.", OpenStruct.new(success?: false) ] if command.blank?

      Dir.chdir(working_dir) do
        stdout, stderr, status = Open3.capture3(env, command, stdin_data: instruction)
        if !status.success? && stderr.to_s.include?("stdin is not a terminal")
          pty_stdout, pty_status = execute_with_pty(command, env, instruction)
          return [ pty_stdout, "", pty_status ]
        end
        [ stdout, stderr, status ]
      end
    end

    def execute_with_pty(command, env, instruction)
      output = +""
      status = nil
      PTY.spawn(env, command) do |reader, writer, pid|
        if instruction.present?
          writer.write(instruction)
          writer.write("\n") unless instruction.end_with?("\n")
        end
        writer.close
        begin
          reader.each { |line| output << line }
        rescue Errno::EIO
          # PTY raises EIO on EOF; ignore.
        end
        _, status = Process.wait2(pid)
      end
      [ output, status ]
    end

    def resolve_working_dir
      return { error: "Project is not a git worktree." } unless git_worktree?(@project.path)

      branch = current_branch(@project.path)
      return { error: "Unable to determine current branch." } if branch.blank?

      if main_branch?(branch) || detached_head?(branch)
        worktree_path = File.join(@project.path, "worktree")
        return { error: "Worktree path exists but is not a git worktree." } if File.exist?(worktree_path) && !git_worktree?(worktree_path)

        if git_worktree?(worktree_path)
          ensure_branch_in_worktree(worktree_path)
          return { path: worktree_path }
        end

        create_worktree(worktree_path)
        return { path: worktree_path }
      end

      { path: @project.path }
    rescue StandardError => e
      { error: e.message }
    end

    def git_worktree?(path)
      Dir.chdir(path) do
        system("git", "rev-parse", "--is-inside-work-tree", out: File::NULL, err: File::NULL)
      end
    rescue StandardError
      false
    end

    def current_branch(path)
      Dir.chdir(path) do
        `git rev-parse --abbrev-ref HEAD`.strip
      end
    rescue StandardError
      ""
    end

    def main_branch?(branch)
      branch == "main" || branch == "master"
    end

    def detached_head?(branch)
      branch == "HEAD"
    end

    def ensure_branch_in_worktree(path)
      branch = current_branch(path)
      return unless main_branch?(branch) || detached_head?(branch)

      new_branch = unique_branch_name
      Dir.chdir(path) do
        system("git", "switch", "-c", new_branch, out: File::NULL, err: File::NULL)
      end
    end

    def create_worktree(path)
      new_branch = unique_branch_name
      Dir.chdir(@project.path) do
        system("git", "worktree", "add", "-b", new_branch, path, out: File::NULL, err: File::NULL)
      end
    end

    def unique_branch_name
      "hook-#{@ticket.id}-#{@status_entry.sequence}-#{Time.current.to_i}"
    end
  end
end
