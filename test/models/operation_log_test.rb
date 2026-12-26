require "test_helper"

class OperationLogTest < ActiveSupport::TestCase
  setup do
    app = apps(:smol_roda)
    action = Operations::Apps::Create.create!(server: app.server, target: app)

    list = Ssh::Command.new("dokku --quiet apps:list")
    list.start
    list.append_output(:stdout, "smol-roda\n")
    list.append_output(:stdout, "other-app\n")
    list.finish(0)

    restart = Ssh::Command.new("dokku ps:restart smol-roda")
    restart.start
    restart.append_output(:stderr, "restart failed\n")
    restart.finish(1)

    interrupted = Ssh::Command.new("dokku ps:report smol-roda")
    interrupted.start

    @log = action.create_log!(ssh_commands: [list, restart, interrupted]).reload
  end

  test "to_s renders each command as readable text" do
    assert_equal <<~LOG.chomp, @log.to_s
      $ dokku --quiet apps:list
      smol-roda
      other-app

      $ dokku ps:restart smol-roda
      restart failed
      Exit code: 1

      $ dokku ps:report smol-roda
    LOG
  end

  test "text_output joins the output of every command" do
    assert_equal "smol-roda\nother-app\nrestart failed\n", @log.text_output
  end

  test "empty log renders as empty text" do
    @log.update!(ssh_commands: [])

    assert_equal "", @log.reload.to_s
    assert_equal "", @log.text_output
  end

  test "failure_line is the last line of the failed command that mentions an error" do
    build = Ssh::Command.new("dokku ps:rebuild shop")
    build.start
    build.append_output(:stdout, "Building\n\e[31mError: no such file\e[0m\ncleaning up\n")
    build.finish(1)
    @log.update!(ssh_commands: [build])

    assert_equal "Error: no such file", @log.reload.failure_line
  end

  test "failure_line is nil when every command succeeded" do
    @log.update!(ssh_commands: [])

    assert_nil @log.failure_line
  end
end
