class Project::DestroyProject
  def initialize(project)
    @project = project
  end

  def destroy
    @project.discard
    Operations::Projects::Destroy.run_later!(@project.server, @project)
  end
end
