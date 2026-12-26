class ServicesController < ApplicationController
  before_action :require_server

  def index
    @services = Current.server.services.kept.includes(:project, :linked_apps, :containers).order(:name)
  end
end
