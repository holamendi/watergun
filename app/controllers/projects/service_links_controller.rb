class Projects::ServiceLinksController < Projects::BaseController
  def create
    service = @project.services.kept.find(params[:service_id])
    app = @project.apps.kept.find(params[:app_id])
    ServiceLink::CreateServiceLink.new(service:, app:).save!

    redirect_to project_service_path(@project, service), notice: "Connecting #{app.name}", status: :see_other
  end

  def destroy
    service_link = ServiceLink.kept.where(service: @project.services.kept).find(params[:id])
    ServiceLink::DestroyServiceLink.new(service_link).destroy

    redirect_to project_service_path(@project, service_link.service), notice: "Disconnecting #{service_link.app.name}", status: :see_other
  end
end
