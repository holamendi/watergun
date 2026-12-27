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

  # Adds what is new since the last time to the page of the deploy.
  def on_logs_persisted(commands:)
    log = Deployment::Log.new(JSON.parse(commands.to_json), complete: false)
    @broadcast_lines ||= {}

    log.steps.each do |step|
      seen = @broadcast_lines[step.index]
      broadcast_step(log, step, seen) if seen.nil? || seen != [step.lines.size, step.status]
      @broadcast_lines[step.index] = [step.lines.size, step.status]
    end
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

  def broadcast_step(log, step, seen)
    locals = {deployment:, step:, started_at: log.started_at}
    lines_before, status_before = seen

    if seen.nil?
      broadcast_append(:steps, "step", locals)
      broadcast_append(:rail, "rail_step", locals)
      return
    end

    broadcast_append("step_#{step.index}_lines", "lines", locals.merge(from: lines_before)) if step.lines.size > lines_before

    if step.status != status_before
      broadcast_replace("step_#{step.index}_header", "step_header", locals)
      broadcast_replace("rail_#{step.index}", "rail_step", locals)
    end
  end

  def broadcast_append(target, partial, locals)
    Turbo::StreamsChannel.broadcast_append_to(
      deployment, target: dom_id(deployment, target), partial: "projects/apps/deployments/#{partial}", locals:
    )
  end

  def broadcast_replace(target, partial, locals)
    Turbo::StreamsChannel.broadcast_replace_to(
      deployment, target: dom_id(deployment, target), partial: "projects/apps/deployments/#{partial}", locals:
    )
  end

  # The app's overview redraws itself when the app changes.
  def broadcast_deployment_update
    Turbo::StreamsChannel.broadcast_refresh_to(deployment)
  end
end
