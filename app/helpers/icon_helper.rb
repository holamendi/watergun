module IconHelper
  # 16-unit grid, 1.4 stroke. Status marks are drawn by StatusHelper.
  ICON_PATHS = {
    activity: "M1.5 8h3l2-5 3 10 2-5h3",
    app: "M8 1.8 13.5 5v6L8 14.2 2.5 11V5zM2.5 5 8 8.2 13.5 5M8 8.2v6",
    back: "M10 4 6 8l4 4",
    chevron_down: "M4 6l4 4 4-4",
    chevron_right: "M6 4l4 4-4 4",
    close: "M4 4l8 8M12 4l-8 8",
    copy: "M5.5 5.5h7v8h-7zM3.5 10.5v-8h7",
    database: "M3 4c0-1.2 2.2-2 5-2s5 .8 5 2-2.2 2-5 2-5-.8-5-2v8c0 1.2 2.2 2 5 2s5-.8 5-2V4M3 8c0 1.2 2.2 2 5 2s5-.8 5-2",
    git: "M5 2.5v8M5 10.5a1.6 1.6 0 1 0 0 3.2 1.6 1.6 0 0 0 0-3.2M11 3a1.6 1.6 0 1 0 0 3.2A1.6 1.6 0 0 0 11 3M11 6.2c0 2.8-6 1.8-6 4.3",
    globe: "M8 2a6 6 0 1 0 0 12A6 6 0 0 0 8 2M2 8h12M8 2c2 2 2.5 4 2.5 6S10 12 8 14M8 2C6 4 5.5 6 5.5 8S6 12 8 14",
    home: "M2.5 7 8 2.5 13.5 7v6.5h-4V9.5h-3v4h-4z",
    plus: "M8 3v10M3 8h10",
    search: "M7 2.5a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9M10.3 10.3 14 14",
    server: "M2.5 3h11v4h-11zM2.5 9h11v4h-11zM5 5h.01M5 11h.01",
    settings: "M2 4.5h7M12.5 4.5H14M2 11.5h1.5M7 11.5h7M9 4.5a1.7 1.7 0 1 0 3.4 0 1.7 1.7 0 0 0-3.4 0M3.6 11.5a1.7 1.7 0 1 0 3.4 0 1.7 1.7 0 0 0-3.4 0"
  }.freeze

  LOGO_PATH = "M635.86,564.14c-53.14,0-96.37-43.23-96.37-96.37v-135.55c0-21.61-17.58-39.18-39.18-39.18s-39.18,17.58-39.18,39.18v135.55c0,53.13-43.23,96.37-96.37,96.37s-96.37-43.23-96.37-96.37v-135.55c0-21.61-17.57-39.18-39.18-39.18s-39.18,17.58-39.18,39.18v28.59h-57.19v-28.59c0-53.14,43.23-96.37,96.37-96.37s96.37,43.23,96.37,96.37v135.55c0,21.6,17.58,39.18,39.19,39.18s39.18-17.58,39.18-39.18v-135.55c0-53.14,43.23-96.37,96.37-96.37s96.37,43.23,96.37,96.37v135.55c0,21.6,17.57,39.18,39.18,39.18s39.18-17.58,39.18-39.18v-135.55c0-53.14,43.23-96.37,96.36-96.37h28.59v57.19h-28.59c-21.6,0-39.18,17.58-39.18,39.18v135.55c0,53.13-43.23,96.37-96.37,96.37Z"

  # Decorative by default. Pass label: when the icon is the only thing that says it.
  def icon(name, size: 16, label: nil, class: nil)
    return more_icon(size) if name.to_sym == :more

    tag.svg(tag.path(d: ICON_PATHS.fetch(name.to_sym)), width: size, height: size, viewBox: "0 0 16 16",
      class: class_names("icon", binding.local_variable_get(:class)), **icon_label(label))
  end

  def logo(size: 30)
    tag.svg(tag.path(d: LOGO_PATH), width: size, height: size, viewBox: "132.84 235.85 667.16 328.29", class: "logo", "aria-hidden": true)
  end

  private

  def more_icon(size)
    dots = [3.5, 8, 12.5].map { |x| tag.circle(cx: x, cy: 8, r: 1.2) }
    tag.svg(safe_join(dots), width: size, height: size, viewBox: "0 0 16 16", fill: "currentColor", class: "shrink-0", "aria-hidden": true)
  end

  def icon_label(label)
    label ? {role: "img", "aria-label": label} : {"aria-hidden": true}
  end
end
