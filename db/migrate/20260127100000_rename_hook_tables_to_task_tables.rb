class RenameHookTablesToTaskTables < ActiveRecord::Migration[8.1]
  def up
    if table_exists?(:hook_configs) && !table_exists?(:task_configs)
      rename_table :hook_configs, :task_configs
    end

    if table_exists?(:hook_runs) && !table_exists?(:task_runs)
      rename_table :hook_runs, :task_runs
    end

    if column_exists?(:tickets, :hook_usage_totals) && !column_exists?(:tickets, :task_usage_totals)
      rename_column :tickets, :hook_usage_totals, :task_usage_totals
    end

    rename_hook_indexes
  end

  def down
    rename_task_indexes(reverse: true)

    if column_exists?(:tickets, :task_usage_totals) && !column_exists?(:hook_usage_totals)
      rename_column :tickets, :task_usage_totals, :hook_usage_totals
    end

    if table_exists?(:task_runs) && !table_exists?(:hook_runs)
      rename_table :task_runs, :hook_runs
    end

    if table_exists?(:task_configs) && !table_exists?(:hook_configs)
      rename_table :task_configs, :hook_configs
    end
  end

  private

  def rename_hook_indexes
    rename_index_if_exists(:task_configs, "index_hook_configs_on_project_id_and_status", "index_task_configs_on_project_id_and_status")
    rename_index_if_exists(:task_configs, "index_hook_configs_on_project_id", "index_task_configs_on_project_id")
    rename_index_if_exists(:task_runs, "index_hook_runs_on_ticket_id_and_ticket_status_entry_id", "index_task_runs_on_ticket_id_and_ticket_status_entry_id")
    rename_index_if_exists(:task_runs, "index_hook_runs_on_ticket_id", "index_task_runs_on_ticket_id")
    rename_index_if_exists(:task_runs, "index_hook_runs_on_ticket_status_entry_id", "index_task_runs_on_ticket_status_entry_id")
  end

  def rename_task_indexes(reverse: false)
    if reverse
      rename_index_if_exists(:hook_configs, "index_task_configs_on_project_id_and_status", "index_hook_configs_on_project_id_and_status")
      rename_index_if_exists(:hook_configs, "index_task_configs_on_project_id", "index_hook_configs_on_project_id")
      rename_index_if_exists(:hook_runs, "index_task_runs_on_ticket_id_and_ticket_status_entry_id", "index_hook_runs_on_ticket_id_and_ticket_status_entry_id")
      rename_index_if_exists(:hook_runs, "index_task_runs_on_ticket_id", "index_hook_runs_on_ticket_id")
      rename_index_if_exists(:hook_runs, "index_task_runs_on_ticket_status_entry_id", "index_hook_runs_on_ticket_status_entry_id")
    end
  end

  def rename_index_if_exists(table, from, to)
    return unless index_exists_by_name?(table, from)
    return if index_exists_by_name?(table, to)

    rename_index table, from, to
  end

  def index_exists_by_name?(table, name)
    ActiveRecord::Base.connection.indexes(table).any? { |index| index.name == name }
  end
end
