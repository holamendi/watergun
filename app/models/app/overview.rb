# Every app in a scope with its health, load and last deploy, worst first.
class App::Overview
  HEALTH_ORDER = %i[failed deploying not_deployed running].freeze
  LOAD_WINDOW = 24.hours

  Row = Data.define(:app, :cpu, :memory_bytes) do
    delegate :health, :project, :latest_deployment, to: :app

    def failed? = health == :failed
  end

  def initialize(apps)
    @scope = apps
  end

  def rows
    @rows ||= apps
      .map { |app| Row.new(app:, cpu: cpu_by_app.fetch(app.id, []), memory_bytes: memory_by_app[app.id]) }
      .sort_by { |row| [HEALTH_ORDER.index(row.health), row.project.name.downcase, row.app.name.downcase] }
  end

  def failed
    rows.select(&:failed?)
  end

  def others
    rows.reject(&:failed?)
  end

  private

  def apps
    @apps ||= @scope.kept.includes(:project, :github_repo).to_a.tap { App.preload_latest_deployments(it) }
  end

  def memory_by_app
    @memory_by_app ||= containers.running.group(:containerizable_id).sum(:memory_used_bytes)
  end

  # {app id => [cpu for each hour, oldest first]}. One collection run stamps every
  # container with the same time, so dividing by the distinct times gives the average
  # of the app's total, also when it has several containers or replaced them that hour.
  def cpu_by_app
    @cpu_by_app ||= containers.joins(:checks)
      .where(container_checks: {timestamp: LOAD_WINDOW.ago..})
      .group(:containerizable_id, Arel.sql("date_trunc('hour', container_checks.timestamp)"))
      .order(Arel.sql("date_trunc('hour', container_checks.timestamp)"))
      .pluck(:containerizable_id, Arel.sql("SUM(container_checks.cpu_percentage) / COUNT(DISTINCT container_checks.timestamp)"))
      .group_by(&:first).transform_values { |hours| hours.map(&:last) }
  end

  def containers
    Container.where(containerizable: apps)
  end
end
