# One vocabulary for the state of apps, services, deployments, operations and
# settings. Every status in the app maps to one of four kinds, and each kind has
# its own shape as well as its own colour.
module StatusHelper
  STATUS_KINDS = {
    ok: %w[running active success completed synced],
    busy: %w[deploying pending queued restarting scaling stopping syncing enabling_ssl deleting in_progress warning],
    failed: %w[failed failure error]
  }.freeze

  STATUS_BADGE_CLASSES = {
    ok: "bg-success-soft text-success",
    busy: "bg-warning-soft text-warning",
    failed: "bg-error-soft text-error",
    idle: "bg-elevated text-text-muted"
  }.freeze

  def status_kind(status)
    STATUS_KINDS.find { |_, statuses| statuses.include?(status.to_s) }&.first || :idle
  end

  # label: nil hides the mark from assistive tech, for when text beside it says the same.
  def status_icon(status, size: 18, label: status.to_s.humanize)
    kind = status_kind(status)
    accessibility = label ? {role: "img", "aria-label": label} : {"aria-hidden": true}

    tag.svg(status_mark(kind), width: size, height: size, viewBox: "0 0 16 16",
      class: "status-icon status-icon-#{kind}", **accessibility)
  end

  def status_badge(status, label: status.to_s.titleize)
    tag.span(label, class: class_names("badge", STATUS_BADGE_CLASSES.fetch(status_kind(status))))
  end

  def spinner(size: 16)
    tag.svg(class: "spinner", width: size, height: size, viewBox: "0 0 16 16", "aria-hidden": true) do
      concat tag.circle(cx: 8, cy: 8, r: 6)
      concat tag.path(d: "M8 2a6 6 0 0 1 6 6")
    end
  end

  private

  def status_mark(kind)
    case kind
    when :ok
      safe_join([tag.circle(cx: 8, cy: 8, r: 6), tag.path(d: "M5.4 8.2l1.8 1.8 3.4-3.8")])
    when :busy
      safe_join([tag.circle(cx: 8, cy: 8, r: 6), tag.path(d: "M8 4.5A3.5 3.5 0 1 1 4.5 8H8z", class: "status-icon-fill")])
    when :failed
      safe_join([tag.circle(cx: 8, cy: 8, r: 6.5, class: "status-icon-fill"), tag.path(d: "M5.8 5.8l4.4 4.4M10.2 5.8l-4.4 4.4", class: "status-icon-cut")])
    else
      tag.circle(cx: 8, cy: 8, r: 6)
    end
  end
end
