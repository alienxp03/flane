class TaskConfig < ApplicationRecord
  KIND_STATUS = "status"
  KIND_CUSTOM = "custom"
  CUSTOM_ACTIONS = [
    {
      key: "refine",
      label: "Refine",
      description: "Refine the ticket content and append improvements."
    }
  ].freeze

  belongs_to :project, optional: true

  before_validation :normalize_kind
  before_validation :clear_unused_fields

  validates :kind, presence: true, inclusion: { in: [KIND_STATUS, KIND_CUSTOM] }
  validates :status, presence: true, inclusion: { in: Ticket::STATUSES.values }, if: :status_kind?
  validates :name, presence: true, inclusion: { in: CUSTOM_ACTIONS.map { |item| item[:key] } }, if: :custom_kind?
  validate :unique_for_scope

  scope :global, -> { where(project_id: nil) }
  scope :status_configs, -> { where(kind: KIND_STATUS) }
  scope :custom_configs, -> { where(kind: KIND_CUSTOM) }

  def self.effective_for(project:, status:)
    status_configs.where(project_id: project.id, status: status).first ||
      global.status_configs.where(status: status).first
  end

  def self.effective_custom_for(project:, name:)
    custom_configs.where(project_id: project.id, name: name).first ||
      global.custom_configs.where(name: name).first
  end

  def self.custom_action_label(name)
    action = CUSTOM_ACTIONS.find { |item| item[:key].to_s == name.to_s }
    return action[:label] if action

    name.to_s.tr("_", " ").split.map(&:capitalize).join(" ")
  end

  def self.custom_action_description(name)
    action = CUSTOM_ACTIONS.find { |item| item[:key].to_s == name.to_s }
    action ? action[:description] : nil
  end

  def self.custom_action_keys
    CUSTOM_ACTIONS.map { |item| item[:key] }
  end

  def self.custom_actions
    CUSTOM_ACTIONS
  end

  def display_status
    status.tr("_", " ").split.map(&:capitalize).join(" ")
  end

  def display_label
    return self.class.custom_action_label(name) if custom_kind?

    display_status
  end

  def runnable?
    enabled? && instruction.to_s.strip.present?
  end

  def status_kind?
    kind == KIND_STATUS
  end

  def custom_kind?
    kind == KIND_CUSTOM
  end

  private

  def normalize_kind
    self.kind = kind.presence || KIND_STATUS
  end

  def clear_unused_fields
    if status_kind?
      self.name = nil
    elsif custom_kind?
      self.status = nil
    end
  end

  def custom_action_keys
    self.class.custom_action_keys
  end

  def unique_for_scope
    if status_kind?
      scope = TaskConfig.where(kind: KIND_STATUS, status: status, project_id: project_id).where.not(id: id)
      errors.add(:status, "already configured for this scope") if scope.exists?
    elsif custom_kind?
      scope = TaskConfig.where(kind: KIND_CUSTOM, name: name, project_id: project_id).where.not(id: id)
      errors.add(:name, "already configured for this scope") if scope.exists?
    end
  end
end
