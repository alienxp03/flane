class TaskRun < ApplicationRecord
  RESULTS = %w[success failure skipped].freeze
  TRIGGERS = %w[auto manual].freeze
  TASK_KINDS = TaskConfig::KINDS

  belongs_to :ticket
  belongs_to :ticket_status_entry

  validates :status, presence: true, inclusion: { in: Ticket::STATUSES.values }
  validates :task_kind, presence: true, inclusion: { in: TASK_KINDS }
  validates :task_name, presence: true
  validates :trigger, presence: true, inclusion: { in: TRIGGERS }
  validates :result, presence: true, inclusion: { in: RESULTS }
  validates :started_at, presence: true

  def display_task_label
    TaskConfig.kind_label(task_kind)
  end
end
