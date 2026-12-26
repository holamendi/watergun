require "test_helper"

class ServicesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:bobby) }

  test "lists the services of the current server" do
    post select_server_path(servers(:amd))
    services(:mongo).discard!

    get services_path

    assert_response :success
    assert_select "a.row", count: 2
    assert_select "a[href='#{project_service_path(projects(:default), services(:redis))}']", text: /Redis Database/
  end

  test "says so when there are none" do
    post select_server_path(servers(:arm))

    get services_path

    assert_select "[data-ui-component='empty-state']"
  end
end
