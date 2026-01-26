class AddTaskUsageTotalsToTickets < ActiveRecord::Migration[7.1]
  def change
    add_column :tickets, :task_usage_totals, :json, default: {}, null: false
  end
end
