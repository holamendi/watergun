class App < ApplicationRecord
  include Discard::Model
  include Containerizable
  include LogStreamable
  include Operable

  has_secure_token :deploy_token, length: 32

  TEMPORARY_STATUSES = %w[deploying restarting scaling stopping].freeze
  HEALTH_ORDER = %i[failed deploying not_deployed running].freeze

  belongs_to :account, default: -> { project.account }
  belongs_to :server, default: -> { project.server }
  belongs_to :project, touch: true

  has_many :domains, dependent: :destroy
  has_one :default_domain, -> { default }, class_name: "Domain"

  has_many :deployments, dependent: :destroy
  has_one :deployment, -> { success.recent }
  has_one :latest_deployment, -> { recent }, class_name: "Deployment"

  has_many :env_variables, dependent: :destroy
  has_many :storage_mounts, dependent: :destroy

  has_one :github_repo, class_name: "Github::Repo", dependent: :destroy

  has_many :service_links, dependent: :destroy
  has_many :services, through: :service_links

  enum :builder, Enum[:herokuish, :dockerfile, :nixpacks], default: :herokuish
  enum :status, Enum[:pending, :active, :deploying, :restarting, :scaling, :stopping, :deleted, :error], default: :pending

  scope :deployed, -> { where.not(deployed_at: nil) }

  before_create :set_dokku_id

  after_update_commit do
    broadcast_replace_later_to self, target: dom_id(self, :header), partial: "projects/apps/header", locals: {app: self}
    broadcast_refresh_later_to self, :overview
    broadcast_refresh_later_to project
    broadcast_refresh_later_to server, :apps
  end

  delegate :github_installation, to: :account

  # Loads the newest deployment of every app with one query. `includes` would
  # load each app's whole history to keep one row of it.
  def self.preload_latest_deployments(apps)
    newest = Deployment.where(app_id: apps.map(&:id)).group(:app_id).select("MAX(id)")
    deployments = Deployment.where(id: newest).index_by(&:app_id)

    apps.each { |app| app.association(:latest_deployment).target = deployments[app.id] }
  end

  # What a person wants to know first: did the last deploy fail, is something
  # moving, is it up? A failed deploy leaves the previous version running, so the
  # status column alone says "active" and hides it.
  def health
    return :deploying if temporary_status? || latest_deployment&.in_progress?
    return :failed if error? || latest_deployment&.error?
    return :running if active?

    :not_deployed
  end

  def pending_restart!
    update!(pending_restart: true)
  end

  def deployed?
    deployed_at.present?
  end

  def all_domains_resolve_to_server?
    domains.kept.all?(&:resolves_to_server?)
  end

  def temporary_status?
    status.in?(TEMPORARY_STATUSES)
  end

  private

  def set_dokku_id
    self.dokku_id = name.parameterize.dasherize if dokku_id.blank?

    loop do
      break unless server.apps.kept.exists?(dokku_id:)
      self.dokku_id = "#{name.parameterize}-#{SecureRandom.hex(4)}"
    end
  end
end
