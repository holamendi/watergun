class Deployment < ApplicationRecord
  include LogStreamable
  include Operable

  belongs_to :account, default: -> { app.account }
  belongs_to :app
  belongs_to :user, default: -> { Current.user }, optional: true
  belongs_to :github_event, class_name: "Github::Event", optional: true

  store_attribute :data, :author_login, :string
  store_attribute :data, :author_url, :string
  store_attribute :data, :author_avatar_url, :string
  store_attribute :data, :author_date, :datetime
  store_attribute :data, :commit_message, :string
  store_attribute :data, :commit_html_url, :string

  enum :status, Enum[:pending, :deploying, :success, :error], default: :pending
  enum :source, Enum[:web, :api_v1, :github_webhook]

  attribute :source, :string, default: -> { Current.source }

  scope :kept, -> { joins(:app).merge(App.kept) }
  scope :finished, -> { where.not(finished_at: nil) }

  delegate :github_repo, :server, to: :app

  before_validation on: :create do
    self.repo ||= github_repo.repo
  end

  def short_sha
    sha&.first(7)
  end

  def commit_title
    commit_message&.lines&.first&.strip
  end

  def name
    commit_title || "Deploy ##{id}"
  end

  def log(complete: finished?)
    Deployment::Log.new(operation&.log&.ssh_commands, complete:)
  end

  # The line of the log that says why it failed, or what stopped it before there was one.
  def failure_cause
    return unless error?

    log.cause || operation&.failure_reason
  end

  def in_progress?
    pending? || deploying?
  end

  def finished?
    finished_at.present?
  end

  def deploying!(at = Time.current)
    update!(status: :deploying, started_at: at)
  end

  def success!(at = Time.current)
    transaction do
      update!(status: :success, finished_at: at)
      app.touch(:deployed_at)
    end
  end

  def error!(at = Time.current)
    update!(status: :error, finished_at: at)
  end

  def duration
    return unless started_at && finished_at

    finished_at - started_at
  end
end
