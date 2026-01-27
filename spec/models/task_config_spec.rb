require "rails_helper"

RSpec.describe TaskConfig, type: :model do
  it "prevents duplicate task kind configs" do
    TaskConfig.create!(kind: "plan", enabled: true, instruction: "Do it")
    duplicate = TaskConfig.new(kind: "plan", enabled: true, instruction: "Again")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:kind]).to be_present
  end
end
