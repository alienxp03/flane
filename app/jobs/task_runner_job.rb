class TaskRunnerJob < ApplicationJob
  queue_as :default

  def perform(status_entry_id, trigger: "auto")
    status_entry = TicketStatusEntry.find(status_entry_id)
    Tasks::Runner.new(status_entry, trigger: trigger).call
  end
end
