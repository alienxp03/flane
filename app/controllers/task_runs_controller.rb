class TaskRunsController < ApplicationController
  before_action :set_project
  before_action :set_ticket

  def create
    status_entry = @ticket.ticket_status_entries.order(:sequence).last
    if status_entry.nil?
      redirect_to project_ticket_path(@project, @ticket), alert: "No status entry found for this ticket."
      return
    end

    service = Tasks::TriggerService.new(status_entry)
    task_kind = params[:task_kind].to_s.presence
    ok, message = service.enqueue_manual(task_kind)
    if ok
      label = TaskConfig.kind_label(task_kind.presence || Tasks::TriggerService.default_task_for(status_entry.status))
      redirect_to project_ticket_path(@project, @ticket), notice: "#{label} task queued."
    else
      redirect_to project_ticket_path(@project, @ticket), alert: message || "Task could not be queued."
    end
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_ticket
    @ticket = @project.tickets.find(params[:ticket_id])
  end
end
