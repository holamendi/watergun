module Operations::StorageScoped
  extend ActiveSupport::Concern

  included do
    include Operations::AppScoped

    self.job_class = StorageOperationJob

    attribute :storage_mount_id, :integer
    attribute :restart, :boolean, default: false
    attribute :host_path, :string
    attribute :container_path, :string

    validates :host_path, :container_path, presence: true
  end

  class_methods do
    def enqueue(operation, wait:)
      job = job_class.new(operation)
      result = job.enqueue(wait: wait)
      unless result && job.successfully_enqueued?
        raise(job.enqueue_error || ActiveJob::EnqueueError.new("Storage operation was not enqueued"))
      end
      job
    end
  end

  def storage_mount
    @storage_mount ||= StorageMount.find(storage_mount_id)
  end

  private

  def storage_phase_bindings
    %w[deploy run].to_h do |phase|
      [phase, execute!(Dokku::Storage::ListCommand.new(app: dokku_app_id, phase: phase)).parsed_output]
    end
  end

  def validate_storage_scope!(phases)
    targets = phases.values.flatten.select { |mount| mount["container_path"] == container_path }
    if targets.any? { |mount| mount["process_type"].present? && mount["process_type"] != "_default_" }
      raise "Container path has a process-specific storage attachment; operator intervention required"
    end
  end

  def binding_present?(mounts)
    mounts.any? { |mount| mount["host_path"] == host_path && mount["container_path"] == container_path && (mount["process_type"].blank? || mount["process_type"] == "_default_") }
  end
end
