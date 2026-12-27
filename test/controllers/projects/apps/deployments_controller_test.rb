require "test_helper"

class Projects::Apps::DeploymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @github_repo = github_repos(:smol_roda)
    @app = @github_repo.app
    @account = @app.account
    @project = @app.project
    @server = @app.server
    @user = @account.users.first

    sign_in @user
  end

  describe "#index" do
    test "leads to the app, which lists its versions" do
      get project_app_deployments_path(@project, @app)

      assert_redirected_to project_app_path(@project, @app)
    end
  end

  describe "#show" do
    test "shows the log by step and marks the line that explains the failure" do
      deployment = deployments(:success_deployment)
      deployment.update!(commit_message: "Upgrade to Ruby 4", status: :error)
      operation = Operations::Apps::Deploy.create!(server: @server, target: deployment)
      operation.create_log!(ssh_commands: [
        {cmd: "dokku git:sync smol-roda", exit_code: 0, output: [{data: "-----> Cloning\n"}]},
        {cmd: "dokku ps:rebuild smol-roda", exit_code: 1, output: [{data: "#8 [4/6] RUN bundle install\n#8 1.2 Error: <b>wrong Ruby</b>\n"}]}
      ])

      get project_app_deployment_path(@project, @app, deployment)

      assert_response :success
      assert_select "h1", text: "Upgrade to Ruby 4"
      assert_select ".deploy-step h2", text: "Fetch the code"
      assert_select ".deploy-step h2", text: "bundle install"
      assert_select ".deploy-line-cause", count: 1, text: "#8 1.2 Error: <b>wrong Ruby</b>"
      assert_select ".deploy-end", text: /2 more build steps were not reached/
      assert_select ".deploy-rail a.deploy-rail-step-failed", text: "bundle install"
      assert_select "form input[name='sha'][value='#{deployment.sha}']"
      assert_select "button", text: "Try again"
      assert_select "button", text: "Deploy newest commit"
      assert_select "a[href='#{project_app_path(@project, @app)}']", text: @app.name
    end

    test "says so when there is no log" do
      get project_app_deployment_path(@project, @app, deployments(:success_deployment))

      assert_response :success
      assert_select ".deploy-end", text: /No log was kept/
    end

    test "waits for the first lines of a deploy in progress" do
      get project_app_deployment_path(@project, @app, deployments(:deploying_deployment))

      assert_response :success
      assert_select ".deploy[data-deploy-log-running-value='true']"
      assert_select ".deploy-end", text: /Waiting for the first lines/
      assert_select "button", text: "Try again", count: 0
      assert_select "turbo-cable-stream-source[signed-stream-name]"
    end
  end

  describe "#create" do
    test "creates a deployment with the last commit when no sha is provided" do
      VCR.use_cassette("github/valid_commit") do
        assert_difference -> { @app.deployments.count }, 1 do
          post project_app_deployments_url(project_id: @project.id, app_id: @app.id)
        end
      end

      deployment = @app.deployments.last
      assert_equal "pending", deployment.status
      assert_equal @github_repo.repo, deployment.repo
      assert deployment.sha.present?

      assert_operation_scheduled(
        Operations::Apps::Deploy,
        server: @server,
        target: deployment,
        payload: {
          dokku_app_id: @app.dokku_id,
          repo: deployment.repo,
          sha: deployment.sha
        }
      )

      assert_redirected_to project_app_deployment_path(@project, @app, deployment)
    end

    test "creates a deployment with the provided sha" do
      sha = "714b020"

      VCR.use_cassette("github/valid_commit_with_sha_714b020") do
        assert_difference -> { @app.deployments.count }, 1 do
          post project_app_deployments_url(project_id: @project.id, app_id: @app.id, params: {sha:})
        end
      end

      deployment = @app.deployments.last
      assert_equal "pending", deployment.status
      assert_equal @github_repo.repo, deployment.repo
      assert_equal sha, deployment.short_sha

      assert_operation_scheduled(
        Operations::Apps::Deploy,
        server: @server,
        target: deployment,
        payload: {
          dokku_app_id: @app.dokku_id,
          repo: deployment.repo,
          sha: deployment.sha
        }
      )

      assert_redirected_to project_app_deployment_path(@project, @app, deployment)
    end

    test "fails when the sha is not found" do
      sha = "invalid"

      VCR.use_cassette("github/invalid_commit") do
        assert_no_difference -> { @app.deployments.count } do
          post project_app_deployments_url(project_id: @project.id, app_id: @app.id, params: {sha:})
        end
      end

      assert_turbo_stream action: "append", target: "toasts", status: :unprocessable_content do
        assert_select "p", text: "Invalid deployment parameters"
      end
    end
  end

  describe "#logs" do
    test "renders the deployment log as plain text" do
      deployment = deployments(:success_deployment)
      action = Operations::Apps::Deploy.create!(server: @server, target: deployment)
      command = Ssh::Command.new("git push dokku main")
      command.start
      command.append_output(:stdout, "-----> Deploying smol-roda\n")
      command.finish(0)
      action.create_log!(ssh_commands: [command])

      get logs_project_app_deployment_path(@project, @app, deployment)

      assert_response :success
      assert_equal "text/plain", response.media_type
      assert_equal "$ git push dokku main\n-----> Deploying smol-roda", response.body
    end
  end
end
