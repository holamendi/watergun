require "test_helper"

class Projects::ServiceLinksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @project = projects(:default)
    @app = apps(:smol_roda)
    @service = services(:redis)
    sign_in users(:bobby)
  end

  test "connects an app to a service" do
    assert_difference -> { ServiceLink.count } do
      post project_service_links_path(@project, service_id: @service, app_id: @app)
    end

    assert_redirected_to project_service_path(@project, @service)
    assert_equal "services.link", Operation.last.slug
  end

  test "disconnects an app from a service" do
    ServiceLink::CreateServiceLink.new(service: @service, app: @app).save!
    link = ServiceLink.last
    link.active!

    get project_service_path(@project, @service)
    assert_select "a[data-turbo-method='delete'][data-turbo-confirm][href='#{project_service_link_path(@project, link)}']", text: "Disconnect"

    delete project_service_link_path(@project, link)

    assert_redirected_to project_service_path(@project, @service)
    assert link.reload.discarded?
    assert_equal "services.unlink", Operation.last.slug
  end

  test "refuses apps and links of another project" do
    other = accounts(:default).projects.create!(name: "Other", server: servers(:amd))
    ServiceLink::CreateServiceLink.new(service: @service, app: @app).save!

    assert_no_difference -> { ServiceLink.kept.count } do
      post project_service_links_path(other, service_id: @service, app_id: @app)
      assert_response :not_found
      delete project_service_link_path(other, ServiceLink.last)
      assert_response :not_found
    end
  end
end
