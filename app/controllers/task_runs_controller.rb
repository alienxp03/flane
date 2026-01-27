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
    ok, message = service.enqueue_manual
    if ok
      redirect_to project_ticket_path(@project, @ticket), notice: "Task rerun queued."
    else
      redirect_to project_ticket_path(@project, @ticket), alert: message || "Task could not be queued."
    end
  end

  def custom
    status_entry = @ticket.ticket_status_entries.order(:sequence).last
    if status_entry.nil?
      redirect_to project_ticket_path(@project, @ticket), alert: "No status entry found for this ticket."
      return
    end

    action_name = params[:name].to_s
    unless TaskConfig.custom_action_keys.include?(action_name)
      redirect_to project_ticket_path(@project, @ticket), alert: "Unknown custom task action."
      return
    end

    service = Tasks::TriggerService.new(status_entry)
    ok, message = service.enqueue_custom(action_name)
    label = TaskConfig.custom_action_label(action_name)
    if ok
      redirect_to project_ticket_path(@project, @ticket), notice: "#{label} task queued."
    else
      redirect_to project_ticket_path(@project, @ticket), alert: message || "#{label} task could not be queued."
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
