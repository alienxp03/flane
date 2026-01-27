module Tasks
  class TriggerService
    DEFAULT_TASK_BY_STATUS = {
      Ticket::STATUSES[:backlog] => TaskConfig::KIND_PLAN,
      Ticket::STATUSES[:in_progress] => TaskConfig::KIND_EXECUTE,
      Ticket::STATUSES[:review] => TaskConfig::KIND_REVIEW
    }.freeze

    def initialize(status_entry)
      @status_entry = status_entry
      @ticket = status_entry.ticket
    end

    def enqueue_auto
      task_kind = self.class.default_task_for(@status_entry.status)
      return if task_kind.nil?
      return unless allowed_for_status?(task_kind)

      config = resolved_config(task_kind)
      return unless runnable?(config)
      return if TaskRun.where(ticket_status_entry: @status_entry, trigger: "auto", task_kind: task_kind).exists?

      enqueue(task_kind, trigger: "auto")
    end

    def enqueue_manual(task_kind = nil)
      task_kind = task_kind.presence || self.class.default_task_for(@status_entry.status)
      return [ false, "No task configured for this status." ] if task_kind.nil?
      return [ false, "Task not allowed for this status." ] unless allowed_for_status?(task_kind)

      config = resolved_config(task_kind)
      return [ false, "No task configured for this action." ] unless runnable?(config)

      enqueue(task_kind, trigger: "manual")
      [ true, nil ]
    end

    def self.default_task_for(status)
      DEFAULT_TASK_BY_STATUS[status.to_s]
    end

    def self.allowed_task_kinds_for(status)
      status = status.to_s
      return [] if [Ticket::STATUSES[:completed], Ticket::STATUSES[:cancelled]].include?(status)

      allowed = [TaskConfig::KIND_PLAN]
      allowed << TaskConfig::KIND_EXECUTE if status == Ticket::STATUSES[:in_progress]
      allowed << TaskConfig::KIND_REVIEW if status == Ticket::STATUSES[:review]
      allowed
    end

    private

    def enqueue(task_kind, trigger:)
      TaskRunnerJob.perform_later(
        @status_entry.id,
        trigger: trigger,
        task_kind: task_kind,
        task_name: task_kind
      )
    end

    def resolved_config(task_kind)
      TaskConfig.for_kind(task_kind)
    end

    def runnable?(config)
      return false if config.nil?
      return false unless config.runnable?

      true
    end

    def allowed_for_status?(task_kind)
      self.class.allowed_task_kinds_for(@status_entry.status).include?(task_kind)
    end
  end
end
