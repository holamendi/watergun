require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:default)
    @server = @account.servers.first
    @project = projects(:default)

    sign_in users(:bobby)
  end

  describe "#show" do
    test "renders the project name" do
      get project_path(@project)

      assert_response :success
      assert_select "h1", text: @project.name
    end

    test "renders project title" do
      get project_path(@project)

      assert_response :success
      assert_select "h1", text: @project.name
    end

    test "lists apps with links" do
      app = apps(:smol_roda)
      get project_path(@project)

      assert_response :success
      assert_select "a[href='#{project_app_path(@project, app)}']", text: /#{app.name}/
    end

    test "lists services with links" do
      service = services(:postgres)
      get project_path(@project)

      assert_response :success
      assert_select "a[href='#{project_service_path(@project, service)}']", text: /#{service.name}/
    end

    test "leads to everything that can be added" do
      get project_path(@project)

      assert_response :success
      assert_select "a[href='#{new_project_addition_path(@project)}']", text: "Add to project"
    end

    test "maps which address leads to which app and what the app uses" do
      app = apps(:smol_roda)
      app.domains.create!(hostname: "shop.example.com", is_default: true)
      ServiceLink::CreateServiceLink.new(service: services(:redis), app:).save!

      get project_path(@project)

      assert_select ".map a[data-map-target='address'][data-app='#{app.id}'][href='http://shop.example.com']"
      assert_select ".map a[data-map-target='app'][data-app='#{app.id}'][data-services='#{services(:redis).id}']", text: /Uses Redis Database/
      assert_select ".map a[data-map-target='service'][data-service='#{services(:redis).id}']"
    end

    test "tells what changed in this project only" do
      Operations::Apps::Restart.create!(server: servers(:amd), target: apps(:smol_roda)).update!(status: :success, finished_at: Time.current)
      other = Project.create!(name: "Other", server: servers(:amd))

      get project_path(@project)
      assert_select ".feed-item", text: /Smol Roda was restarted/

      get project_path(other)
      assert_select ".feed-item", count: 0
    end

    test "renders ui page header shell" do
      get project_path(@project)

      assert_response :success
      assert_select "[data-ui-component='page-header']"
    end

    test "an empty project starts with adding something" do
      empty_project = @account.projects.create!(name: "Empty Project", server: @server)

      get project_path(empty_project)

      assert_response :success
      assert_select "[data-ui-component='empty-state'] a[href='#{new_project_addition_path(empty_project)}']"
    end
  end

  describe "#create" do
    test "creates a project for the current account" do
      assert_difference -> { Project.count }, 1 do
        post projects_url, params: {project: {name: "Test"}}
      end

      project = Project.last

      assert_equal project.server, @server
      assert_equal project.account, @account
      assert_equal project.name, "Test"
      assert_redirected_to project_url(project)
    end

    test "does not create a project when the name is not present" do
      assert_no_difference -> { Project.count } do
        post projects_url, params: {project: {name: ""}}, as: :turbo_stream
      end

      assert_response :success
      assert_includes response.body, "turbo-stream"
    end

    test "does not create a project when the name exists" do
      project = projects(:default)

      assert_no_difference -> { Project.count } do
        post projects_url, params: {project: {name: project.name}}, as: :turbo_stream
      end

      assert_response :success
      assert_includes response.body, "turbo-stream"
    end
  end
end
