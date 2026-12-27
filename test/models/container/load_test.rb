require "test_helper"

class Container::LoadTest < ActiveSupport::TestCase
  setup { @app = apps(:domain_test_app) }

  test "adds up the containers that run" do
    checked_at = 30.minutes.ago
    [[10, 100], [20, 200]].each_with_index do |(cpu, memory), index|
      container = create_container("web-#{index}", cpu:, memory:)
      container.checks.create!(account: @app.account, timestamp: checked_at, cpu_percentage: cpu, memory_percentage: 1, memory_used_bytes: memory)
      container.checks.create!(account: @app.account, timestamp: 2.days.ago, cpu_percentage: 90, memory_percentage: 1)
    end
    create_container("old", cpu: 50, memory: 999, status: :stopped)

    load = Container::Load.new(@app)

    assert load.running?
    assert_equal 30, load.cpu
    assert_equal 300, load.memory_bytes
    assert_equal [30.0], load.cpu_by_hour
    assert_equal [300], load.memory_by_hour.map(&:to_i)
  end

  test "is empty for an app that never ran" do
    load = Container::Load.new(@app)

    refute load.running?
    assert_equal 0, load.memory_bytes
    assert_empty load.cpu_by_hour
  end

  private

  def create_container(cid, cpu:, memory:, status: :running)
    @app.containers.create!(server: @app.server, cid:, name: "domain-test-app.web.1", checked_at: Time.current,
      cpu_percentage: cpu, memory_percentage: 1, memory_used_bytes: memory, status:)
  end
end
