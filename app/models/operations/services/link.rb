class Operations::Services::Link < Operations::Action
  include Operations::AppScoped
  include Operations::ServiceScoped

  attribute :service_link_id, :integer
  attribute :env_name, :string

  validates :service_link_id, :env_name, presence: true

  def self.from(service_link)
    app, service = service_link.app, service_link.service
    new(service_link_id: service_link.id, app_id: app.id, dokku_app_id: app.dokku_id, service_id: service.id,
      dokku_service_id: service.dokku_id, service_type: service.service_type, env_name: service_link.env_variable.name)
  end

  def service_link
    @service_link ||= ServiceLink.find(service_link_id)
  end

  def concurrency_key
    "service/#{dokku_service_id}"
  end

  private

  def run
    link_dokku_service!
    schedule_pull_env!
  rescue Ssh::CommandExecutionError
    service_link.error!
    raise
  else
    service_link.active!
  end

  def link_dokku_service!
    execute!(Dokku::Services::LinkCommand.new(plugin: service_type, service: dokku_service_id, app: dokku_app_id, env_name:))
  end

  def schedule_pull_env!
    Operations::Apps::PullEnv.run_later!(server, app)
  end
end
