class AddCustomTaskActions < ActiveRecord::Migration[8.1]
  class TaskRun < ApplicationRecord
    self.table_name = "task_runs"
  end

  def up
    change_column_null :task_configs, :status, true
    add_column :task_configs, :kind, :string, null: false, default: "status"
    add_column :task_configs, :name, :string

    add_column :task_runs, :task_kind, :string, null: false, default: "status"
    add_column :task_runs, :task_name, :string

    TaskRun.reset_column_information
    TaskRun.where(task_name: nil).update_all("task_name = status")
    change_column_null :task_runs, :task_name, false
  end

  def down
    change_column_null :task_runs, :task_name, true
    remove_column :task_runs, :task_name
    remove_column :task_runs, :task_kind

    remove_column :task_configs, :name
    remove_column :task_configs, :kind
    change_column_null :task_configs, :status, false
  end
end
