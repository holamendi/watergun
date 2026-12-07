class Operations::Apps::RemoveDomain < Operations::Action
  include Operations::AppScoped

  attribute :domain_id, :integer
  attribute :hostname, :string

  validates :domain_id, :hostname, presence: true

  def self.from(domain)
    new(domain_id: domain.id, app_id: domain.app_id, dokku_app_id: domain.app.dokku_id, hostname: domain.hostname)
  end

  def domain
    @domain ||= Domain.find(domain_id)
  end

  private

  def run
    domain.deleting!
    remove_dokku_domain!
  rescue Ssh::CommandExecutionError
    domain.error!
    raise
  else
    domain.destroy!
  end

  def remove_dokku_domain!
    execute!(Dokku::Domains::RemoveCommand.new(app: dokku_app_id, domain: hostname))
  end
end
