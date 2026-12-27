# Controls and shells. Icons live in IconHelper, states in StatusHelper,
# meters and lines in MetricsHelper, and the app frame in NavigationHelper.
module UiHelper
  UI_BUTTON_VARIANTS = {
    primary: "btn-primary",
    secondary: "btn-secondary",
    ghost: "btn-ghost",
    danger: "btn-danger",
    destructive: "btn-danger"
  }.freeze

  UI_BUTTON_SIZES = {
    sm: "btn-sm",
    md: nil,
    default: nil
  }.freeze

  UI_BADGE_COLORS = {
    neutral: "badge-neutral",
    blue: "badge-info",
    green: "badge-success",
    yellow: "badge-warning",
    red: "badge-error"
  }.freeze

  def button(text = nil, href: nil, variant: :primary, size: :md, icon: nil, type: :button,
    class: nil, data: {}, method: nil, disabled: false, turbo_submits_with: nil,
    **options, &block)
    css_class = binding.local_variable_get(:class)
    content = block_given? ? capture(&block) : text
    content = safe_join([self.icon(icon), content]) if icon
    classes = class_names("btn", button_size_class(size), button_variant_class(variant), css_class)

    if href.present?
      link_data = normalize_ui_data(data, component: "button")
      link_data[:turbo_method] = method if method.present?

      link_to(content, href, **options, class: classes, data: link_data)
    else
      button_data = normalize_ui_data(data, component: "button")
      button_data[:turbo_submits_with] = turbo_submits_with if turbo_submits_with.present?

      button_tag content, type: type, class: classes, data: button_data, disabled: disabled, **options
    end
  end

  def submit_button(text, variant: :primary, size: :md, **options)
    turbo_submits_with = options.delete(:turbo_submits_with) || safe_join([spinner(size: 14), text])

    button(text, variant: variant, size: size, type: :submit, turbo_submits_with: turbo_submits_with, **options)
  end

  # icon: takes a name from IconHelper::ICON_PATHS, or ready-made markup.
  def icon_button(label:, icon: nil, variant: :ghost, class: nil, data: {}, aria: {}, **options, &block)
    css_class = binding.local_variable_get(:class)
    glyph = block_given? ? capture(&block) : icon
    glyph = self.icon(glyph) if glyph.is_a?(Symbol)

    button(glyph, variant: variant, class: class_names("btn-icon", css_class),
      data: normalize_ui_data(data, component: "icon-button"),
      aria: {label: label, **aria}, **options)
  end

  def back_link(text, path, class: nil, data: {}, **options)
    css_class = binding.local_variable_get(:class)

    link_to safe_join([icon(:back, size: 14), text]), path, **options,
      class: class_names("back-link", css_class), data: normalize_ui_data(data, component: "back-link")
  end

  # The top of every page: one h1, a line about it, and the actions for it.
  # breadcrumbs: takes [[text, path]] for what the page belongs to.
  def page_header(title:, subtitle: nil, breadcrumbs: nil, leading: nil, actions: nil, &block)
    actions = capture(&block) if block_given?

    render "shared/ui/page_header", title: title, subtitle: subtitle, crumbs: breadcrumbs, leading: leading, actions: actions.presence
  end

  # The heading over a list or a form inside a page. The level is h2 because the page header owns the h1.
  def section_header(title, count: nil, subtitle: nil, ruled: false, &block)
    render "shared/ui/section_header", title: title, count: count, subtitle: subtitle, ruled: ruled,
      actions: (capture(&block).presence if block_given?)
  end

  # Something needs attention. actions: goes in the block.
  def notice(title:, status: :failed, meta: nil, body: nil, &block)
    render "shared/ui/notice", title: title, status: status, meta: meta, body: body,
      actions: (capture(&block).presence if block_given?)
  end

  def empty_state(title:, body: nil, icon: nil, actions: nil, &block)
    actions = capture(&block) if block_given?

    render "shared/ui/empty_state", title: title, body: body, icon: icon, actions: actions.presence
  end

  def danger_zone(title:, description:, actions: nil, &block)
    actions = capture(&block) if block_given?

    render "shared/ui/danger_zone", title: title, description: description, actions: actions.presence
  end

  # Label and value pairs. Pairs without a value are left out.
  def fact_list(facts)
    render "shared/ui/fact_list", facts: facts.compact_blank
  end

  def copy_field(label:, value:)
    render "shared/ui/copy_field", label: label, value: value
  end

  # A labelled control with its hint and errors. The block receives the attributes
  # that tie them together, to pass on to the control:
  #
  #   form_field(form, :name, label: "App name") { |field| form.text_field :name, class: "input", **field }
  def form_field(form, attribute, label:, hint: nil, &block)
    errors = form.object ? form.object.errors.messages_for(attribute) : []
    id = form.field_id(attribute)
    describedby = [("#{id}_hint" if hint), ("#{id}_error" if errors.any?)].compact.join(" ").presence
    field = {id: id, aria: {describedby: describedby, invalid: errors.any? || nil}.compact}

    render "shared/ui/form_field", id: id, label: label, hint: hint, errors: errors.map { "#{label} #{it}" }, control: capture(field, &block)
  end

  # A checkbox with its label and hint beside it, all one target.
  def check_field(form, attribute, label:, hint: nil)
    id = form.field_id(attribute)

    tag.label(class: "check-field", for: id) do
      concat form.check_box(attribute, id: id, class: "checkbox")
      concat tag.span(safe_join([tag.span(label, class: "check-field-label"), (tag.span(hint, class: "field-hint") if hint)].compact))
    end
  end

  def badge(text, color: :neutral)
    tag.span(text, class: class_names("badge", UI_BADGE_COLORS.fetch(color)))
  end

  def modal(id:, title:, frame: nil, &block)
    render "shared/modal", id: id, title: title, frame: frame, &block
  end

  def modal_frame(frame_id, title:, &block)
    render "shared/modal_frame", frame_id: frame_id, title: title, &block
  end

  def modal_trigger(text = nil, modal_id:, data: {}, **options, &block)
    trigger_data = normalize_ui_data(data, component: "modal-trigger")
    trigger_data[:controller] = merge_data_tokens(trigger_data[:controller], "dialog-trigger")
    trigger_data[:action] = merge_data_tokens(trigger_data[:action], "click->dialog-trigger#open")
    trigger_data[:dialog_trigger_target_value] = modal_id

    button(text, type: :button, data: trigger_data, **options, &block)
  end

  def modal_footer(submit:, variant: :primary)
    render "shared/ui/modal_footer", submit: submit, variant: variant
  end

  # A menu behind a "more" button, or behind trigger: when the row needs another opener.
  def row_actions(id:, label:, trigger: nil, &block)
    render "shared/ui/row_actions", id: id, label: label, trigger: trigger, &block
  end

  def menu_item(text, href: nil, danger: false, **options)
    button(text, href: href, variant: :ghost, class: class_names("menu-item", "text-error": danger),
      role: "menuitem", tabindex: -1, **options)
  end

  private

  def normalize_ui_data(data, component:)
    normalized = (data || {}).dup
    normalized[:ui_component] ||= component
    normalized
  end

  def merge_data_tokens(existing, value)
    [existing, value].compact.flat_map { |entry| entry.to_s.split(/\s+/) }.reject(&:blank?).uniq.join(" ")
  end

  def button_variant_class(variant)
    UI_BUTTON_VARIANTS.fetch(variant.to_sym, UI_BUTTON_VARIANTS[:secondary])
  end

  def button_size_class(size)
    UI_BUTTON_SIZES.fetch(size.to_sym, UI_BUTTON_SIZES[:md])
  end
end
