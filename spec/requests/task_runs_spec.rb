require "rails_helper"

RSpec.describe "TaskRuns", type: :request do
  let(:project) { Project.create!(name: "Demo", path: "/tmp/demo") }

  it "enqueues a manual hook rerun" do
    TaskConfig.create!(status: "backlog", enabled: true, instruction: "Do it")
    ticket = project.tickets.create!(title: "Task", priority: "p2", status: "backlog")

    expect {
      post project_task_runs_path(project, ticket_id: ticket.id)
    }.to have_enqueued_job(TaskRunnerJob)

    expect(response).to redirect_to(project_ticket_path(project, ticket))
  end
end
