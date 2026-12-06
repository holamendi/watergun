class Operations::Apps::Restart < Operations::Action
  include Operations::AppScoped

  def on_failure
    App.find_by(id: app_id)&.error!
  end

  private

  def run
    app.restarting!
    restart_dokku_app!
    app.active!
    notify_user
  end

  def restart_dokku_app!
    execute!(Dokku::Ps::RestartCommand.new(app: dokku_app_id))
  end

  def notify_user
    return unless user

    Toast.append_to_user(user, "#{app.name}: restart finished")
  end
end
