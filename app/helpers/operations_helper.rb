module OperationsHelper
  # What an operation did to its target, once it is done.
  OPERATION_OUTCOMES = {
    "apps.create" => "was created", "apps.destroy" => "was deleted", "apps.restart" => "was restarted",
    "apps.update_env" => "got new variables", "apps.pull_env" => "had its variables read from the server",
    "apps.set_builder" => "got another builder", "apps.add_domain" => "was added", "apps.remove_domain" => "was removed",
    "apps.enable_ssl" => "got a certificate", "apps.mount_storage" => "was mounted", "apps.unmount_storage" => "was unmounted",
    "services.create" => "was created", "services.destroy" => "was deleted", "services.restart" => "was restarted",
    "services.link" => "were connected", "services.unlink" => "were disconnected", "projects.destroy" => "was deleted"
  }.freeze

  # One sentence for the feed: "Fix rounding went live on web-shop".
  def operation_sentence(operation)
    return deployment_sentence(operation) if operation.target.is_a?(Deployment)

    subject = tag.b(operation.target ? operation_target_name(operation) : "Something deleted since")
    outcome = case operation_status(operation).to_s
    when "success" then OPERATION_OUTCOMES.fetch(operation.slug) { "finished: #{operation.title.downcase}" }
    when "failure", "error" then "failed: #{operation.title.downcase}"
    when "cancelled" then "was cancelled: #{operation.title.downcase}"
    else "in progress: #{operation.title.downcase}"
    end

    person = operation.user&.name.presence || operation.user&.email
    app = operation.target.app.name if operation.target.is_a?(Domain) || operation.target.is_a?(StorageMount)
    safe_join([subject, outcome, ("on #{app}" if app), ("by #{person}" if person)].compact, " ")
  end

  def operation_feed_path(operation)
    deployment = operation.target if operation.target.is_a?(Deployment)
    return operation_path(operation) unless deployment&.app&.kept?

    project_app_deployment_path(deployment.app.project, deployment.app, deployment)
  end

  # [["Today", [...]], ["Yesterday", [...]], ["21 December", [...]]]
  def operations_by_day(operations)
    operations.group_by { it.created_at.to_date }.map do |date, group|
      label = if date.today? then "Today"
      elsif date.yesterday? then "Yesterday"
      else date.strftime((date.year == Date.current.year) ? "%-d %B" : "%-d %B %Y")
      end
      [label, group]
    end
  end

  # An operation that is "running" is still under way, unlike a running app.
  def operation_status(operation)
    operation.running? ? :in_progress : operation.status
  end

  def operation_target_name(operation)
    case operation.target
    when nil then "Target deleted"
    when Deployment then "#{operation.target.app.name} #{operation.target.short_sha}"
    when Domain then operation.target.hostname
    when StorageMount then operation.target.container_path
    when ServiceLink then "#{operation.target.service.name} and #{operation.target.app.name}"
    else operation.target.name
    end
  end

  private

  def deployment_sentence(operation)
    outcome = case operation_status(operation).to_s
    when "success" then "went live on"
    when "failure", "error" then "failed to deploy on"
    when "cancelled" then "was cancelled on"
    when "queued" then "is waiting to deploy on"
    else "is deploying on"
    end

    safe_join([tag.b(operation.target.name), outcome, operation.target.app.name], " ")
  end
end
