module Tasks
  class TriggerService
    def initialize(status_entry)
      @status_entry = status_entry
      @ticket = status_entry.ticket
      @project = @ticket.project
    end

    def enqueue_auto
      config = resolved_config
      return unless runnable?(config)
      return if TaskRun.where(ticket_status_entry: @status_entry, trigger: "auto").exists?

      TaskRunnerJob.perform_later(
        @status_entry.id,
        trigger: "auto",
        task_kind: TaskConfig::KIND_STATUS,
        task_name: @status_entry.status
      )
    end

    def enqueue_manual
      config = resolved_config
      return [ false, "No task configured for this status." ] unless runnable?(config)

      TaskRunnerJob.perform_later(
        @status_entry.id,
        trigger: "manual",
        task_kind: TaskConfig::KIND_STATUS,
        task_name: @status_entry.status
      )
      [ true, nil ]
    end

    def enqueue_custom(name)
      config = resolved_custom_config(name)
      return [ false, "No task configured for this action." ] unless runnable?(config)

      TaskRunnerJob.perform_later(
        @status_entry.id,
        trigger: "manual",
        task_kind: TaskConfig::KIND_CUSTOM,
        task_name: name
      )
      [ true, nil ]
    end

    private

    def resolved_config
      TaskConfig.effective_for(project: @project, status: @status_entry.status)
    end

    def resolved_custom_config(name)
      TaskConfig.effective_custom_for(project: @project, name: name)
    end

    def runnable?(config)
      return false if config.nil?
      return false unless config.runnable?

      true
    end
  end
end
