class Operations::Services::Create < Operations::Action
  include Operations::ServiceScoped

  private

  def run
    install_dokku_plugin! unless dokku_plugin_installed?

    create_dokku_service!
    service.data = dokku_service_info
    create_service_links!
  rescue Ssh::CommandExecutionError
    service.error!
    raise
  else
    service.active!
  end

  def create_dokku_service!
    execute!(Dokku::Services::CreateCommand.new(plugin: service_type, name: dokku_service_id))
  end

  def dokku_service_info
    execute!(Dokku::Services::InfoCommand.new(plugin: service_type, service: dokku_service_id)).parsed_output
  end

  def create_service_links!
    service.project.apps.kept.each { |app| ServiceLink::CreateServiceLink.new(service:, app:).save! }
  end

  def dokku_plugins
    @_dokku_plugins ||= execute!(Dokku::Plugin::ListCommand.new).parsed_output
  end

  def dokku_plugin_installed?
    dokku_plugins.find { |plugin| plugin.name == service_type }
  end

  def install_dokku_plugin!
    execute!(Dokku::Plugin::InstallCommand.new(plugin: service_type))
  end
end
