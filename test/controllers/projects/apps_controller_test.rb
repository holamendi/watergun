require "test_helper"

class Projects::AppsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:default)
    @project = projects(:default)
    @app = apps(:smol_roda)
    @user = users(:bobby)

    sign_in @user
  end

  describe "#index" do
    test "leads to the project, which lists its apps" do
      get project_apps_path(@project)

      assert_redirected_to project_path(@project)
    end
  end

  describe "#show" do
    test "shows the live version, and offers the older ones" do
      old = @app.deployments.create!(sha: "0ld0ld0ld", repo: "a/b", status: :success, finished_at: 2.days.ago, commit_message: "First")
      live = @app.deployments.create!(sha: "11fe11fe", repo: "a/b", status: :success, finished_at: 1.day.ago, commit_message: "Second")
      failed = @app.deployments.create!(sha: "bad0bad0", repo: "a/b", status: :error, finished_at: 1.hour.ago, commit_message: "Third")

      get project_app_path(@project, @app)

      assert_response :success
      assert_select ".live h2", text: "Second"
      assert_select "[data-ui-component='notice']", text: /Third didn’t go live/ do
        assert_select "a[href='#{project_app_deployment_path(@project, @app, failed)}']"
      end
      assert_select "#deployment_#{old.id} form[data-turbo-confirm] input[name='sha'][value='0ld0ld0ld']"
      assert_select "#deployment_#{live.id} form", count: 0
      assert_select "#deployment_#{failed.id} form", count: 0
      assert_select "form[action='#{project_app_deployments_path(@project, @app)}'] button", text: "Deploy main"
    end

    test "explains why an app without a github repo cannot be deployed" do
      app = apps(:domain_test_app)

      get project_app_path(app.project, app)

      assert_response :success
      assert_select "[data-ui-component='empty-state']", text: /No repository connected/
      assert_select "form[action='#{project_app_deployments_path(app.project, app)}']", count: 0
    end
  end

  describe "#edit" do
    test "redirects to settings" do
      get edit_project_app_path(@project, @app)

      assert_redirected_to project_app_settings_path(@project, @app)
    end
  end

  describe "app tabs" do
    test "are overview, logs and settings" do
      get project_app_path(@project, @app)

      assert_equal ["Overview", "Logs", "Settings"], css_select("nav[aria-label='App'] a").map(&:text)
      assert_select "nav[aria-label='App'] a[aria-current='page'][href='#{project_app_path(@project, @app)}']"
    end
  end

  describe "settings pages" do
    test "renders general settings page" do
      get project_app_settings_path(@project, @app)

      assert_response :success
      assert_select "body", /General/
      assert_select "a[href='#{project_app_env_variables_path(@project, @app)}']"
      assert_select "a[href='#{project_app_domains_path(@project, @app)}']"
      assert_select "[data-ui-component='danger-zone']"
      assert_select "a[data-ui-component='button'][data-turbo-method='delete'][href='#{project_app_path(@project, @app)}']"
    end
  end
end
