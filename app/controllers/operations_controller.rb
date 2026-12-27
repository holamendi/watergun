class OperationsController < ApplicationController
  before_action :require_server

  def index
    @project = Current.server.projects.kept.find_by(id: params[:project_id]) if params[:project_id]
    @problems = params[:problems].present?

    operations = Current.server.operations.noteworthy.recent(:created_at)
    operations = operations.about(@project) if @project
    operations = operations.failed if @problems
    @pagy, operations = pagy(operations, limit: 25)
    @operations = operations.with_targets
  end

  def show
    @operation = Current.server.operations.find(params[:id])
  end
end
