require "test_helper"

class OperationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:default)
    @server = servers(:arm)
    sign_in users(:bobby)
  end

  describe "#index" do
    test "lists operations for the current server" do
      get operations_url
      assert_response :success
    end
  end

  describe "#show" do
    test "displays operation details" do
      operation = operations(:deploy_success)
      get operation_url(operation)
      assert_response :success
      assert_select "a[data-ui-component='back-link'][href='#{operations_path}']"
      assert_select "[data-ui-component='page-header']"
      assert_select ".log-panel"
    end

    test "displays failed operation with failure message" do
      operation = operations(:deploy_failed)
      get operation_url(operation)
      assert_response :success
      assert_includes response.body, operation.failure_message
    end

    test "displays running operation" do
      operation = operations(:deploy_running)
      get operation_url(operation)
      assert_response :success
      assert_includes response.body, "The log appears when this finishes"
    end

    test "returns 404 for operation from another account" do
      operation = operations(:other_account_action)
      get operation_url(operation)
      assert_response :not_found
    end
  end

  describe "#rerun" do
    test "queues a re-run of a failed operation and shows it" do
      operation = Operations::Apps::Restart.create!(server: @server, target: apps(:smol_roda))
      operation.update!(status: :failure, running_at: 1.minute.ago, finished_at: Time.current)

      get operation_url(operation)
      assert_select "a[href='#{operation_rerun_path(operation)}'][data-turbo-method='post']", text: "Re-run"

      assert_difference -> { Operation.count } do
        post operation_rerun_url(operation)
      end

      rerun = Operation.last
      assert_redirected_to operation_url(rerun)
      assert_equal operation, rerun.rerun_of

      get operation_url(rerun)
      assert_select "a[href='#{operation_path(operation)}']", text: "##{operation.id}"
    end

    test "does not re-run operations that can't be re-run" do
      operation = operations(:deploy_success)

      get operation_url(operation)
      assert_select "a[href='#{operation_rerun_path(operation)}']", count: 0

      assert_no_difference -> { Operation.count } do
        post operation_rerun_url(operation)
      end
      assert_redirected_to operation_url(operation)
    end

    test "returns 404 for an operation from another account" do
      operation = operations(:other_account_action)
      operation.update_columns(status: "failure")

      assert_no_difference -> { Operation.count } do
        post operation_rerun_url(operation)
      end
      assert_response :not_found
    end
  end
end
