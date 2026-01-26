class TicketStatusEntry < ApplicationRecord
  belongs_to :ticket
  has_many :task_runs, dependent: :destroy

  validates :status, presence: true, inclusion: { in: Ticket::STATUSES.values }
  validates :sequence, presence: true, numericality: { greater_than: 0 }
  validates :entered_at, presence: true

  before_validation :assign_entry_metadata, on: :create
  after_create :enqueue_auto_task

  def self.record!(ticket:, status:)
    create!(ticket: ticket, status: status)
  end

  private

  def assign_entry_metadata
    self.entered_at ||= Time.current
    self.sequence ||= (ticket.ticket_status_entries.maximum(:sequence) || 0) + 1
  end

  def enqueue_auto_task
    Tasks::TriggerService.new(self).enqueue_auto
  end
end
