module ProjectsHelper
  # The state of a project in a few words: "admin failed to deploy".
  def project_state(project)
    failing = project.failing_apps
    deploying = project.kept_apps.count { it.health == :deploying }

    if failing.many? then "#{failing.size} apps need attention"
    elsif failing.any? then "#{failing.first.name} #{failing.first.latest_deployment&.error? ? "failed to deploy" : "has an error"}"
    elsif project.kept_apps.empty? then "No apps yet"
    elsif deploying.positive? then "#{pluralize(deploying, "app")} deploying"
    elsif project.kept_apps.all? { it.health == :running } then "All running"
    else "Not everything is deployed"
    end
  end

  # When the newest version of an app arrived, or what is happening to it.
  def app_moment(app)
    if app.health == :deploying
      (app.temporary_status? ? app.status : "deploying").humanize
    elsif (deployment = app.latest_deployment)
      short_time_ago(deployment.finished_at || deployment.created_at)
    else
      "Not deployed"
    end
  end
end
