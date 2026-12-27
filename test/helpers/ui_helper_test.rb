require "test_helper"

class UiHelperTest < ActionView::TestCase
  helper StatusHelper, IconHelper
  include IconHelper
  include StatusHelper

  test "the component reference covers every public helper" do
    doc = Rails.root.join("docs/design-system/components.md").read

    [UiHelper, StatusHelper, IconHelper, MetricsHelper, NavigationHelper, ProjectsHelper, DeploymentsHelper, OperationsHelper].each do |helper|
      helper.public_instance_methods(false).each do |name|
        assert_includes doc, "`#{name}", "#{helper}##{name} is missing from components.md"
      end
    end
  end

  test "page_header renders title and actions" do
    result = page_header(title: "My Title", actions: "Some Actions")

    assert_match(/My Title/, result)
    assert_match(/Some Actions/, result)
    assert_match(/data-ui-component="page-header"/, result)
  end

  test "button renders a button by default" do
    button = button("Save")

    assert_match(/<button/, button)
    assert_match(/type="button"/, button)
    assert_match(/btn/, button)
    assert_match(/btn-primary/, button)
    assert_match(/data-ui-component="button"/, button)
  end

  test "button renders link when href is provided" do
    button = button("Delete", href: "/projects/1", method: :delete, variant: :danger)

    assert_match(/<a/, button)
    assert_match(/href="\/projects\/1"/, button)
    assert_match(/btn-danger/, button)
    assert_match(/data-turbo-method="delete"/, button)
  end

  test "button supports size variants" do
    assert_match(/btn-sm/, button("SM", size: :sm))

    md = button("MD", size: :md)
    refute_match(/btn-sm/, md)
  end

  test "submit_button delegates to button with submit type and loading content" do
    button = submit_button("Save")

    assert_match(/<button/, button)
    assert_match(/type="submit"/, button)
    assert_match(/btn-primary/, button)
    assert_match(/data-turbo-submits-with=/, button)
    assert_match(/spinner/, button)
  end

  test "submit_button supports destructive alias" do
    button = submit_button("Delete", variant: :destructive)

    assert_match(/btn-danger/, button)
  end

  test "icon_button renders aria label and square sizing" do
    button = icon_button(label: "Edit", icon: "\u270e")

    assert_match(/aria-label="Edit"/, button)
    assert_match(/btn-icon/, button)
    assert_match(/data-ui-component="icon-button"/, button)
  end

  test "page_header renders subtitle and actions" do
    result = page_header(title: "Domains", subtitle: "2 configured", actions: "Action")

    assert_match(/Domains/, result)
    assert_match(/2 configured/, result)
    assert_match(/Action/, result)
    assert_match(/data-ui-component="page-header"/, result)
  end

  test "empty_state renders content and actions" do
    result = empty_state(title: "No domains", body: "Add one", actions: "Create")

    assert_match(/No domains/, result)
    assert_match(/Add one/, result)
    assert_match(/Create/, result)
    assert_match(/data-ui-component="empty-state"/, result)
  end

  test "danger_zone renders standard shell" do
    result = danger_zone(title: "Danger", description: "This cannot be undone", actions: "Delete")

    assert_match(/Danger/, result)
    assert_match(/cannot be undone/, result)
    assert_match(/Delete/, result)
    assert_match(/data-ui-component="danger-zone"/, result)
  end

  test "back_link renders canonical back link" do
    result = back_link("All Deployments", "/deployments")

    assert_match(/href="\/deployments"/, result)
    assert_match(/All Deployments/, result)
    assert_match(/data-ui-component="back-link"/, result)
  end

  test "modal renders inline dialog with title and content" do
    result = modal(id: "test_modal", title: "Test Title") { "modal content" }

    assert_match(/<dialog/, result)
    assert_match(/id="test_modal"/, result)
    assert_match(/Test Title/, result)
    assert_match(/modal content/, result)
    assert_match(/data-controller="dialog"/, result)
    assert_no_match(/<turbo-frame/, result)
  end

  test "modal with frame renders turbo-frame inside dialog" do
    result = modal(id: "test_modal", title: "Test Title", frame: "my_frame") { "frame content" }

    assert_match(/<dialog/, result)
    assert_match(/<turbo-frame id="my_frame"/, result)
    assert_match(/turbo:frame-load->dialog#open/, result)
    assert_match(/frame content/, result)
  end

  test "modal_frame renders turbo-frame with header and close button" do
    result = modal_frame("my_frame", title: "Frame Title") { "form content" }

    assert_match(/<turbo-frame id="my_frame"/, result)
    assert_match(/Frame Title/, result)
    assert_match(/form content/, result)
    assert_match(/method="dialog"/, result)
  end

  test "modal_trigger renders standardized trigger contract" do
    result = modal_trigger("+ Add Domain", modal_id: "domain_modal")

    assert_match(/<button/, result)
    assert_match(/data-ui-component="modal-trigger"/, result)
    assert_match(/data-dialog-trigger-target-value="domain_modal"/, result)
    assert_match(/click-&gt;dialog-trigger#open|click->dialog-trigger#open/, result)
  end

  test "badge generates span with correct classes and colors" do
    result = badge("Test Badge", color: :blue)

    assert_match(/span/, result)
    assert_match(/Test Badge/, result)
    assert_match(/badge/, result)
    assert_match(/badge-info/, result)
  end

  test "badge uses neutral as default color" do
    result = badge("Test Badge")

    assert_match(/badge/, result)
    assert_match(/badge-neutral/, result)
  end

  test "status_badge maps status to correct color" do
    {
      "running" => "bg-success-soft text-success",
      "active" => "bg-success-soft text-success",
      "success" => "bg-success-soft text-success",
      "completed" => "bg-success-soft text-success",
      "deploying" => "bg-warning-soft text-warning",
      "pending" => "bg-warning-soft text-warning",
      "warning" => "bg-warning-soft text-warning",
      "failed" => "bg-error-soft text-error",
      "error" => "bg-error-soft text-error",
      "unknown" => "bg-elevated text-text-muted"
    }.each do |status, expected_classes|
      result = status_badge(status)
      assert_match(/#{status.titleize}/, result)
      expected_classes.split.each do |klass|
        assert_match(/#{Regexp.escape(klass)}/, result, "Expected #{klass} in status_badge(#{status})")
      end
    end
  end

  test "status_icon gives each kind its own shape and names the status" do
    marks = %w[running deploying failed pending unknown].index_with { status_icon(it) }

    assert_match(/status-icon-ok.*aria-label="Running"/, marks["running"])
    assert_match(/status-icon-busy.*aria-label="Deploying"/, marks["deploying"])
    assert_match(/status-icon-failed.*aria-label="Failed"/, marks["failed"])
    assert_match(/status-icon-idle/, marks["unknown"])

    shapes = marks.values_at("running", "deploying", "failed", "unknown").map { it[/<(?:circle|path).*/m] }
    assert_equal shapes, shapes.uniq
  end

  test "status_icon is hidden from assistive tech when text beside it says the same" do
    result = status_icon("running", label: nil)

    assert_match(/aria-hidden="true"/, result)
    refute_match(/aria-label/, result)
  end

  test "icon raises for a name that does not exist" do
    assert_raises(KeyError) { icon(:nope) }
  end

  test "button puts its icon before the text" do
    assert_match(/<svg.*<\/svg>Add/, button("Add", icon: :plus))
  end

  test "form_field ties hint and error to the control" do
    create_app = App::CreateApp.new
    create_app.errors.add(:repo, "does not exist")

    html = form_with(model: create_app, scope: :create_app, url: "/") do |form|
      form_field(form, :repo, label: "Repository", hint: "As owner/repo") { |field| form.text_field :repo, **field }
    end

    assert_dom_equal <<~HTML.squish, Nokogiri::HTML.fragment(html).at_css("input[type=text]").to_html
      <input id="create_app_repo" aria-describedby="create_app_repo_hint create_app_repo_error" aria-invalid="true" type="text" name="create_app[repo]">
    HTML
    assert_includes html, "Repository does not exist"
    assert_match(/<label[^>]*for="create_app_repo"/, html)
  end

  test "fact_list leaves out pairs without a value" do
    result = fact_list("Commit" => "9a38b74", "Author" => nil)

    assert_includes result, "9a38b74"
    refute_includes result, "Author"
  end

  test "copy_field offers the value and announces the result" do
    result = copy_field(label: "connection string", value: "redis://cache")

    assert_match(/data-clipboard-text-value="redis:\/\/cache"/, result)
    assert_match(/aria-label="Copy connection string"/, result)
    assert_match(/role="status"/, result)
  end
end
