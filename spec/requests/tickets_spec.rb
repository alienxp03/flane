require "rails_helper"

RSpec.describe "Tickets", type: :request do
  let(:project) { Project.create!(name: "Demo", path: "/tmp/demo") }

  describe "PATCH /projects/:project_id/tickets/:id/move" do
    it "updates status and positions" do
      ticket_a = project.tickets.create!(title: "A", priority: "p2", status: "backlog")
      ticket_b = project.tickets.create!(title: "B", priority: "p2", status: "in_progress")

      patch move_project_ticket_path(project, ticket_a), params: {
        status: "in_progress",
        target_ticket_ids: [ticket_b.id.to_s, ticket_a.id.to_s],
        source_status: "backlog",
        source_ticket_ids: []
      }

      expect(response).to have_http_status(:ok)
      expect(ticket_a.reload.status).to eq("in_progress")
      expect(ticket_a.position).to eq(2)
      expect(ticket_b.reload.position).to eq(1)
    end
  end

  describe "POST /projects/:project_id/tickets/preview" do
    it "renders markdown preview" do
      post preview_project_tickets_path(project), params: { content: "**Bold**" }, as: :json

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<strong>")
    end
  end
end
