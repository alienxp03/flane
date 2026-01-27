class TicketsController < ApplicationController
  before_action :set_project
  before_action :set_ticket, only: [ :show, :edit, :update, :move ]

  def show
    load_task_status
    return render partial: "tickets/panel" if turbo_frame_request?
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
      if turbo_frame_request? || request.format.turbo_stream?
        load_task_status
        flash.now[:notice] = "Saved"
        respond_to do |format|
          format.turbo_stream do
            render turbo_stream: [
              turbo_stream.replace(view_context.dom_id(@ticket, :card), partial: "tickets/card", locals: { project: @project, ticket: @ticket }),
              turbo_stream.replace("ticket_panel", partial: "tickets/panel")
            ]
          end
          format.html { render partial: "tickets/panel" }
        end
      else
        redirect_to project_ticket_path(@project, @ticket)
      end
    else
      if turbo_frame_request? || request.format.turbo_stream?
        load_task_status
        respond_to do |format|
          format.turbo_stream do
            render turbo_stream: turbo_stream.replace("ticket_panel", partial: "tickets/panel"), status: :unprocessable_entity
          end
          format.html { render partial: "tickets/panel", status: :unprocessable_entity }
        end
      else
        load_supporting_data
        render :edit, status: :unprocessable_entity
      end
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

  def load_task_status
    @task_running = @ticket.task_runs.where(finished_at: nil).exists?
    @last_task_run = @ticket.task_runs.order(created_at: :desc).first
    @task_configs = TaskConfig.where(kind: TaskConfig.kinds).index_by(&:kind)
    @allowed_task_kinds = Tasks::TriggerService.allowed_task_kinds_for(@ticket.status)
    @default_task_kind = Tasks::TriggerService.default_task_for(@ticket.status)
  end

  def assign_tags
    return unless params[:ticket]&.key?(:tag_ids)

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
