module MetrizableController
  extend ActiveSupport::Concern

  # The charts are part of the overview.
  def show
    redirect_to polymorphic_path([@project, containerizable], anchor: "load")
  end

  def stats
    render partial: "metrics/stats", locals: {
      containers: running_containers,
      total_cpu_usage: running_containers.sum(:cpu_percentage).round(2),
      memory_used_bytes: running_containers.sum(:memory_used_bytes),
      memory_limit_bytes: running_containers.maximum(:memory_limit_bytes)
    }
  end

  def cpu_chart
    data = containers.checked_within(from: 1.hour.ago).map do |container|
      {
        name: container.name,
        data: container.checks.where(timestamp: 1.hour.ago..).group_by_minute(:timestamp).average(:cpu_percentage).transform_values { it&.round(1) }
      }
    end

    render partial: "metrics/cpu_chart", locals: {data:}
  end

  def memory_chart
    memory_limit_bytes = containers.checked_within(from: 1.hour.ago).maximum(:memory_limit_bytes) || 0
    data = containers.checked_within(from: 1.hour.ago).map do |container|
      {
        name: container.name,
        data: container.checks.where(timestamp: 1.hour.ago..).group_by_minute(:timestamp).average("memory_used_bytes / 1048576.0").transform_values { it&.round }
      }
    end

    render partial: "metrics/memory_chart", locals: {data:, max: IECByteSize.bytes(memory_limit_bytes).to_mib.round(2)}
  end

  private

  def containerizable
    raise "implement in class"
  end

  def containers
    containerizable.containers
  end

  def running_containers
    containers.running
  end
end
