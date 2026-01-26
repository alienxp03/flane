class AddFlagsToHookConfigs < ActiveRecord::Migration[8.1]
  def change
    add_column :hook_configs, :flags, :text
  end
end
