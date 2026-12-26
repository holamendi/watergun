require "test_helper"

class AppsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @project = projects(:default)
    sign_in users(:bobby)
    post select_server_path(servers(:amd))
  end

  test "new works as a page" do
    get new_app_path(project_id: @project.id)

    assert_response :success
    assert_select "h1", text: "New app"
    assert_select "select[name='create_app[project_id]'] option", count: 1, text: @project.name
    assert_select "a[href='#{root_path}']", text: "Cancel"
  end

  test "new works in the dialog" do
    get new_app_path, headers: {"Turbo-Frame" => "new_app"}

    assert_response :success
    assert_select "turbo-frame#new_app button[data-action='dialog#close']", text: "Cancel"
  end

  test "create leaves the dialog for the new app" do
    assert_difference -> { @project.apps.count } do
      VCR.use_cassette("github/valid_repo_and_branch") do
        post apps_path, params: {create_app: valid_params}, headers: {"Turbo-Frame" => "new_app"}
      end
    end

    assert_response :success
    assert_select "turbo-stream[action='redirect'][url='#{project_app_deployments_path(@project, App.last)}']"
  end

  test "create from the page redirects to the new app" do
    VCR.use_cassette("github/valid_repo_and_branch") do
      post apps_path, params: {create_app: valid_params}
    end

    assert_redirected_to project_app_deployments_path(@project, App.last)
  end

  test "create shows what is missing beside the field" do
    assert_no_difference -> { App.count } do
      post apps_path, params: {create_app: valid_params.merge(repo: "", branch: "")}
    end

    assert_response :unprocessable_content
    assert_select "#create_app_repo[aria-invalid='true']"
    assert_select "#create_app_repo_error", text: "Repository can't be blank"
  end

  test "create refuses a project outside the current server" do
    foreign = Project.create!(name: "Foreign", server: servers(:other_server))

    [foreign, projects(:arm_project)].each do |project|
      assert_no_difference -> { App.count } do
        VCR.use_cassette("github/valid_repo_and_branch") do
          post apps_path, params: {create_app: valid_params.merge(project_id: project.id)}
        end
      end
      assert_response :unprocessable_content
    end
  end

  private

  def valid_params
    {project_id: @project.id, repo: "holamendi/smol-roda", branch: "main", webhook_deploy: "1"}
  end
end
