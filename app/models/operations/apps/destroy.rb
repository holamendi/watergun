class Operations::Apps::Destroy < Operations::Action
  include Operations::AppScoped

  private

  def run
    app.deleting!
    destroy_dokku_app!
  rescue Ssh::CommandExecutionError
    app.error!
    raise
  else
    app.destroy!
  end

  def destroy_dokku_app!
    execute!(Dokku::Apps::DestroyCommand.new(app: dokku_app_id))
  end
end
