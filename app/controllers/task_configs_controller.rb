class TaskConfigsController < ApplicationController
  before_action :set_project

  def index
    @statuses = Ticket::STATUSES.values
    scoped_configs = task_configs_for_scope
    @status_task_configs = scoped_configs.status_configs.index_by(&:status)
    @custom_task_configs = scoped_configs.custom_configs.index_by(&:name)
    @custom_task_actions = TaskConfig.custom_actions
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
      @statuses = Ticket::STATUSES.values
      scoped_configs = task_configs_for_scope
      @status_task_configs = scoped_configs.status_configs.index_by(&:status)
      @custom_task_configs = scoped_configs.custom_configs.index_by(&:name)
      @custom_task_actions = TaskConfig.custom_actions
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
    params.require(:task_config).permit(:enabled, :agent_provider, :agent_model, :flags, :instruction, :kind, :status, :name)
  end

  def agent_provider_options
    built_in = AiAgent.provider_names
    custom = AgentProvider.order(:name).pluck(:name)
    built_in + custom
  end

  def resolve_upsert_config
    config_params = task_config_params
    kind = config_params[:kind].presence || TaskConfig::KIND_STATUS
    scope = task_configs_for_scope

    if kind == TaskConfig::KIND_CUSTOM
      scope.find_or_initialize_by(kind: TaskConfig::KIND_CUSTOM, name: config_params[:name])
    else
      scope.find_or_initialize_by(kind: TaskConfig::KIND_STATUS, status: config_params[:status])
    end
  end
end
