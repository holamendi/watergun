class Operations::Apps::UnmountStorage < Operations::Action
  include Operations::StorageScoped

  def self.from(storage_mount, restart: false)
    app = storage_mount.app
    new(storage_mount_id: storage_mount.id, app_id: app.id, dokku_app_id: app.dokku_id, restart:,
      host_path: storage_mount.host_path, container_path: storage_mount.container_path)
  end

  def on_failure
    StorageMount.find_by(id: storage_mount_id)&.detach_failed!
  end

  private

  def run
    storage_mount.detaching!
    phases = storage_phase_bindings
    validate_storage_scope!(phases)
    phases.values.flatten.select { |mount| binding_present?([mount]) }.map { |mount| mount.fetch("entry_name") }.uniq.each do |name|
      execute!(Dokku::Storage::UnmountCommand.new(app: dokku_app_id, entry_name: name, container_directory: container_path))
    end
    execute!(Dokku::Ps::RestartCommand.new(app: dokku_app_id)) if restart
    if storage_phase_bindings.values.any? { |mounts| mounts.any? { |mount| mount["container_path"] == container_path } }
      raise "Storage detach was not confirmed by Dokku in deploy and run"
    end
  rescue
    storage_mount.detach_failed!
    raise
  else
    storage_mount.update!(status: restart ? :detached : :detach_configured)
  end
end
