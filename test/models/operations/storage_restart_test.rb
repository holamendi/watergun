require "test_helper"

class Operations::StorageRestartTest < ActiveSupport::TestCase
  include StoragePhaseTestHelper

  test "no restart still detects failed run phase verification and remains intent aware" do
    {Operations::Apps::MountStorage => "error", Operations::Apps::UnmountStorage => "detach_failed"}.each do |klass, status|
      app = apps(:domain_test_app)
      mount = app.storage_mounts.create!(container_path: "/app/#{status}")
      session = storage_phase_session(mount, attached: klass == Operations::Apps::UnmountStorage)
      session.ignore_run_change = true
      action = klass.create!(server: app.server, target: mount)
      assert_raises(RuntimeError) { action.perform(session) }
      assert_equal status, mount.reload.status
      assert_not session.commands.any? { |tokens| tokens.include?("ps:restart") }
      session.ignore_run_change = false
      action.perform(session)
      assert_equal (klass == Operations::Apps::MountStorage) ? "configured" : "detach_configured", mount.reload.status
      assert_equal session.bindings["deploy"], session.bindings["run"]
      assert_not session.commands.any? { |tokens| tokens.include?("ps:restart") }
    end
  end

  test "default operations reconcile and verify both phases without restarting" do
    {Operations::Apps::MountStorage => "configured", Operations::Apps::UnmountStorage => "detach_configured"}.each do |klass, status|
      app = apps(:domain_test_app)
      mount = app.storage_mounts.create!(container_path: "/app/#{status}")
      session = storage_phase_session(mount, attached: klass == Operations::Apps::UnmountStorage)
      action = klass.create!(server: app.server, target: mount)
      action.perform(session)
      assert_equal status, mount.reload.status
      assert_equal false, action.reload.payload["restart"]
      assert_equal 4, session.commands.count { |tokens| tokens.include?("storage-app-mounts") }
      assert_not session.commands.any? { |tokens| tokens.include?("ps:restart") }
      assert_not mount.discarded?
    end
  end
end
