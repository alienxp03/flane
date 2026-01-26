class TaskConfig < ApplicationRecord
  belongs_to :project, optional: true

  validates :status, presence: true, inclusion: { in: Ticket::STATUSES.values }
  validates :project_id, uniqueness: { scope: :status, message: "already configured for this status" }, allow_nil: true
  validate :global_status_unique, if: -> { project_id.nil? }

  scope :global, -> { where(project_id: nil) }

  def self.effective_for(project:, status:)
    where(project_id: project.id, status: status).first || global.where(status: status).first
  end

  def display_status
    status.tr("_", " ").split.map(&:capitalize).join(" ")
  end

  private

  def global_status_unique
    if TaskConfig.where(project_id: nil, status: status).where.not(id: id).exists?
      errors.add(:status, "already configured globally")
    end
  end
end
