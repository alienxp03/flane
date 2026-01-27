class TaskConfig < ApplicationRecord
  KIND_PLAN = "plan"
  KIND_EXECUTE = "execute"
  KIND_REVIEW = "review"
  KINDS = [KIND_PLAN, KIND_EXECUTE, KIND_REVIEW].freeze

  KIND_LABELS = {
    KIND_PLAN => "Plan",
    KIND_EXECUTE => "Execute",
    KIND_REVIEW => "Review"
  }.freeze

  before_validation :normalize_kind

  validates :kind, presence: true, inclusion: { in: KINDS }, uniqueness: true

  def self.for_kind(kind)
    where(kind: kind.to_s).first
  end

  def self.kinds
    KINDS
  end

  def self.kind_label(kind)
    KIND_LABELS[kind.to_s] || kind.to_s.tr("_", " ").split.map(&:capitalize).join(" ")
  end

  def display_label
    self.class.kind_label(kind)
  end

  def runnable?
    enabled? && instruction.to_s.strip.present?
  end

  private

  def normalize_kind
    self.kind = kind.to_s.strip.presence || KIND_PLAN
  end
end
