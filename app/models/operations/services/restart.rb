class Operations::Services::Restart < Operations::Action
  include Operations::ServiceScoped

  private

  def run
    service.restarting!
    restart_dokku_service!
  rescue Ssh::CommandExecutionError
    service.error!
    raise
  else
    service.active!
    notify_user
  end

  def restart_dokku_service!
    execute!(Dokku::Services::RestartCommand.new(plugin: service_type, service: dokku_service_id))
  end

  def notify_user
    return unless user

    Toast.append_to_user(user, "#{service.name}: restart finished")
  end
end
