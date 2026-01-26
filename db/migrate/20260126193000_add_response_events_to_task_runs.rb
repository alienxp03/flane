class AddResponseEventsToTaskRuns < ActiveRecord::Migration[7.1]
  def change
    add_column :task_runs, :response_events, :json, default: [], null: false
  end
end
