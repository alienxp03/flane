require "rails_helper"

RSpec.describe "TaskConfigs", type: :request do
  it "upserts a global hook config" do
    expect {
      patch upsert_task_configs_path, params: {
        status: "backlog",
        task_config: {
          enabled: true,
          instruction: "Do it",
          agent_provider: "codex",
          agent_model: "gpt-5.2"
        }
      }
    }.to change(TaskConfig, :count).by(1)

    expect(response).to redirect_to(task_configs_path)
    config = TaskConfig.last
    expect(config.status).to eq("backlog")
    expect(config.enabled).to eq(true)
  end
end
