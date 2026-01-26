class AgentProvider < ApplicationRecord
  validates :name, presence: true, uniqueness: true
  validates :command, presence: true
  validate :name_not_reserved
  validate :env_vars_is_hash

  def env_vars
    super || {}
  end

  private

  def name_not_reserved
    return if name.blank?

    if AiAgent.built_in_provider?(name)
      errors.add(:name, "is reserved for a built-in provider")
    end
  end

  def env_vars_is_hash
    return if env_vars.is_a?(Hash)

    errors.add(:env_vars, "must be a key-value map")
  end
end
