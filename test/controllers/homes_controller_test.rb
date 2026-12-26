require "test_helper"

class HomesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @app = apps(:domain_test_app)
    sign_in users(:bobby)
    post select_server_path(servers(:amd))
  end

  test "lists the apps of the current server with its load" do
    get root_path

    assert_response :success
    assert_select "h1", text: "Home"
    assert_select "[data-ui-component='meter']", count: 3
    assert_select "a.row[href='#{project_app_deployments_path(@app.project, @app)}']", text: /#{@app.name}/
    assert_select "[data-ui-component='notice']", count: 0
  end

  test "a failed deploy comes first with its cause and the next step" do
    deployment = @app.deployments.create!(sha: "9a38b748bc4a", repo: "example/shop")
    deployment.error!

    get root_path

    assert_select "[data-ui-component='notice']", text: /#{@app.name} failed to deploy/ do
      assert_select "a[href='#{project_app_deployment_path(@app.project, @app, deployment)}']", text: "Open log"
      assert_select "form[action='#{project_app_deployments_path(@app.project, @app)}']" do
        assert_select "input[name='sha'][value='9a38b748bc4a']"
        assert_select "button", text: "Retry"
      end
    end
    assert_select "a.row[href='#{project_app_deployments_path(@app.project, @app)}']", count: 0
  end

  test "without a server it explains, and pages that need one lead back to it" do
    delete session_path
    user = User.create!(email: "new@example.com", password: "abc123456")
    Account.create!(name: "New").memberships.create!(user:)
    post session_path, params: {session: {email: user.email, password: "abc123456"}}

    get root_path
    assert_response :success
    assert_select "[data-ui-component='empty-state']", text: /No server connected/

    [services_path, operations_path, projects_path, new_app_path].each do |path|
      get path
      assert_redirected_to root_path
    end
  end

  test "sidebar and search cover every project, app and service" do
    get root_path

    assert_select ".sidebar a[href='#{project_path(@app.project)}']", text: /#{@app.project.name}/
    assert_select "dialog#search [role='option']", text: /#{@app.name}/
    assert_select "dialog#search [role='option']", text: /#{services(:postgres).name}/
  end

  test "requires signing in" do
    delete session_path
    get root_path

    assert_response :redirect
  end
end
