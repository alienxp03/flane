require "rails_helper"

RSpec.describe AgentProvider, type: :model do
  it "rejects reserved provider names" do
    provider = AgentProvider.new(name: "codex", command: "codex")
    expect(provider).not_to be_valid
    expect(provider.errors[:name]).to be_present
  end
end
