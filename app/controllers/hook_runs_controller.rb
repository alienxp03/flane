class HookRunsController < ApplicationController
  before_action :set_project
  before_action :set_ticket

  def create
    status_entry = @ticket.ticket_status_entries.order(:sequence).last
    if status_entry.nil?
      redirect_to project_ticket_path(@project, @ticket), alert: "No status entry found for this ticket."
      return
    end

    service = Hooks::TriggerService.new(status_entry)
    ok, message = service.enqueue_manual
    if ok
      redirect_to project_ticket_path(@project, @ticket), notice: "Hook rerun queued."
    else
      redirect_to project_ticket_path(@project, @ticket), alert: message || "Hook could not be queued."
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
