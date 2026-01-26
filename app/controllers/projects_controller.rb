class ProjectsController < ApplicationController
  before_action :set_project, only: [ :show, :board ]

  def index
    @projects = Project.order(:created_at)
  end

  def show
  end

  def new
    @project = Project.new
    load_agent_options
  end

  def create
    @project = Project.new(project_params)
    if @project.save
      redirect_to board_project_path(@project)
    else
      load_agent_options
      render :new, status: :unprocessable_entity
    end
  end

  def pick_path
    path, error = FolderPicker.pick
    if path.present?
      render json: { path: path }
    else
      render json: { error: error || "Unable to open folder picker." }, status: :unprocessable_entity
    end
  end

  def board
    @statuses = Ticket::STATUSES.values
    @tickets_by_status = @statuses.index_with do |status|
      @project.tickets.where(status: status).ordered_for_column
    end
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :path, :description, :default_agent_provider, :default_agent_model)
  end

  def load_agent_options
    @agent_provider_options = AiAgent.provider_names + AgentProvider.order(:name).pluck(:name)
    @agent_models_map = AiAgent::BUILT_IN_PROVIDERS.merge(
      AgentProvider.order(:name).pluck(:name).index_with { [] }
    )
  end
end
