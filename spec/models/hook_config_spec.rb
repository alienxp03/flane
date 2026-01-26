require "rails_helper"

RSpec.describe HookConfig, type: :model do
  it "prevents duplicate global status configs" do
    HookConfig.create!(status: "backlog", enabled: true, instruction: "Do it")
    duplicate = HookConfig.new(status: "backlog", enabled: true, instruction: "Again")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:status]).to be_present
  end
end
