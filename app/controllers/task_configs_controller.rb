class TaskConfigsController < ApplicationController
  before_action :set_project

  def index
    @task_kinds = TaskConfig.kinds
    @task_configs = TaskConfig.where(kind: @task_kinds).index_by(&:kind)
    @agent_provider_options = agent_provider_options
    @agent_models_map = AiAgent::BUILT_IN_PROVIDERS.merge(
      AgentProvider.order(:name).pluck(:name).index_with { [] }
    )
    @agent_flags_map = {
      "codex" => "--dangerously-bypass-approvals-and-sandbox",
      "claude" => "--dangerously-skip-permissions"
    }
  end

  def upsert
    config = resolve_upsert_config
    if config.update(task_config_params)
      redirect_to task_configs_redirect_path
    else
      @task_kinds = TaskConfig.kinds
      @task_configs = TaskConfig.where(kind: @task_kinds).index_by(&:kind)
      @agent_provider_options = agent_provider_options
      @agent_models_map = AiAgent::BUILT_IN_PROVIDERS.merge(
        AgentProvider.order(:name).pluck(:name).index_with { [] }
      )
      @agent_flags_map = {
        "codex" => "--dangerously-bypass-approvals-and-sandbox",
        "claude" => "--dangerously-skip-permissions"
      }
      render :index, status: :unprocessable_entity
    end
  end

  private

  def set_project
    @project = Project.find(params[:project_id]) if params[:project_id]
  end

  def task_configs_redirect_path
    if @project
      project_task_configs_path(@project)
    else
      task_configs_path
    end
  end

  def task_config_params
    params.require(:task_config).permit(:enabled, :agent_provider, :agent_model, :flags, :instruction, :kind)
  end

  def agent_provider_options
    built_in = AiAgent.provider_names
    custom = AgentProvider.order(:name).pluck(:name)
    built_in + custom
  end

  def resolve_upsert_config
    kind = task_config_params[:kind].to_s.downcase.presence || TaskConfig::KIND_PLAN
    TaskConfig.find_or_initialize_by(kind: kind)
  end
end
