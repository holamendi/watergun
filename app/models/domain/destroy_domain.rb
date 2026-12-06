class Domain::DestroyDomain
  def initialize(domain)
    @domain = domain
  end

  def destroy
    @domain.discard
    Operations::Apps::RemoveDomain.run_later!(@domain.server, @domain)
  end
end
