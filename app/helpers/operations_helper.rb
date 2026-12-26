module OperationsHelper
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
end
