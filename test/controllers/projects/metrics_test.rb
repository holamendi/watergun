require "test_helper"

class Projects::MetricsTest < ActionDispatch::IntegrationTest
  test "charts round their readings, because the tooltip shows them as they are" do
    app = apps(:domain_test_app)
    container = app.containers.create!(server: app.server, cid: "web", name: "domain-test-app.web.1", checked_at: Time.current,
      cpu_percentage: 14.3, memory_percentage: 1, memory_limit_bytes: 1.gigabyte)
    container.checks.create!(account: app.account, timestamp: 5.minutes.ago, cpu_percentage: 14.366235240991045,
      memory_percentage: 1, memory_used_bytes: 312_345_678)
    sign_in users(:bobby)

    get cpu_chart_project_app_metrics_path(app.project, app)
    assert_includes response.body, "14.4"
    refute_includes response.body, "14.36"

    get memory_chart_project_app_metrics_path(app.project, app)
    assert_match(/298(\.0)?"?\]/, response.body)
  end
end
