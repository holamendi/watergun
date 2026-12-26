# Creating an app from anywhere. Everything else about an app lives under its project.
class AppsController < ApplicationController
  before_action :require_server, :set_projects

  def new
    @create_app = App::CreateApp.new(project: @projects.find_by(id: params[:project_id]) || @projects.first)
  end

  def create
    @create_app = App::CreateApp.new(create_app_params.merge(project: @projects.find_by(id: params.dig(:create_app, :project_id))))

    if @create_app.save
      redirect_to_app
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_projects
    @projects = Current.server.projects.kept.order(:name)
  end

  def create_app_params
    params.require(:create_app).permit(:repo, :branch, :webhook_deploy)
  end

  # The form usually sits in a dialog's frame, and a redirect would load inside it.
  def redirect_to_app
    path = project_app_deployments_path(@create_app.project, @create_app.app)
    flash[:notice] = "App created"

    if turbo_frame_request?
      render turbo_stream: turbo_stream.redirect(path)
    else
      redirect_to path
    end
  end
end
