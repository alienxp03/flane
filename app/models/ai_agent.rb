module AiAgent
  BUILT_IN_PROVIDERS = {
    "codex" => ["gpt-5.2", "gpt-5.2-codex"],
    "claude" => ["claude-opus-4-5", "claude-sonnet-4-5", "claude-haiku-4-5"]
  }.freeze

  def self.built_in_provider?(name)
    BUILT_IN_PROVIDERS.key?(name)
  end

  def self.built_in_models_for(name)
    BUILT_IN_PROVIDERS[name] || []
  end

  def self.provider_names
    BUILT_IN_PROVIDERS.keys
  end
end
