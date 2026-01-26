module Hooks
  class TriggerService
    def initialize(status_entry)
      @status_entry = status_entry
      @ticket = status_entry.ticket
      @project = @ticket.project
    end

    def enqueue_auto
      config = resolved_config
      return unless runnable?(config)
      return if HookRun.where(ticket_status_entry: @status_entry, trigger: "auto").exists?

      HookRunnerJob.perform_later(@status_entry.id, trigger: "auto")
    end

    def enqueue_manual
      config = resolved_config
      return [ false, "No hook configured for this status." ] unless runnable?(config)

      HookRunnerJob.perform_later(@status_entry.id, trigger: "manual")
      [ true, nil ]
    end

    private

    def resolved_config
      HookConfig.effective_for(project: @project, status: @status_entry.status)
    end

    def runnable?(config)
      return false if config.nil?
      return false unless config.enabled?
      return false if config.instruction.to_s.strip.empty?

      true
    end
  end
end
