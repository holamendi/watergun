class ServiceLink::DestroyServiceLink
  def initialize(service_link)
    @service_link = service_link
  end

  def destroy
    @service_link.discard
    Operations::Services::Unlink.run_later!(@service_link.server, @service_link)
  end
end
