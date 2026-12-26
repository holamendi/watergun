require "test_helper"

class SettingsConsistencyTest < ActionDispatch::IntegrationTest
  setup do
    @project = projects(:default)
    @app = apps(:domain_test_app)
    sign_in users(:bobby)
  end

  test "settings pages keep one add action and closable dialogs" do
    [project_app_domains_path(@project, @app), project_app_storage_mounts_path(@project, @app), project_app_env_variables_path(@project, @app)].each do |path|
      get path
      assert_select "[data-ui-component='section-header'] .btn-primary", count: 1
      assert_select "dialog form[method='dialog'] button.btn-icon[aria-label='Close dialog']"
    end
    get new_project_app_env_variable_path(@project, @app)
    assert_select "form[method='dialog'] button.btn-icon[aria-label='Close dialog']"
  end

  test "general settings preserve three independent scoped saves" do
    get project_app_settings_path(@project, apps(:smol_roda))
    assert_response :success
    %w[app_form github_repo_form builder_form].each do |id|
      assert_select "form##{id}" do
        assert_select "button.btn-primary[type='submit']", count: 1
      end
    end
    assert_select ".danger-zone a.btn-danger[data-turbo-method='delete'][data-turbo-confirm]"
  end

  test "configuration dialogs share explicit cancel and submit footers including lazy forms" do
    [project_app_domains_path(@project, @app), project_app_storage_mounts_path(@project, @app), new_project_app_env_variable_path(@project, @app)].each do |path|
      get path
      assert_response :success
      assert_select ".modal-footer" do
        assert_select "button.btn-secondary[type='button'][data-action='dialog#close']", text: "Cancel"
        assert_select "button.btn-primary[type='submit']"
      end
    end
    variable = @app.env_variables.create!(name: "UI_FORM", value: "example-only")
    get edit_project_app_env_variable_path(@project, @app, variable)
    assert_select "turbo-frame#env_variable_form .modal-footer"
    assert_select "input[name='env_variable[name]'][readonly]"
  end
end
