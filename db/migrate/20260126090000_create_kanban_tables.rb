class CreateKanbanTables < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.string :name, null: false
      t.string :path, null: false
      t.text :description
      t.string :default_agent_provider
      t.string :default_agent_model
      t.timestamps
    end
    add_index :projects, :path, unique: true

    create_table :tickets do |t|
      t.references :project, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.text :acceptance_criteria
      t.string :priority, null: false
      t.string :status, null: false
      t.integer :position
      t.string :agent_provider
      t.string :agent_model
      t.timestamps
    end
    add_index :tickets, [ :project_id, :status, :position ]

    create_table :tags do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :tags, :name, unique: true

    create_table :ticket_tags do |t|
      t.references :ticket, null: false, foreign_key: true
      t.references :tag, null: false, foreign_key: true
      t.timestamps
    end
    add_index :ticket_tags, [ :ticket_id, :tag_id ], unique: true

    create_table :agent_providers do |t|
      t.string :name, null: false
      t.string :command, null: false
      t.json :env_vars, null: false, default: {}
      t.timestamps
    end
    add_index :agent_providers, :name, unique: true

    create_table :hook_configs do |t|
      t.references :project, foreign_key: true
      t.string :status, null: false
      t.boolean :enabled, null: false, default: false
      t.string :agent_provider
      t.string :agent_model
      t.text :instruction
      t.timestamps
    end
    add_index :hook_configs, [ :project_id, :status ]

    create_table :ticket_status_entries do |t|
      t.references :ticket, null: false, foreign_key: true
      t.string :status, null: false
      t.integer :sequence, null: false
      t.datetime :entered_at, null: false
      t.timestamps
    end
    add_index :ticket_status_entries, [ :ticket_id, :sequence ], unique: true

    create_table :hook_runs do |t|
      t.references :ticket, null: false, foreign_key: true
      t.references :ticket_status_entry, null: false, foreign_key: true
      t.string :status, null: false
      t.string :agent_provider
      t.string :agent_model
      t.string :trigger, null: false
      t.datetime :started_at, null: false
      t.datetime :finished_at
      t.integer :duration_seconds
      t.string :result, null: false
      t.text :logs
      t.text :error_message
      t.timestamps
    end
    add_index :hook_runs, [ :ticket_id, :ticket_status_entry_id ]
  end
end
