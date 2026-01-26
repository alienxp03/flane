require "rails_helper"

RSpec.describe "HookConfigs", type: :request do
  it "upserts a global hook config" do
    expect {
      patch upsert_hook_configs_path, params: {
        status: "backlog",
        hook_config: {
          enabled: true,
          instruction: "Do it",
          agent_provider: "codex",
          agent_model: "gpt-5.2"
        }
      }
    }.to change(HookConfig, :count).by(1)

    expect(response).to redirect_to(hook_configs_path)
    config = HookConfig.last
    expect(config.status).to eq("backlog")
    expect(config.enabled).to eq(true)
  end
end
