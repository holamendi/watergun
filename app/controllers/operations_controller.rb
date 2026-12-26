class OperationsController < ApplicationController
  before_action :require_server

  def index
    @pagy, @operations = pagy(Current.server.operations.recent.includes(:user), limit: 25)
  end

  def show
    @operation = Current.server.operations.find(params[:id])
  end
end
