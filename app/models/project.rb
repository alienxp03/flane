class Project < ApplicationRecord
  has_many :tickets, dependent: :destroy

  validates :name, presence: true
  validates :path, presence: true, uniqueness: true

  def default_agent
    [default_agent_provider, default_agent_model]
  end
end
