require "rails_helper"

RSpec.describe TaskConfig, type: :model do
  it "prevents duplicate global status configs" do
    TaskConfig.create!(status: "backlog", enabled: true, instruction: "Do it")
    duplicate = TaskConfig.new(status: "backlog", enabled: true, instruction: "Again")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:status]).to be_present
  end
end
