module MetricsHelper
  SPARKLINE_WIDTH = 90
  SPARKLINE_HEIGHT = 22

  def meter(label:, percent:, detail: nil)
    render "shared/ui/meter", label: label, percent: percent, detail: detail
  end

  def sparkline(values, label:, max: 100, wide: false)
    values = values.map(&:to_f)
    css_class = class_names("sparkline", "sparkline-wide": wide)
    return tag.span(class: css_class) if values.size < 2 || !max.to_f.positive?

    step = SPARKLINE_WIDTH.fdiv(values.size - 1)
    points = values.each_with_index.map do |value, index|
      level = Math.sqrt(value.clamp(0, max) / max)
      "#{(index * step).round(1)},#{(SPARKLINE_HEIGHT - 1 - level * (SPARKLINE_HEIGHT - 2)).round(1)}"
    end

    tag.svg(tag.polyline(points: points.join(" ")), viewBox: "0 0 #{SPARKLINE_WIDTH} #{SPARKLINE_HEIGHT}",
      class: css_class, role: "img", "aria-label": label, preserveAspectRatio: ("none" if wide))
  end

  def bytes_of(used, total)
    return unless used && total

    used, total = [used, total].map { number_to_human_size(it, precision: 3) }
    used = used.split.first if used.split.last == total.split.last
    "#{used} of #{total}"
  end

  def short_time_ago(time)
    seconds = Time.current - time
    text = case seconds
    when ...60 then "just now"
    when ...1.hour then "#{(seconds / 60).floor} min ago"
    when ...1.day then "#{(seconds / 1.hour).floor} h ago"
    when ...30.days then "#{pluralize((seconds / 1.day).floor, "day")} ago"
    else time.to_date.to_fs(:long)
    end

    tag.time(text, datetime: time.iso8601, title: time.to_fs(:long))
  end

  def short_duration(seconds)
    return "#{seconds.round} s" if seconds < 60

    minutes, seconds = seconds.round.divmod(60)
    seconds.zero? ? "#{minutes} min" : "#{minutes} min #{seconds} s"
  end
end
