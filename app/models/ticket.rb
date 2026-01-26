class Ticket < ApplicationRecord
  STATUSES = {
    backlog: "backlog",
    ready: "ready",
    in_progress: "in_progress",
    testing: "testing",
    review: "review",
    completed: "completed",
    cancelled: "cancelled"
  }.freeze

  PRIORITIES = {
    p0: "p0",
    p1: "p1",
    p2: "p2",
    p3: "p3"
  }.freeze

  belongs_to :project
  has_many :ticket_tags, dependent: :destroy
  has_many :tags, through: :ticket_tags
  has_many :ticket_status_entries, dependent: :destroy
  has_many :hook_runs, dependent: :destroy

  enum :status, STATUSES, prefix: true
  enum :priority, PRIORITIES, prefix: true

  validates :title, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES.values }
  validates :priority, presence: true, inclusion: { in: PRIORITIES.values }

  before_validation :set_defaults, on: :create
  after_create :record_initial_status_entry
  after_update :record_status_entry, if: :saved_change_to_status?

  scope :ordered_for_column, lambda {
    order(Arel.sql("CASE WHEN position IS NULL THEN 1 ELSE 0 END, position ASC, created_at ASC"))
  }

  def display_status
    status.tr("_", " ").split.map(&:capitalize).join(" ")
  end

  def display_priority
    priority&.upcase
  end

  private

  def set_defaults
    self.status ||= STATUSES[:backlog]
    self.priority ||= PRIORITIES[:p2]
  end

  def record_initial_status_entry
    TicketStatusEntry.record!(ticket: self, status: status)
  end

  def record_status_entry
    TicketStatusEntry.record!(ticket: self, status: status)
  end
end
