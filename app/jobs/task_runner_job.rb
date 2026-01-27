class TaskRunnerJob < ApplicationJob
  queue_as :default

  def perform(status_entry_id, trigger: "auto", task_kind: TaskConfig::KIND_STATUS, task_name: nil)
    status_entry = TicketStatusEntry.find(status_entry_id)
    Tasks::Runner.new(status_entry, trigger: trigger, task_kind: task_kind, task_name: task_name).call
  end
end
