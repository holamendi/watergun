class Projects::Apps::DeploymentsController < Projects::Apps::BaseController
  def index
    redirect_to project_app_path(@project, @app)
  end

  def show
    @deployment = @app.deployments.kept.find(params[:id])
  end

  def create
    @deployment = Deployment::CreateDeployment.new(app: @app, commit_sha: params[:sha]).save!

    redirect_to project_app_deployment_path(@project, @app, @deployment), status: :see_other
  rescue ActiveModel::ValidationError
    render turbo_stream: stream_toast("Invalid deployment parameters"), status: :unprocessable_content
  end

  def logs
    @deployment = @app.deployments.kept.finished.find(params[:id])
    render plain: @deployment.operation.log.to_s
  end
end
