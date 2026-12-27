require "test_helper"

class HomesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @app = apps(:domain_test_app)
    @project = @app.project
    sign_in users(:bobby)
    post select_server_path(servers(:amd))
  end

  test "opens every project of the current server with its apps and services" do
    get root_path

    assert_response :success
    assert_select "h1", text: "Projects"
    assert_select "section.project h2 a[href='#{project_path(@project)}']", text: @project.name
    assert_select "section.project a[href='#{project_app_path(@project, @app)}']", text: /#{@app.name}/
    assert_select "section.project a[href='#{project_service_path(@project, services(:redis))}']", text: /Redis Database/
    assert_select ".project h2", text: projects(:arm_project).name, count: 0
    assert_select ".cause", count: 0
  end

  test "a failed deploy says why and leads to its log" do
    deployment = fail_deploy(@app, "error: no space left on device")

    get root_path

    assert_select ".project-about", text: /#{@app.name} failed to deploy/
    assert_select ".app-line:first-child", text: /#{@app.name}/
    assert_select ".cause", text: /no space left on device/ do
      assert_select "a[href='#{project_app_deployment_path(@project, @app, deployment)}']", text: "See why"
    end
  end

  test "projects with a failure come first" do
    other = accounts(:default).projects.create!(name: "Another", server: servers(:amd))
    fail_deploy(@app, "error: nope")

    get root_path

    assert_equal [@project.name, other.name], css_select(".project h2").map { it.text.strip }
    assert_equal [other.name, @project.name], css_select(".sidebar nav[aria-label='Projects'] > .nav-item").map { it.text.strip }
  end

  test "runs the same number of queries however many apps there are" do
    get root_path
    few = count_queries { get root_path }
    3.times { |i| servers(:amd).apps.create!(name: "Extra #{i}", project: @project) }

    assert_equal few, count_queries { get root_path }
  end

  test "without a server it explains, and pages that need one lead back to it" do
    delete session_path
    user = User.create!(email: "new@example.com", password: "abc123456")
    Account.create!(name: "New").memberships.create!(user:)
    post session_path, params: {session: {email: user.email, password: "abc123456"}}

    get root_path
    assert_response :success
    assert_select "[data-ui-component='empty-state']", text: /No server connected/

    get operations_path
    assert_redirected_to root_path
  end

  test "the sidebar opens the current project, and search covers everything" do
    get root_path
    assert_select ".sidebar a[href='#{project_path(@project)}']", text: /#{@project.name}/
    assert_select ".sidebar .nav-tree", count: 0
    assert_select ".sidebar [data-ui-component='meter']", count: 3
    assert_select "dialog#search [role='option']", text: /#{@app.name}/
    assert_select "dialog#search [role='option']", text: /#{services(:postgres).name}/

    get project_app_path(@project, @app)
    assert_select ".sidebar .nav-tree" do
      assert_select "a[aria-current='page'][href='#{project_app_path(@project, @app)}']"
      assert_select "a[href='#{project_service_path(@project, services(:redis))}']"
    end
  end

  test "the old list of projects leads home" do
    get "/projects"

    assert_redirected_to root_path
  end

  test "requires signing in" do
    delete session_path
    get root_path

    assert_response :redirect
  end

  private

  def fail_deploy(app, output)
    deployment = app.deployments.create!(sha: "9a38b748bc4a", repo: "example/shop")
    deployment.error!
    operation = Operations::Apps::Deploy.create!(server: app.server, target: deployment)
    operation.create_log!(ssh_commands: [{cmd: "dokku ps:rebuild shop", exit_code: 1, output: [{data: "#{output}\n"}]}])
    deployment
  end

  def count_queries(&)
    count = 0
    ActiveSupport::Notifications.subscribed(->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }, "sql.active_record", &)
    count
  end
end
