require "test_helper"

class Deployment::LogTest < ActiveSupport::TestCase
  START = Time.zone.local(2026, 12, 27, 9)

  test "names the steps of a build with their times" do
    log = build_log(<<~OUTPUT)
      0 -----> Building shop from Dockerfile
      1 #1 [internal] load build definition from Dockerfile
      1 #2 [internal] load metadata for docker.io/library/ruby:4.0.7
      2 #5 [1/3] FROM docker.io/library/ruby:4.0.7
      2 #5 CACHED
      3 #6 [2/3] RUN bundle install
      9 #6 DONE 5.8s
      9 #7 exporting to image
      12 =====> Application deployed:
    OUTPUT

    assert_equal ["Building shop from Dockerfile", "Prepare the build", "FROM docker.io/library/ruby:4.0.7", "bundle install",
      "Save the image", "Application deployed"], log.steps.map(&:name)
    assert_equal [0, 1, 2, 3, 4, 5], log.steps.map(&:index)
    assert_equal 5.8, log.steps[3].duration
    assert_equal 3, log.steps[4].duration
    assert_equal [:success], log.steps.map(&:status).uniq
    assert_nil log.cause
  end

  test "keeps the lines of steps that run at the same time apart" do
    log = build_log(<<~OUTPUT)
      0 #5 [2/3] RUN bundle install
      0 #6 [assets 1/1] RUN npm install
      1 #5 1.0 Fetching gems
      2 #6 2.0 added 12 packages
    OUTPUT

    assert_equal [["#5 [2/3] RUN bundle install", "#5 1.0 Fetching gems"], ["#6 [assets 1/1] RUN npm install", "#6 2.0 added 12 packages"]],
      log.steps.map { |step| step.lines.map(&:text) }
  end

  test "finds the step and the line that explain a failure" do
    log = build_log(<<~OUTPUT, exit_code: 1)
      0 #5 [1/6] FROM docker.io/library/ruby:3.4.8
      1 #8 [4/6] RUN bundle install
      2 #8 2.114 Fetching gem metadata from https://rubygems.org/
      4 #8 4.902 \e[31mYour Ruby version is 3.4.8, but your Gemfile specified 4.0.7\e[0m
      5 #8 ERROR: process "/bin/sh -c bundle install" did not complete successfully: exit code: 18
      5 ERROR: failed to solve
    OUTPUT

    assert_equal "bundle install", log.failed_step.name
    assert_equal "Your Ruby version is 3.4.8, but your Gemfile specified 4.0.7", log.cause
    assert_equal 2, log.steps_not_reached
    assert_equal %i[success error], log.steps.map(&:status)
  end

  test "prefers a line that mentions an error" do
    log = build_log(<<~OUTPUT, exit_code: 1)
      0 -----> Checking the app
      1 Error: cannot reach the database
      2 Cleaning up
    OUTPUT

    assert_equal "Error: cannot reach the database", log.cause
  end

  test "fetching the code is one step, whatever Dokku calls its parts" do
    log = Deployment::Log.new([command("dokku git:sync shop main", "0 -----> Cloning shop\n1 -----> Fetching remote code\n")])

    assert_equal ["Fetch the code"], log.steps.map(&:name)
    assert_equal 2, log.steps.first.lines.size
  end

  test "a command without output keeps its step" do
    assert_equal ["Sign in to GitHub"], Deployment::Log.new([command("dokku git:auth github.com [FILTERED]", "")]).steps.map(&:name)
    assert_empty Deployment::Log.new(nil).steps
  end

  test "joins lines that arrived in pieces and leaves out the one still being written" do
    chunks = [["2026-12-27T09:00:00Z", "Installing no"], ["2026-12-27T09:00:01Z", "kogiri\n10%\r90%\r100%\nHalf a l"]]
      .map { |timestamp, data| {"timestamp" => timestamp, "data" => data} }
    running = {"cmd" => "dokku ps:rebuild shop", "exit_code" => nil, "started_at" => START, "output" => chunks}

    steps = Deployment::Log.new([running], complete: false).steps
    assert_equal ["Installing nokogiri", "100%"], steps.first.lines.map(&:text)
    assert_equal Time.utc(2026, 12, 27, 9), steps.first.lines.first.time
    assert_equal :in_progress, steps.first.status

    assert_equal "Half a l", Deployment::Log.new([running]).steps.first.lines.last.text
  end

  test "works with the logs of older deploys, which may lack times" do
    log = Deployment::Log.new([{"cmd" => "dokku ps:rebuild shop", "exit_code" => 1, "output" => [{"data" => "failed\n"}]}])

    assert_equal "failed", log.cause
    assert_nil log.steps.first.duration
  end

  private

  # Each line starts with the second it was written at.
  def build_log(output, exit_code: 0)
    Deployment::Log.new([command("dokku ps:rebuild shop", output, exit_code:)])
  end

  def command(cmd, output, exit_code: 0)
    logs = output.lines.map do |line|
      seconds, data = line.split(" ", 2)
      {"timestamp" => (START + seconds.to_i).iso8601, "stream" => "stdout", "data" => data}
    end
    {"cmd" => cmd, "exit_code" => exit_code, "started_at" => START.iso8601, "finished_at" => (START + 12).iso8601, "output" => logs}
  end
end
