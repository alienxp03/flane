class TaskNotificationsChannel < ApplicationCable::Channel
  def subscribed
    if params[:ticket_id].present?
      stream_from "task_notifications_ticket_#{params[:ticket_id]}"
    else
      stream_from "task_notifications"
    end
  end

  def unsubscribed
  end
end
