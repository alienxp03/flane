class AddHookUsageTotalsToTickets < ActiveRecord::Migration[7.1]
  def change
    add_column :tickets, :hook_usage_totals, :json, default: {}, null: false
  end
end
