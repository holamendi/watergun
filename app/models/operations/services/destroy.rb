class Operations::Services::Destroy < Operations::Action
  include Operations::ServiceScoped

  private

  def run
    service.deleting!
    destroy_dokku_service!
  rescue Ssh::CommandExecutionError
    service.error!
    raise
  else
    service.destroy!
  end

  def destroy_dokku_service!
    execute!(Dokku::Services::DestroyCommand.new(plugin: service_type, name: dokku_service_id))
  end
end
