class AddResponseEventsToHookRuns < ActiveRecord::Migration[7.1]
  def change
    add_column :hook_runs, :response_events, :json, default: [], null: false
  end
end
