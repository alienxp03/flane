class AddUsageToHookRuns < ActiveRecord::Migration[7.1]
  def change
    add_column :hook_runs, :usage, :json, default: {}, null: false
  end
end
