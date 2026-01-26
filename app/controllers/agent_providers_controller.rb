class AgentProvidersController < ApplicationController
  def index
    @agent_providers = AgentProvider.order(:name)
    @agent_provider = AgentProvider.new
  end

  def create
    @agent_provider = AgentProvider.new(agent_provider_params)
    if @agent_provider.save
      redirect_to agent_providers_path
    else
      @agent_providers = AgentProvider.order(:name)
      render :index, status: :unprocessable_entity
    end
  end

  private

  def agent_provider_params
    raw = params.require(:agent_provider).permit(:name, :command, :env_vars_text)
    raw[:env_vars] = parse_env_vars(raw.delete(:env_vars_text))
    raw
  end

  def parse_env_vars(text)
    return {} if text.blank?

    text.to_s.lines.filter_map do |line|
      key, value = line.strip.split("=", 2)
      next if key.blank? || value.nil?

      [ key, value ]
    end.to_h
  end
end
