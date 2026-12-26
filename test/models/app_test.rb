require "test_helper"

class AppTest < ActiveSupport::TestCase
  setup do
    @project = projects(:default)
    @account = @project.account
    @server = @project.server
  end

  test "dokku_id is set on create" do
    app = App.create!(name: "Rails Is Omakase", account: @account, server: @server, project: @project)
    assert_equal "rails-is-omakase", app.dokku_id
  end

  test "health follows the newest deploy before the status" do
    app = apps(:domain_test_app)
    assert_equal :running, app.health

    deployment = app.deployments.create!(sha: "abc", repo: "example/shop")
    assert_equal :deploying, app.reload.health

    deployment.error!
    assert_equal :failed, app.reload.health

    app.deployments.create!(sha: "def", repo: "example/shop").success!
    assert_equal :running, app.reload.health
  end

  test "health of an app without a deploy" do
    app = App.create!(name: "New", account: @account, server: @server, project: @project)
    assert_equal :not_deployed, app.health

    app.update!(status: :error)
    assert_equal :failed, app.health
  end

  test "preload_latest_deployments finds the newest deploy of each app" do
    app = apps(:smol_roda)
    newest = app.deployments.create!(sha: "abc", repo: "example/shop")
    without = apps(:domain_test_app)

    App.preload_latest_deployments([app, without])

    assert_no_queries do
      assert_equal newest, app.latest_deployment
      assert_nil without.latest_deployment
    end
  end
end
