# How hard the containers of an app or a service work: now, and by the hour for a day.
class Container::Load
  WINDOW = 24.hours

  def initialize(containerizable)
    @containers = containerizable.containers
  end

  def running?
    running.any?
  end

  def cpu
    running.sum(&:cpu_percentage)
  end

  def memory_bytes
    running.sum { it.memory_used_bytes.to_i }
  end

  def cpu_by_hour
    hours.map(&:first)
  end

  def memory_by_hour
    hours.map(&:last)
  end

  private

  def running
    @running ||= @containers.running.to_a
  end

  # One collection run stamps every container with the same time, so dividing by the
  # distinct times gives the average of the total, also when there are several
  # containers or they were replaced that hour.
  def hours
    @hours ||= begin
      hour = Arel.sql("date_trunc('hour', container_checks.timestamp)")
      totals = %w[cpu_percentage memory_used_bytes].map do |column|
        Arel.sql("COALESCE(SUM(container_checks.#{column}), 0) / COUNT(DISTINCT container_checks.timestamp)")
      end

      @containers.joins(:checks).where(container_checks: {timestamp: WINDOW.ago..}).group(hour).order(hour).pluck(*totals)
    end
  end
end
