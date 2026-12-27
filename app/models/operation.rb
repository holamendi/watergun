class Operation < ApplicationRecord
  belongs_to :account, default: -> { server.account }
  belongs_to :target, polymorphic: true, optional: true
  belongs_to :server
  belongs_to :user, default: -> { Current.user }, optional: true
  belongs_to :rerun_of, class_name: "Operation", optional: true

  has_one :log, class_name: "OperationLog", dependent: :destroy
  has_many :reruns, class_name: "Operation", foreign_key: :rerun_of_id, inverse_of: :rerun_of, dependent: :nullify

  enum :source, Enum[:web, :api_v1]
  enum :status, Enum[:queued, :running, :success, :failure, :cancelled, :error], default: :queued

  attribute :source, :string, default: -> { Current.source.presence || "web" }

  encrypts :payload

  validates :action_class, presence: {message: "is unknown for this slug"}, on: :create
  validate :validate_action, on: :create

  scope :queued_or_running, -> { where(status: %i[queued running]) }
  scope :failed, -> { where(status: %i[failure error]) }

  # Reading an app's variables back follows every deploy. It is only news when it fails.
  scope :noteworthy, -> { where.not(slug: "apps.pull_env").or(failed) }

  scope :about, ->(project) {
    apps = project.apps.select(:id)
    services = project.services.select(:id)

    {
      "App" => apps, "Service" => services,
      "Deployment" => Deployment.where(app_id: apps).select(:id), "Domain" => Domain.where(app_id: apps).select(:id),
      "StorageMount" => StorageMount.where(app_id: apps).select(:id), "ServiceLink" => ServiceLink.where(app_id: apps).select(:id)
    }.map { |target_type, target_id| where(target_type:, target_id:) }.reduce(:or)
  }

  # Loads who did it and what it was about, with the app behind it, in a few queries.
  def self.with_targets
    preload(:user, :target).to_a.tap do |operations|
      targets = operations.filter_map(&:target)
      {
        [Deployment, Domain, StorageMount] => {app: :project},
        [ServiceLink] => [:service, {app: :project}]
      }.each do |types, associations|
        records = targets.select { |target| types.include?(target.class) }
        ActiveRecord::Associations::Preloader.new(records:, associations:).call
      end
    end
  end

  delegate :persist_logs_interval, :on_failure, :on_logs_persisted, :perform, to: :action

  # Activity is grouped by day and can be filtered, so the page redraws itself.
  after_commit -> { broadcast_refresh_later_to account, :operations }
  # The final log is saved after the deploy itself has ended.
  after_commit -> { broadcast_refresh_later_to target }, if: -> { target.is_a?(Deployment) }

  def action_class
    klass = "Operations::#{slug.to_s.tr(".", "/").camelize}".safe_constantize if slug.present?
    klass if klass.is_a?(Class) && klass < Operations::Action
  end

  def action
    @action ||= begin
      klass = action_class or raise KeyError, "Unknown operation: #{slug.inspect}"
      klass.new((payload || {}).slice(*klass.attribute_names)).tap { it.operation = self }
    end
  end

  def action=(action)
    action.operation = self
    self.slug = action.slug
    self.payload = action.attributes
    @action = action
  end

  def reload(*)
    @action = nil
    super
  end

  def known_action?
    action_class.present?
  end

  def displayed_payload
    known_action? ? action.displayed_attributes : payload
  end

  def concurrency_key
    "server/#{server_id}/#{action.concurrency_key}"
  end

  def run_now
    RunOperationJob.perform_now(self)
  end

  def run_later(wait: 0.seconds)
    action.class.enqueue(self, wait:)
  end

  def rerunnable?
    (failure? || error?) && known_action? && action.valid?
  end

  def rerun_later!
    unless rerunnable?
      errors.add(:base, "can't be re-run")
      raise ActiveRecord::RecordInvalid.new(self)
    end

    self.class.create!(server:, target:, slug:, payload:, rerun_of: self).tap(&:run_later)
  end

  # One line for a list; failure_message carries the whole report.
  def failure_reason
    return unless failure? || error?

    log&.failure_line || failure_message&.[](/^Message: (.+)$/, 1) || failure_message&.lines&.first&.strip
  end

  # Such as "Update env" for apps.update_env.
  def title
    slug.to_s.split(".").last.to_s.humanize
  end

  def running!(at = Time.current)
    update!(status: :running, running_at: at)
  end

  def finished?
    finished_at.present?
  end

  def duration
    return unless finished?

    finished_at - running_at
  end

  private

  def validate_action
    return unless known_action?

    action.errors.each { |error| errors.add(:payload, error.full_message) } unless action.valid?
  end
end
