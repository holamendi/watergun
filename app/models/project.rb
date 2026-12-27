class Project < ApplicationRecord
  include Discard::Model

  belongs_to :account, default: -> { server.account }
  belongs_to :server

  has_many :apps, dependent: :destroy
  has_many :deployments, through: :apps, source: :deployments
  has_many :services, dependent: :destroy

  validates :name, presence: true, uniqueness: {scope: :account_id, conditions: -> { undiscarded }}

  # Projects of a server with everything the sidebar and search show.
  def self.for_navigation(server)
    server.projects.kept.includes(:services, apps: [:github_repo, :default_domain]).order(:name).to_a.tap do |projects|
      App.preload_latest_deployments(projects.flat_map(&:kept_apps))
    end
  end

  def kept_apps
    apps.select(&:kept?).sort_by { it.name.downcase }
  end

  def kept_services
    services.select(&:kept?).sort_by { it.name.downcase }
  end

  # What needs a person first, then by name.
  def apps_by_urgency
    kept_apps.sort_by.with_index { |app, index| [App::HEALTH_ORDER.index(app.health), index] }
  end

  def failing_apps
    kept_apps.select { it.health == :failed }
  end

  def failing?
    failing_apps.any?
  end

  def health
    return :not_deployed if kept_apps.empty?

    apps_by_urgency.first.health
  end
end
