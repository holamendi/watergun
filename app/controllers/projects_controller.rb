class ProjectsController < ApplicationController
  before_action :require_server, only: [:index, :create]
  before_action :set_project, only: [:show, :edit, :update, :destroy]

  def index
    @projects = Project.for_navigation(Current.server)
    @project = Current.account.projects.new(server: Current.server)
  end

  def show
    @overview = App::Overview.new(@project.apps)
    @services = @project.services.kept.includes(:project, :linked_apps, :containers).order(:name)
  end

  def create
    @project = Current.account.projects.new(server: Current.server, **project_params)

    if @project.save
      redirect_to @project, notice: "Project created"
    else
      render turbo_stream: turbo_stream.replace(
        "project_form",
        partial: "projects/form",
        locals: {project: @project}
      )
    end
  end

  def edit
  end

  def update
    if @project.update(project_params)
      redirect_to project_path(@project), notice: "Project updated"
    else
      render :edit
    end
  end

  def destroy
    Project::DestroyProject.new(@project).destroy
    redirect_to projects_path, notice: "Project destroyed"
  end

  private

  def set_project
    @project = Current.account.projects.kept.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :server_id)
  end
end
