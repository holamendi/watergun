# credit: https://gist.github.com/pocha/5114797

module LogsHelper
  ANSI_COLOR_CODE = {
    0 => "var(--color-text-secondary)",
    1 => "var(--color-error)",
    2 => "var(--color-success)",
    3 => "var(--color-warning)",
    4 => "var(--color-accent)",
    5 => "var(--color-accent)",
    6 => "var(--color-accent)",
    7 => "var(--color-text-primary)"
  }

  def ansi_to_html(data)
    html = String.new(ERB::Util.html_escape(data))
    html.gsub!(/\033\[1m/, "<b>")
    html.gsub!(/\033\[0m/, "</b></span>")

    html.gsub!(/\033\[[\d;]{2,}m.*?<\/b><\/span>/) { |data|
      span = "<span style='"
      content = ""
      /\033\[([\d;]{2,})m(.*?)<\/b><\/span>/.match(data) { |m|
        content = m[2]
        m[1].split(";").each do |code|
          if (match = /(\d)(\d)/.match(code))
            case match[1]
            when "3"
              span += "color: #{ANSI_COLOR_CODE[match[2].to_i]}; "
            when "4"
              span += "background-color: #{ANSI_COLOR_CODE[match[2].to_i]}; "
            else
              # do nothing
            end
          else
            span += "font-weight:bold; "
          end
        end
      }
      span += "'>"
      "#{span}#{content}</b></span>"
    }
    html.html_safe
  end
end
