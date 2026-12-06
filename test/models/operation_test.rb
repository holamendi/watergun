require "test_helper"

class OperationTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  # Slugs are stored on every operation row and are inferred from class names, so renaming
  # an operation class changes its slug. Update this list only together with a data migration.
  PINNED_SLUGS = %w[
    apps.add_domain apps.create apps.deploy apps.destroy apps.enable_ssl apps.mount_storage
    apps.pull_env apps.remove_domain apps.restart apps.set_builder apps.unmount_storage apps.update_env
    projects.destroy
    services.create services.destroy services.link services.restart services.unlink
  ].freeze

  setup do
    @app = apps(:smol_roda)
    @server = @app.server
  end

  test "every operation class resolves from its pinned slug" do
    defined_slugs = Dir[Rails.root.join("app/models/operations/*/*.rb")].map do |path|
      path.delete_prefix(Rails.root.join("app/models/operations/").to_s).delete_suffix(".rb").tr("/", ".")
    end

    assert_equal PINNED_SLUGS.sort, defined_slugs.sort
    PINNED_SLUGS.each do |slug|
      action_class = Operation.new(slug:).action_class
      assert action_class, "#{slug} does not resolve to an operation class"
      assert_equal slug, action_class.slug
    end
  end

  test "slugs that don't name an operation class don't resolve" do
    ["legacy.import_dokku_project", "action", "app_scoped", "json_type", "apps", "", nil].each do |slug|
      assert_nil Operation.new(slug:).action_class, "#{slug.inspect} should not resolve"
    end
  end

  test "rejects unknown slugs on create" do
    operation = Operation.new(server: @server, target: @app, slug: "apps.explode")

    assert_not operation.valid?
    assert_includes operation.errors[:action_class], "is unknown for this slug"
  end

  test "rejects invalid action attributes on create" do
    operation = Operations::Apps::Restart.build(server: @server, target: @app)
    operation.action.dokku_app_id = nil

    assert_not operation.valid?
    assert_includes operation.errors[:payload], "Dokku app can't be blank"
  end

  test "action attributes round-trip through the encrypted payload" do
    operation = Operations::Apps::UpdateEnv.create!(server: @server, target: @app, set: {"KEY" => "value"}, unset: ["OLD"], restart: true)

    action = Operation.find(operation.id).action

    assert_instance_of Operations::Apps::UpdateEnv, action
    assert_equal({"app_id" => @app.id, "dokku_app_id" => @app.dokku_id, "set" => {"KEY" => "value"}, "unset" => ["OLD"], "restart" => true}, action.attributes)
  end

  test "rows with an unknown slug still display their payload but can't be re-run" do
    operation = operations(:deploy_failed)
    operation.update_columns(slug: "legacy.import_dokku_project")

    assert_not operation.known_action?
    assert_equal({"dokku_app_id" => "smol-roda"}, operation.displayed_payload)
    assert_not operation.rerunnable?
  end

  test "concurrency key is scoped to the server and dokku app" do
    operation = Operations::Apps::Restart.build(server: @server, target: @app)

    assert_equal "server/#{@server.id}/app/smol-roda", operation.concurrency_key
    assert_equal "RunOperationJob/server/#{@server.id}/app/smol-roda", RunOperationJob.new(operation).concurrency_key
  end

  test "re-running a failed operation queues a copy linked to the original" do
    operation = Operations::Apps::Restart.create!(server: @server, target: @app)
    operation.update!(status: :failure, running_at: 1.minute.ago, finished_at: Time.current)

    rerun = nil
    assert_enqueued_with(job: RunOperationJob) { rerun = operation.rerun_later! }

    assert rerun.queued?
    assert_equal operation, rerun.rerun_of
    assert_equal [rerun], operation.reruns.to_a
    assert_equal operation.slug, rerun.slug
    assert_equal operation.payload, rerun.payload
    assert_equal @app, rerun.target
  end

  test "successful operations and payloads missing required values can't be re-run" do
    operation = Operations::Apps::Restart.create!(server: @server, target: @app)
    operation.update!(status: :success)

    assert_not operation.rerunnable?
    assert_raises(ActiveRecord::RecordInvalid) { operation.rerun_later! }

    # Fixture rows predate deployment ids in the payload.
    assert operations(:deploy_failed).failure?
    assert_not operations(:deploy_failed).rerunnable?
  end
end
