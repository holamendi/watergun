class Operations::Apps::AddDomain < Operations::Action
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
    add_dokku_domain!
  rescue Ssh::CommandExecutionError
    domain.error!
    raise
  else
    domain.active!
    schedule_enable_ssl!
  end

  def add_dokku_domain!
    execute!(Dokku::Domains::AddCommand.new(app: dokku_app_id, domain: hostname))
  end

  def schedule_enable_ssl!
    return unless app.deployed?
    return unless app.all_domains_resolve_to_server?

    Operations::Apps::EnableSsl.run_later!(server, app)
  end
end
