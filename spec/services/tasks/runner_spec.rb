require "rails_helper"

RSpec.describe Tasks::Runner, type: :service do
  let(:project) { Project.create!(name: "Demo", path: "/tmp/demo") }
  let(:ticket) { project.tickets.create!(title: "Task", priority: "p2", status: "in_progress") }
  let(:status_entry) { ticket.ticket_status_entries.order(:sequence).last }

  it "persists audit trail records" do
    TaskConfig.create!(kind: "execute", enabled: true, instruction: "Run it", agent_provider: "codex", agent_model: "gpt-5.2")

    runner = described_class.new(status_entry, trigger: "manual", task_kind: "execute")
    allow(runner).to receive(:resolve_working_dir).and_return({ path: "/tmp/demo" })
    output = <<~OUTPUT
      {"type":"thread.started","thread_id":"019bf9d4-f325-7060-94ce-4e633a93371f"}
      {"type":"turn.started"}
      {"type":"item.completed","item":{"id":"item_0","type":"reasoning","text":"Thoughts"}}
      {"type":"item.completed","item":{"id":"item_1","type":"agent_message","text":"First response"}}
      {"type":"item.completed","item":{"id":"item_2","type":"agent_message","text":"Second response"}}
      {"type":"turn.completed","usage":{"input_tokens":10,"cached_input_tokens":2,"output_tokens":5}}
    OUTPUT
    allow(runner).to receive(:execute).and_return([output, "", double(success?: true)])

    run = runner.call

    expect(run).to be_persisted
    expect(run.result).to eq("success")
    expect(run.logs).to include("thread.started")
    expect(run.status).to eq("in_progress")
    expect(run.trigger).to eq("manual")
    expect(run.response_events.size).to eq(6)
    expect(run.response_events.first["type"]).to eq("thread.started")
    expect(run.usage["input_tokens"]).to eq(10)

    ticket.reload
    expect(ticket.description).to eq("First response\n\nSecond response")
    expect(ticket.status).to eq("review")
    expect(ticket.task_usage_totals["execute"]["input_tokens"]).to eq(10)
    expect(ticket.task_usage_totals["execute"]["cached_input_tokens"]).to eq(2)
    expect(ticket.task_usage_totals["execute"]["output_tokens"]).to eq(5)
  end
end
