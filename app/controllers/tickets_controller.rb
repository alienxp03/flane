class TicketsController < ApplicationController
  before_action :set_project
  before_action :set_ticket, only: [ :show, :edit, :update, :move ]

  def show
    @status_entry = @ticket.ticket_status_entries.order(:sequence).last
    @task_runs = @ticket.task_runs.order(created_at: :desc)
    @task_running = @ticket.task_runs.where(finished_at: nil).exists?
    @refine_task_config = TaskConfig.effective_custom_for(project: @project, name: "refine")
  end

  def new
    @ticket = @project.tickets.new(status: params[:status])
    load_supporting_data
  end

  def create
    @ticket = @project.tickets.new(ticket_params)
    assign_tags
    if @ticket.save
      redirect_to project_ticket_path(@project, @ticket)
    else
      load_supporting_data
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    load_supporting_data
  end

  def update
    @ticket.assign_attributes(ticket_params)
    assign_tags
    if @ticket.save
      redirect_to project_ticket_path(@project, @ticket)
    else
      load_supporting_data
      render :edit, status: :unprocessable_entity
    end
  end

  def move
    target_status = params[:status]
    target_ids = Array(params[:target_ticket_ids]).reject(&:blank?)
    source_status = params[:source_status]
    source_ids = Array(params[:source_ticket_ids]).reject(&:blank?)

    Ticket.transaction do
      if target_ids.any?
        update_positions(target_ids, target_status)
      else
        @ticket.update!(status: target_status)
      end

      if source_status.present? && source_status != target_status && source_ids.any?
        update_positions(source_ids, source_status)
      end
    end

    head :ok
  end

  def preview
    html = MarkdownRenderer.render(params[:content].to_s)
    render partial: "tickets/markdown_preview", locals: { html: html }, formats: [ :html ]
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_ticket
    @ticket = @project.tickets.find(params[:id])
  end

  def ticket_params
    params.require(:ticket).permit(:title, :description, :acceptance_criteria, :priority, :status, :agent_provider, :agent_model)
  end

  def load_supporting_data
    @tags = Tag.order(:name)
    @agent_provider_options = AiAgent.provider_names + AgentProvider.order(:name).pluck(:name)
    @agent_models_map = AiAgent::BUILT_IN_PROVIDERS.merge(
      AgentProvider.order(:name).pluck(:name).index_with { [] }
    )
  end

  def assign_tags
    return unless params[:ticket]

    tag_ids = Array(params[:ticket][:tag_ids]).reject(&:blank?)
    @ticket.tag_ids = tag_ids
  end

  def update_positions(ticket_ids, status)
    ticket_ids.each_with_index do |ticket_id, index|
      ticket = @project.tickets.find(ticket_id)
      attributes = { position: index + 1 }
      attributes[:status] = status if ticket.status != status
      ticket.update!(attributes)
    end
  end
end
