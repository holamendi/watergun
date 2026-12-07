class RunOperationJob < ApplicationJob
  limits_concurrency to: 1, key: ->(operation) { operation.concurrency_key }, duration: 30.minutes

  def perform(operation)
    operation.running!

    # Set up periodic log persistence if configured
    if operation.persist_logs_interval
      operation.create_log!(ssh_commands: [])
      setup_log_persistence(operation)
    end

    session = operation.server.ssh_session do |ssh_session|
      session = @ssh_session = ssh_session
      operation.perform(ssh_session)
    rescue Ssh::CommandExecutionError
      reconcile_failure(operation)
    ensure
      stop_log_persistence
    end

    # Final save of logs
    if operation.log.present?
      operation.log.update!(ssh_commands: session.commands)
      operation.on_logs_persisted(commands: session.commands)
    else
      operation.create_log!(ssh_commands: session.commands)
    end
    operation.status = session.status
  rescue => e
    persist_failure_logs(operation, session)
    reconcile_failure(operation)
    Honeybadger.notify(e, context: {operation_id: operation.id})
    operation.status = :error
    operation.failure_message = <<~ERROR
      Error: #{e.class}
      Message: #{e.message}

      Backtrace:
      #{e.backtrace.first(10).map { |line| "  #{line}" }.join("\n")}
      #{"\n  ... and #{e.backtrace.size - 10} more lines" if e.backtrace.size > 10}
    ERROR
    raise
  else
    operation.failure_message = nil
    operation
  ensure
    stop_log_persistence
    operation.finished_at = Time.current
    operation.save!
  end

  private

  def persist_failure_logs(operation, session)
    return unless session

    if operation.log.present?
      operation.log.update!(ssh_commands: session.commands)
    else
      operation.create_log!(ssh_commands: session.commands)
    end
  rescue => log_error
    Honeybadger.notify(log_error, context: {operation_id: operation.id})
  end

  def reconcile_failure(operation)
    operation.on_failure
  rescue => reconciliation_error
    Honeybadger.notify(reconciliation_error, context: {operation_id: operation.id})
  end

  def setup_log_persistence(operation)
    @persisting_action = operation
    @persist_timer_running = true

    @persist_timer = Thread.new do
      while @persist_timer_running
        sleep operation.persist_logs_interval
        persist_logs if @persist_timer_running
      end
    end
  end

  def stop_log_persistence
    return unless @persist_timer

    @persist_timer_running = false
    @persist_timer.kill
    @persist_timer = nil

    # Final persist
    persist_logs
  end

  def persist_logs
    return unless @persisting_action

    return unless @ssh_session

    # Save current state to DB
    @persisting_action.log&.update!(ssh_commands: @ssh_session.commands)

    # Notify the action
    @persisting_action.on_logs_persisted(commands: @ssh_session.commands)
  rescue => e
    Rails.logger.error("Failed to persist logs: #{e.message}")
  end
end
