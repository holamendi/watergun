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
    server.projects.kept.includes(:apps, :services).order(:name).to_a.tap do |projects|
      App.preload_latest_deployments(projects.flat_map(&:kept_apps))
    end
  end

  def kept_apps
    apps.select(&:kept?).sort_by { it.name.downcase }
  end

  def kept_services
    services.select(&:kept?).sort_by { it.name.downcase }
  end

  def failing?
    kept_apps.any? { it.health == :failed }
  end
end
