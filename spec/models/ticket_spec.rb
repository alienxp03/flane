require "rails_helper"

RSpec.describe Ticket, type: :model do
  let(:project) { Project.create!(name: "Demo", path: "/tmp/demo") }

  it "orders by created_at when position is nil" do
    older = project.tickets.create!(title: "Old", priority: "p2", status: "backlog", created_at: 2.days.ago)
    newer = project.tickets.create!(title: "New", priority: "p2", status: "backlog", created_at: 1.day.ago)

    ordered = project.tickets.where(status: "backlog").ordered_for_column
    expect(ordered.first).to eq(older)
    expect(ordered.last).to eq(newer)
  end

  it "uses position when present" do
    first = project.tickets.create!(title: "First", priority: "p2", status: "backlog", position: 1)
    second = project.tickets.create!(title: "Second", priority: "p2", status: "backlog", position: 2)

    ordered = project.tickets.where(status: "backlog").ordered_for_column
    expect(ordered).to eq([first, second])
  end

  it "creates a status entry on create and on status change" do
    ticket = project.tickets.create!(title: "Task", priority: "p2", status: "backlog")
    expect(ticket.ticket_status_entries.count).to eq(1)

    ticket.update!(status: "in_progress")
    expect(ticket.ticket_status_entries.count).to eq(2)
    expect(ticket.ticket_status_entries.order(:sequence).last.status).to eq("in_progress")
  end

  it "enqueues a task job once per status entry" do
    TaskConfig.create!(kind: "plan", enabled: true, instruction: "Do it")

    expect {
      project.tickets.create!(title: "Task", priority: "p2", status: "backlog")
    }.to have_enqueued_job(TaskRunnerJob).once
  end
end
