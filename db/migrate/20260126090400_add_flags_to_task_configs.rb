class AddFlagsToTaskConfigs < ActiveRecord::Migration[8.1]
  def change
    add_column :task_configs, :flags, :text
  end
end
