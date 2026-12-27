module DeploymentsHelper
  # "Failed 3 h ago after 1 min 48 s"
  def deployment_outcome(deployment)
    took = short_duration(deployment.duration) if deployment.duration

    if deployment.success?
      safe_join(["Went live ", short_time_ago(deployment.finished_at), (" and took #{took}" if took)].compact)
    elsif deployment.error?
      safe_join(["Failed ", short_time_ago(deployment.finished_at || deployment.created_at), (" after #{took}" if took)].compact)
    elsif deployment.deploying?
      safe_join(["Started ", short_time_ago(deployment.started_at || deployment.created_at)])
    else
      "Waiting for its turn"
    end
  end

  # "9a38b74 by priya", with the commit linked when we know where it lives.
  def deployment_commit(deployment)
    sha = if deployment.commit_html_url.present?
      link_to(deployment.short_sha, deployment.commit_html_url, target: "_blank", rel: "noopener", class: "font-mono text-xs hover:underline")
    else
      tag.span(deployment.short_sha, class: "font-mono text-xs")
    end

    safe_join([sha, (" by #{deployment.author_login}" if deployment.author_login.present?)].compact)
  end

  # How far into the deploy something happened, as 01:48.
  def log_offset(time, started_at)
    return unless time && started_at

    minutes, seconds = (time - started_at).to_i.clamp(0..).divmod(60)
    format("%02d:%02d", minutes, seconds)
  end
end
