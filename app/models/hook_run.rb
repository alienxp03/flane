class HookRun < ApplicationRecord
  RESULTS = %w[success failure skipped].freeze
  TRIGGERS = %w[auto manual].freeze

  belongs_to :ticket
  belongs_to :ticket_status_entry

  validates :status, presence: true, inclusion: { in: Ticket::STATUSES.values }
  validates :trigger, presence: true, inclusion: { in: TRIGGERS }
  validates :result, presence: true, inclusion: { in: RESULTS }
  validates :started_at, presence: true

end
