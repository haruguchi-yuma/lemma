require 'commonmarker'

class Markdown
  OPTIONS = {
    extension: {
      table: true, strikethrough: true, autolink: true, footnotes: true,
      math_dollars: true, cjk_friendly_emphasis: true, header_ids: ""
    }
  }.freeze

  def render(text)
    Commonmarker.to_html(text, options: OPTIONS)
  end
end
