class TaskConfigsController < ApplicationController
  before_action :set_project

  def index
    @statuses = Ticket::STATUSES.values
    @task_configs = task_configs_for_scope.index_by(&:status)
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
    config = task_configs_for_scope.find_or_initialize_by(status: params[:status])
    if config.update(task_config_params)
      redirect_to task_configs_redirect_path
    else
      @statuses = Ticket::STATUSES.values
      @task_configs = task_configs_for_scope.index_by(&:status)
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

  def task_configs_for_scope
    return TaskConfig.global unless @project

    TaskConfig.where(project_id: @project.id)
  end

  def task_configs_redirect_path
    if @project
      project_task_configs_path(@project)
    else
      task_configs_path
    end
  end

  def task_config_params
    params.require(:task_config).permit(:enabled, :agent_provider, :agent_model, :flags, :instruction)
  end

  def agent_provider_options
    built_in = AiAgent.provider_names
    custom = AgentProvider.order(:name).pluck(:name)
    built_in + custom
  end
end
