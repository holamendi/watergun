require "test_helper"
require "turbo/broadcastable/test_helper"

class Operations::Apps::DeployTest < ActiveSupport::TestCase
  include SshTestHelper
  include Turbo::Broadcastable::TestHelper

  def setup
    Rails.application.routes.default_url_options[:host] = "localhost"

    @deployment = deployments(:pending_deployment)
    @app = @deployment.app
    @server = @app.server
    @account = @app.account

    mock_ssh_session(
      host: @server.public_ip,
      user: SshKey::USER,
      port: @server.ssh_port,
      private_key: @server.ssh_key.private_key,
      commands: [
        {cmd: "dokku git:auth github.com u #{@account.github_installation.access_token.token}"},
        {cmd: "dokku git:sync smol-roda https://github.com/holamendi/smol-roda.git abc123def456"},
        {cmd: "dokku ps:rebuild smol-roda"}
      ]
    )
  end

  test "deploys the app and redraws the page of the deploy" do
    streams = capture_turbo_stream_broadcasts @deployment do
      @operation = Operations::Apps::Deploy.run_now!(@server, @deployment)
    end

    assert @operation.success?
    assert @deployment.reload.success?
    assert_operator streams.count { it["action"] == "refresh" }, :>=, 2
  end
end
