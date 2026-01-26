class Project < ApplicationRecord
  has_many :tickets, dependent: :destroy
  has_many :task_configs, dependent: :destroy

  validates :name, presence: true
  validates :path, presence: true, uniqueness: true

  def effective_task_config(status)
    TaskConfig.effective_for(project: self, status: status)
  end

  def default_agent
    [default_agent_provider, default_agent_model]
  end
end
