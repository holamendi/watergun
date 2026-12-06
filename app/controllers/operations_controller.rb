class OperationsController < ApplicationController
  def index
    @pagy, @operations = pagy(Current.server.operations.recent.includes(:user), limit: 25)
  end

  def show
    @operation = Current.server.operations.find(params[:id])
  end
end
