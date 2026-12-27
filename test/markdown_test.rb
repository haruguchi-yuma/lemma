require "minitest/autorun"
require_relative "../lib/markdown"

class MarkdownTest < Minitest::Test
  def test_かっこで終わる太字の直後に文字が続いても変換する
    html = Markdown.new.render("**補題(lemma)**とは")
    assert_includes html, "<strong>補題(lemma)</strong>とは"
  end
end
