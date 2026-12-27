require "test_helper"

class Projects::AdditionsControllerTest < ActionDispatch::IntegrationTest
  Repository = Struct.new(:full_name, :default_branch, :pushed_at)

  setup do
    @project = projects(:default)
    sign_in users(:bobby)
  end

  test "offers code and every kind of service" do
    get new_project_addition_path(@project)

    assert_response :success
    assert_select "turbo-frame#repositories[src='#{project_repositories_path(@project)}']"
    Service::CATALOG.values.flat_map(&:keys).each do |type|
      assert_select "a[href='#{new_project_service_path(@project, service_type: type)}']"
    end
  end

  test "repositories lead to a form that is filled in" do
    Github::Installation.any_instance.stubs(:repositories).returns([
      Repository.new("example/shop", "trunk", 2.hours.ago), Repository.new(github_repos(:smol_roda).repo, "main", 1.day.ago)
    ])

    get project_repositories_path(@project)

    path = new_project_app_path(@project, repo: "example/shop", branch: "trunk")
    assert_select "turbo-frame#repositories a[href='#{path}']", text: /Pushed 2 h ago/
    assert_select "a", text: /#{github_repos(:smol_roda).repo}/, count: 0

    get path
    assert_select "input[name='create_app[repo]'][value='example/shop']"
    assert_select "input[name='create_app[branch]'][value='trunk']"
  end

  test "typing a repository still works while GitHub is down" do
    Github::Installation.any_instance.stubs(:repositories).raises(Octokit::ServiceUnavailable)

    get project_repositories_path(@project)

    assert_response :success
    assert_select "turbo-frame#repositories", text: /GitHub didn't answer/
    assert_select "a[href='#{new_project_app_path(@project)}']", text: /Another repository/
  end

  test "a service form knows its type, and asks when it does not" do
    get new_project_service_path(@project, service_type: "postgres")
    assert_select "h1", text: "New PostgreSQL"
    assert_select "input[type='hidden'][name='create_service[service_type]'][value='postgres']"

    get new_project_service_path(@project, service_type: "nonsense")
    assert_select "input[type='radio'][name='create_service[service_type]']", count: Service::CATALOG.values.sum(&:size)
  end
end
