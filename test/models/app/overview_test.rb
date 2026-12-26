require "test_helper"

class App::OverviewTest < ActiveSupport::TestCase
  setup do
    @server = servers(:amd)
    @running = apps(:domain_test_app)
    @other = apps(:smol_roda)
  end

  test "puts failed apps first" do
    @other.deployments.create!(sha: "abc", repo: "example/shop", status: :error)

    overview = App::Overview.new(@server.apps)

    assert_equal [@other, @running], overview.rows.map(&:app)
    assert_equal [@other], overview.failed.map(&:app)
    assert_equal [@running], overview.others.map(&:app)
  end

  test "leaves out deleted apps" do
    @other.discard!

    assert_equal [@running], App::Overview.new(@server.apps).rows.map(&:app)
  end

  test "adds up the load of all containers of an app" do
    checked_at = 30.minutes.ago
    [[10, 100], [20, 200]].each_with_index do |(cpu, memory), index|
      container = create_container("web-#{index}", memory:)
      container.checks.create!(account: @server.account, timestamp: checked_at, cpu_percentage: cpu, memory_percentage: 1)
      container.checks.create!(account: @server.account, timestamp: 2.days.ago, cpu_percentage: 90, memory_percentage: 1)
    end
    create_container("old", memory: 999, status: :stopped)

    row = App::Overview.new(@server.apps).rows.find { it.app == @running }

    assert_equal 300, row.memory_bytes
    assert_equal [30.0], row.cpu
  end

  test "runs the same number of queries however many apps there are" do
    few = count_queries { App::Overview.new(@server.apps).rows }
    3.times { |i| @server.apps.create!(name: "Extra #{i}", project: projects(:default)) }

    assert_equal few, count_queries { App::Overview.new(@server.apps).rows }
  end

  private

  def create_container(cid, memory:, status: :running)
    @running.containers.create!(server: @server, cid:, name: "domain-test-app.web.1", checked_at: Time.current,
      cpu_percentage: 1, memory_percentage: 1, memory_used_bytes: memory, status:)
  end

  def count_queries(&)
    count = 0
    ActiveSupport::Notifications.subscribed(->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }, "sql.active_record", &)
    count
  end
end
