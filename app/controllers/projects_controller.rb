class ProjectsController < ApplicationController
  before_action :require_server, only: :create
  before_action :set_project, only: [:show, :edit, :update, :destroy]

  def show
    @apps = @project.apps.kept.includes(:project, :github_repo, :default_domain, :service_links).order(:name).to_a
    App.preload_latest_deployments(@apps)
    @services = @project.services.kept.includes(:containers).order(:name)
    @operations = Operation.about(@project).noteworthy.recent(:created_at).limit(8).with_targets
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
    redirect_to root_path, notice: "Project destroyed"
  end

  private

  def set_project
    @project = Current.account.projects.kept.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :server_id)
  end
end
