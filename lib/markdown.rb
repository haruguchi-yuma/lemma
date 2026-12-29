require 'commonmarker'
require_relative './highlighter'

class Markdown
  OPTIONS = {
    extension: {
      table: true, strikethrough: true, autolink: true, footnotes: true,
      math_dollars: true, cjk_friendly_emphasis: true, header_ids: ""
    },
    render: { hardbreaks: true }
  }.freeze

  def render(text)
    doc = Commonmarker.parse(text, options: OPTIONS)

    code_blocks = doc.walk.select { |node| node.type == :code_block }
    code_blocks.each do |node|
      code = Highlighter.new.call(node.string_content, node.fence_info)
      html = %(<pre class="highlight"><code>#{code}</code></pre>)
      new_node = Commonmarker::Node.new(:raw, content: html)
      node.replace(new_node)
    end

    doc.to_html(options: OPTIONS)
  end
end
