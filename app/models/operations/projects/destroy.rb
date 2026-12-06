class Operations::Projects::Destroy < Operations::Action
  attribute :project_id, :integer

  validates :project_id, presence: true

  def self.from(project)
    new(project_id: project.id)
  end

  def project
    @project ||= Project.find(project_id)
  end

  def concurrency_key
    "project/#{project_id}"
  end

  private

  def run
    destroy_dokku_apps!
    destroy_dokku_services!
    project.destroy!
  end

  def destroy_dokku_apps!
    project.apps.kept.each do |app|
      execute!(Dokku::Apps::DestroyCommand.new(app: app.dokku_id))
      app.destroy!
    end
  end

  def destroy_dokku_services!
    project.services.kept.each do |service|
      execute!(Dokku::Services::DestroyCommand.new(plugin: service.service_type, name: service.dokku_id))
      service.destroy!
    end
  end
end
