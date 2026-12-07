class ReplaceServerActionsWithOperations < ActiveRecord::Migration[8.1]
  SLUGS = {
    "ServerActions::CreateApp" => "apps.create",
    "ServerActions::CreateDomain" => "apps.add_domain",
    "ServerActions::CreateService" => "services.create",
    "ServerActions::DeployApp" => "apps.deploy",
    "ServerActions::DestroyApp" => "apps.destroy",
    "ServerActions::DestroyDomain" => "apps.remove_domain",
    "ServerActions::DestroyProject" => "projects.destroy",
    "ServerActions::DestroyService" => "services.destroy",
    "ServerActions::EnableSsl" => "apps.enable_ssl",
    "ServerActions::LinkService" => "services.link",
    "ServerActions::MountStorage" => "apps.mount_storage",
    "ServerActions::PullEnv" => "apps.pull_env",
    "ServerActions::RestartApp" => "apps.restart",
    "ServerActions::RestartService" => "services.restart",
    "ServerActions::SetAppBuilder" => "apps.set_builder",
    "ServerActions::UnlinkService" => "services.unlink",
    "ServerActions::UnmountStorage" => "apps.unmount_storage",
    "ServerActions::UpdateEnv" => "apps.update_env"
  }.freeze

  def up
    ensure_no_pending_jobs!(%w[RunServerActionJob StorageServerActionJob])

    add_column :server_actions, :slug, :string
    SLUGS.each do |type, slug|
      execute "UPDATE server_actions SET slug = #{quote(slug)} WHERE type = #{quote(type)}"
    end
    select_values("SELECT DISTINCT type FROM server_actions WHERE slug IS NULL AND type IS NOT NULL").each do |type|
      execute "UPDATE server_actions SET slug = #{quote("legacy.#{type.demodulize.underscore}")} WHERE type = #{quote(type)}"
    end
    execute "UPDATE server_actions SET slug = 'legacy.unknown' WHERE slug IS NULL"
    change_column_null :server_actions, :slug, false
    remove_column :server_actions, :type

    # Payloads are encrypted now, so the JSON expression indexes no longer match anything.
    remove_index :server_actions, name: "index_server_actions_on_dokku_app_id"
    remove_index :server_actions, name: "index_server_actions_on_dokku_service_id"

    rename_column :server_actions, :actionable_type, :target_type
    rename_column :server_actions, :actionable_id, :target_id
    rename_index :server_actions, "index_server_events_on_actionable", "index_operations_on_target"
    rename_table :server_actions, :operations
    add_index :operations, :slug
    add_reference :operations, :rerun_of, foreign_key: {to_table: :operations}, index: true

    rename_column :server_action_logs, :server_action_id, :operation_id
    rename_table :server_action_logs, :operation_logs
  end

  def down
    ensure_no_pending_jobs!(%w[RunOperationJob StorageOperationJob])

    rename_table :operation_logs, :server_action_logs
    rename_column :server_action_logs, :operation_id, :server_action_id

    remove_reference :operations, :rerun_of, foreign_key: {to_table: :operations}, index: true
    remove_index :operations, :slug
    rename_table :operations, :server_actions
    rename_index :server_actions, "index_operations_on_target", "index_server_events_on_actionable"
    rename_column :server_actions, :target_id, :actionable_id
    rename_column :server_actions, :target_type, :actionable_type

    add_index :server_actions, "(payload ->> 'dokku_service_id')", name: "index_server_actions_on_dokku_service_id"
    add_index :server_actions, "(payload ->> 'dokku_app_id')", name: "index_server_actions_on_dokku_app_id"

    add_column :server_actions, :type, :string
    SLUGS.each do |type, slug|
      execute "UPDATE server_actions SET type = #{quote(type)} WHERE slug = #{quote(slug)}"
    end
    select_values("SELECT DISTINCT slug FROM server_actions WHERE type IS NULL AND slug LIKE 'legacy.%'").each do |slug|
      execute "UPDATE server_actions SET type = #{quote("ServerActions::#{slug.delete_prefix("legacy.").camelize}")} WHERE slug = #{quote(slug)}"
    end
    remove_column :server_actions, :slug
  end

  private

  # Queued jobs carry GlobalIDs naming the old classes, which can't be located after the switch.
  def ensure_no_pending_jobs!(job_classes)
    return unless table_exists?(:solid_queue_jobs)

    pending = select_value(<<~SQL)
      SELECT COUNT(*) FROM solid_queue_jobs jobs
      WHERE jobs.class_name IN (#{job_classes.map { quote(it) }.join(", ")})
        AND (EXISTS (SELECT 1 FROM solid_queue_ready_executions e WHERE e.job_id = jobs.id)
          OR EXISTS (SELECT 1 FROM solid_queue_scheduled_executions e WHERE e.job_id = jobs.id)
          OR EXISTS (SELECT 1 FROM solid_queue_claimed_executions e WHERE e.job_id = jobs.id)
          OR EXISTS (SELECT 1 FROM solid_queue_blocked_executions e WHERE e.job_id = jobs.id))
    SQL
    return if pending.to_i.zero?

    raise ActiveRecord::MigrationError, "#{pending} queued jobs still reference the old classes; drain workers before migrating"
  end
end
