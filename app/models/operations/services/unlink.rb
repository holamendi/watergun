class Operations::Services::Unlink < Operations::Action
  include Operations::AppScoped
  include Operations::ServiceScoped

  attribute :service_link_id, :integer

  validates :service_link_id, presence: true

  def self.from(service_link)
    app, service = service_link.app, service_link.service
    new(service_link_id: service_link.id, app_id: app.id, dokku_app_id: app.dokku_id, service_id: service.id,
      dokku_service_id: service.dokku_id, service_type: service.service_type)
  end

  def service_link
    @service_link ||= ServiceLink.find(service_link_id)
  end

  def concurrency_key
    "service/#{dokku_service_id}"
  end

  private

  def run
    service_link.deleting!
    unlink_dokku_service!
    schedule_pull_env!
  rescue Ssh::CommandExecutionError
    service_link.error!
    raise
  else
    service_link.destroy!
  end

  def unlink_dokku_service!
    execute!(Dokku::Services::UnlinkCommand.new(plugin: service_type, service: dokku_service_id, app: dokku_app_id))
  end

  def schedule_pull_env!
    Operations::Apps::PullEnv.run_later!(server, app)
  end
end
