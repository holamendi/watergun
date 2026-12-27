# The output of a deploy as the steps a person would name, instead of one long text.
#
# Docker numbers its steps ("#8 [4/6] RUN bundle install") and may mix the output of
# several; Dokku announces its own with an arrow ("-----> Checking the app").
class Deployment::Log
  DOCKER_LINE = /\A#(?<number>\d+) (?<text>.*)/
  DOCKER_STEP = /\A\[(?:(?<stage>[\w.-]+) )?(?<position>\d+)\/(?<total>\d+)\] (?<instruction>.+)/
  DOCKER_INTERNAL = /\A\[(?:internal|auth)\b/
  DOCKER_DONE = /\ADONE (?<seconds>[\d.]+)s/
  DOKKU_STEP = /\A(?:-{3,}>|={3,}>) +(?<name>\S.*)/
  ANSI = /\e\[[\d;]*[A-Za-z]/
  FAILURE = /error|fail|fatal|denied|cannot|can't|not found/i

  Line = Data.define(:time, :text, :cause)

  class Step
    attr_reader :name, :lines
    attr_accessor :index, :status, :started_at, :finished_at, :seconds

    def initialize(name:, started_at:)
      @name = name
      @started_at = started_at
      @lines = []
      @status = :success
    end

    def duration
      seconds || (finished_at - started_at if started_at && finished_at)
    end

    def failed? = status == :error

    def cause = lines.find(&:cause)
  end

  # complete: false leaves out a last line that is still being written.
  def initialize(ssh_commands, complete: true)
    @ssh_commands = Array(ssh_commands)
    @complete = complete
  end

  def steps
    @steps ||= parse.each_with_index { |step, index| step.index = index }
  end

  def failed_step
    steps.find(&:failed?)
  end

  # The line that says why it stopped.
  def cause
    failed_step&.cause&.text&.gsub(ANSI, "")&.sub(/\A#\d+ (?:[\d.]+ )?/, "")
  end

  def started_at
    steps.first&.started_at
  end

  # How many steps of the image were never reached, if it said how many there are.
  def steps_not_reached
    return 0 unless @docker_position && failed_step

    @docker_total - @docker_position
  end

  private

  def parse
    @ssh_commands.each_with_index.flat_map { |command, index| parse_command(command, last: index == @ssh_commands.size - 1) }
  end

  def parse_command(command, last:)
    @docker_steps = {}
    # Dokku announces every move of a fetch. To a person that is one step.
    @single_step = command["cmd"].to_s.include?("git:sync")
    steps = [Step.new(name: command_name(command["cmd"]), started_at: time(command["started_at"]))]

    lines_of(command, last:).each { |at, text| add_line(steps, at, text) }

    steps.shift if steps.many? && steps.first.lines.empty?
    finish(steps, command)
    steps
  end

  def add_line(steps, at, text)
    plain = text.gsub(ANSI, "")

    step = if (docker = plain.match(DOCKER_LINE))
      docker_step(steps, docker, at)
    elsif !@single_step && (name = plain[DOKKU_STEP, :name])
      start(steps, name.delete_suffix(":"), at)
    else
      steps.last
    end

    step.lines << Line.new(time: at, text:, cause: false)
  end

  def docker_step(steps, docker, at)
    step = @docker_steps[docker[:number]] ||= begin
      name = docker_name(docker[:text])
      # Loading the Dockerfile, its context and its credentials are one step to a person.
      (steps.last.name == name) ? steps.last : start(steps, name, at)
    end

    step.seconds = docker[:text][DOCKER_DONE, :seconds].to_f if docker[:text].match?(DOCKER_DONE)
    step.status = :error if docker[:text].start_with?("ERROR")
    step
  end

  def docker_name(text)
    if (step = text.match(DOCKER_STEP))
      @docker_position, @docker_total = step[:position].to_i, step[:total].to_i
      step[:instruction].delete_prefix("RUN ")
    elsif text.match?(DOCKER_INTERNAL)
      "Prepare the build"
    elsif text.start_with?("exporting")
      "Save the image"
    else
      text
    end
  end

  def start(steps, name, at)
    Step.new(name: name.truncate(120), started_at: at).tap { steps << it }
  end

  def finish(steps, command)
    finished_at = time(command["finished_at"])
    steps.each_cons(2) { |step, following| step.finished_at = following.started_at }
    steps.last.finished_at = finished_at

    if command["exit_code"].nil?
      steps.last.status = :in_progress unless @complete
    elsif command["exit_code"] != 0
      mark_failure(steps)
    end
  end

  def mark_failure(steps)
    step = steps.find(&:failed?) || steps.last
    step.status = :error
    return if step.lines.empty?

    # Docker sums the failure up in its own words, so look at what the app said before that.
    said = step.lines.take_while { |line| !line.text.match?(/\A#\d+ ERROR/) }.presence || step.lines
    index = said.rindex { |line| line.text.match?(FAILURE) } || said.size - 1
    step.lines[index] = step.lines[index].with(cause: true)
  end

  def command_name(cmd)
    case cmd.to_s
    when /git:auth/ then "Sign in to GitHub"
    when /git:sync/ then "Fetch the code"
    when /ps:rebuild/ then "Build and release"
    else cmd.to_s
    end
  end

  # Output arrives in chunks that end anywhere. A line belongs to the chunk it starts in.
  def lines_of(command, last:)
    lines = []
    open = false

    Array(command["output"]).each do |chunk|
      at = time(chunk["timestamp"])
      chunk["data"].to_s.each_line do |text|
        open ? lines.last[1] << text : lines << [at, +text]
        open = !text.end_with?("\n")
      end
    end

    lines.pop if open && last && !@complete
    # A carriage return redraws the line, as progress bars do. Keep what was left standing.
    lines.map { |at, text| [at, text.chomp.split("\r").last.to_s] }.reject { |_, text| text.gsub(ANSI, "").blank? }
  end

  def time(value)
    value.is_a?(String) ? Time.zone.parse(value) : value
  end
end
