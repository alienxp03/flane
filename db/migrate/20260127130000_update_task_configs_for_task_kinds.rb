class UpdateTaskConfigsForTaskKinds < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :task_configs, :projects if foreign_key_exists?(:task_configs, :projects)

    if index_exists?(:task_configs, [ :project_id, :status ])
      remove_index :task_configs, column: [ :project_id, :status ]
    end
    remove_index :task_configs, column: :project_id if index_exists?(:task_configs, :project_id)

    remove_column :task_configs, :project_id, :integer
    remove_column :task_configs, :status, :string
    remove_column :task_configs, :name, :string

    change_column_default :task_configs, :kind, from: "status", to: "plan"
    add_index :task_configs, :kind, unique: true

    change_column_default :task_runs, :task_kind, from: "status", to: "plan"
  end
end
