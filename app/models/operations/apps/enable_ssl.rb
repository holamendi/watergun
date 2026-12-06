class Operations::Apps::EnableSsl < Operations::Action
  include Operations::AppScoped

  private

  def run
    return if all_domains_have_ssl_enabled?

    app.domains.ssl_disabled.each(&:enabling_ssl!)
    enable_ssl!
  rescue Ssh::CommandExecutionError
    app.domains.enabling_ssl.each(&:active!)
    raise
  else
    update_domains
  end

  def all_domains_have_ssl_enabled?
    app.domains.ssl_disabled.empty?
  end

  def enable_ssl!
    execute!(Dokku::Letsencrypt::EnableCommand.new(app: dokku_app_id))
  end

  def update_domains
    app.domains.update(ssl_enabled: true, status: :active)
  end
end
