class Operations::Apps::Deploy < Operations::Action
  include Operations::AppScoped
  include ActionView::RecordIdentifier

  self.persist_logs_interval = 1.second

  attribute :deployment_id, :integer
  attribute :repo, :string
  attribute :sha, :string

  validates :deployment_id, presence: true

  def self.from(deployment)
    app = deployment.app
    new(deployment_id: deployment.id, app_id: app.id, dokku_app_id: app.dokku_id, repo: deployment.repo, sha: deployment.sha)
  end

  def deployment
    @deployment ||= Deployment.find(deployment_id)
  end

  def on_logs_persisted(commands:)
    current_text = commands.map(&:text_output).join
    new_text = current_text[(@last_broadcast_length || 0)..]
    @last_broadcast_length = current_text.length

    return if new_text.blank?

    broadcast_log_chunk(new_text)
  end

  private

  def run
    deployment.deploying!
    app.deploying!
    broadcast_deployment_update
    authenticate_github_account!
    sync_git_repo!
    rebuild_dokku_app!
    schedule_enable_ssl!
  rescue
    deployment.error!
    raise
  else
    deployment.success!
  ensure
    app.active!
    broadcast_deployment_update
    notify_user
    schedule_pull_env!
  end

  def sync_git_repo!
    execute!(Dokku::Git::SyncCommand.new(app: dokku_app_id, repo:, sha:))
  end

  def rebuild_dokku_app!
    execute!(Dokku::Ps::RebuildCommand.new(app: dokku_app_id))
  end

  def authenticate_github_account!
    execute!(Dokku::Git::AuthCommand.new(access_token: github_access_token))
  end

  def github_access_token
    app.account.github_installation.access_token.token
  end

  def schedule_enable_ssl!
    return unless app.domains.ssl_disabled.any?
    return unless app.all_domains_resolve_to_server?

    Operations::Apps::EnableSsl.run_later!(app.server, app)
  end

  def schedule_pull_env!
    Operations::Apps::PullEnv.run_later!(app.server, app)
  end

  def notify_user
    return unless user

    message, type = if deployment.success?
      ["#{app.name}: deployment finished", :success]
    else
      ["#{app.name}: deployment failed", :notice]
    end

    Toast.append_to_user(user, message, type:)
  end

  def broadcast_log_chunk(content)
    Turbo::StreamsChannel.broadcast_append_to(
      deployment,
      target: dom_id(deployment, :logs),
      partial: "projects/apps/deployments/log_chunk",
      locals: {content:}
    )
  end

  def broadcast_deployment_update
    # Update deployment row on index page
    Turbo::StreamsChannel.broadcast_replace_to(
      [app, :deployments],
      target: dom_id(deployment),
      partial: "projects/apps/deployments/deployment",
      locals: {deployment:}
    )

    # Update show page info card
    Turbo::StreamsChannel.broadcast_replace_to(
      deployment,
      target: dom_id(deployment, :info),
      partial: "projects/apps/deployments/deployment_info",
      locals: {deployment:}
    )
  end
end
