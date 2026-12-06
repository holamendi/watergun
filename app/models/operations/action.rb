class Operations::Action
  include ActiveModel::Model
  include ActiveModel::Attributes

  class_attribute :persist_logs_interval, default: nil
  class_attribute :job_class, default: RunOperationJob

  attr_accessor :operation
  attr_reader :ssh

  delegate :server, :user, to: :operation, allow_nil: true
  delegate :execute, :execute!, to: :ssh

  class << self
    def slug
      name.delete_prefix("Operations::").underscore.tr("/", ".")
    end

    def runs
      Operation.where(slug:)
    end

    def from(record, **attributes)
      raise NotImplementedError, "#{name} must build itself from #{record.class.name}"
    end

    def build(server:, target:, **attributes)
      Operation.new(server:, target:, action: from(target, **attributes))
    end

    def create!(**)
      build(**).tap(&:save!)
    end

    def run_now!(server, target, **)
      create!(server:, target:, **).tap(&:run_now)
    end

    def run_later!(server, target, **)
      create!(server:, target:, **).tap(&:run_later)
    end

    def enqueue(operation, wait:)
      job_class.set(wait:).perform_later(operation)
    end
  end

  def slug
    self.class.slug
  end

  def perform(ssh)
    @ssh = ssh
    run
  end

  def concurrency_key
    raise NotImplementedError, "#{self.class.name} must define a concurrency key"
  end

  # Called when the run fails before or outside `run`, e.g. the SSH connection can't be opened.
  def on_failure
  end

  # Called each time the job persists SSH logs, when persist_logs_interval is set.
  def on_logs_persisted(commands:)
  end

  def displayed_attributes
    attributes
  end

  private

  def run
    raise NotImplementedError
  end
end
