class AddUsageToTaskRuns < ActiveRecord::Migration[7.1]
  def change
    add_column :task_runs, :usage, :json, default: {}, null: false
  end
end
