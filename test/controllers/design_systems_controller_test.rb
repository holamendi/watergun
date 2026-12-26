require "test_helper"

class DesignSystemsControllerTest < ActionDispatch::IntegrationTest
  test "shows the components" do
    sign_in users(:bobby)

    get design_system_path

    assert_response :success
    %w[page-header section-header notice empty-state danger-zone meter form-field].each do |name|
      assert_select "[data-ui-component='#{name}']"
    end
  end
end
