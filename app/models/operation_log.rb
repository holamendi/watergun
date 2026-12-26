class OperationLog < ApplicationRecord
  belongs_to :account, default: -> { operation.account }

  belongs_to :operation

  def text_output
    ssh_commands.map { |command| command_output(command) }.join
  end

  def to_s
    ssh_commands.map { |command| command_log(command) }.join("\n\n")
  end

  # The line that says what went wrong: the last one the failed command printed
  # that mentions an error, or simply the last one.
  def failure_line
    command = ssh_commands.rfind { |each| each["exit_code"].to_i != 0 }
    return unless command

    lines = command_output(command).gsub(/\e\[[\d;]*[A-Za-z]/, "").lines.map(&:strip).compact_blank
    lines.rfind { |line| line.match?(/error|fail|fatal|denied/i) } || lines.last
  end

  private

  def command_output(command)
    Array(command["output"]).map { |log| log["data"] }.join
  end

  def command_log(command)
    lines = ["$ #{command["cmd"]}"]
    output = command_output(command).chomp
    lines << output if output.present?
    lines << "Exit code: #{command["exit_code"]}" if command["exit_code"].present? && command["exit_code"] != 0
    lines.join("\n")
  end
end
