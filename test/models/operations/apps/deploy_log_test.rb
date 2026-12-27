require "test_helper"
require "turbo/broadcastable/test_helper"

class Operations::Apps::DeployLogTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  setup do
    @deployment = deployments(:pending_deployment)
    @server = @deployment.app.server
  end

  test "adds only what is new to the log on the page" do
    action = Operations::Apps::Deploy.create!(server: @server, target: @deployment).action
    command = Ssh::Command.new("dokku ps:rebuild smol-roda")
    command.start
    command.append_output(:stdout, "#5 [1/2] RUN bundle install\nhalf a li")

    first = capture_turbo_stream_broadcasts(@deployment) { action.on_logs_persisted(commands: [command]) }
    assert_equal [["append", "steps_deployment_#{@deployment.id}"], ["append", "rail_deployment_#{@deployment.id}"]],
      first.map { [it["action"], it["target"]] }
    refute_includes first.first.to_html, "half a li"

    assert_empty capture_turbo_stream_broadcasts(@deployment) { action.on_logs_persisted(commands: [command]) }

    command.append_output(:stdout, "ne\n#6 [2/2] COPY . .\n")
    later = capture_turbo_stream_broadcasts(@deployment) { action.on_logs_persisted(commands: [command]) }

    lines = later.find { it["target"] == "step_0_lines_deployment_#{@deployment.id}" }
    assert_includes lines.to_html, "half a line"
    refute_includes lines.to_html, "bundle install"
    assert_includes later.map { [it["action"], it["target"]] }, ["replace", "step_0_header_deployment_#{@deployment.id}"]
    assert_includes later.map { it["target"] }, "steps_deployment_#{@deployment.id}"
  end
end
