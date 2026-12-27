require "minitest/autorun"
require "tmpdir"
require_relative "../lib/post"

class PostTest < Minitest::Test
  def test_front_matterとファイル名から記事を組み立てる
    post = load_post(<<~MARKDOWN, filename: "first-lemma.md")
      ---
      title: テストタイトル
      date: 2026-12-26
      ---
      こんにちは
    MARKDOWN

    assert_equal "テストタイトル", post.title
    assert_equal "first-lemma", post.slug
    assert_equal Date.new(2026, 12, 26), post.date
    assert_equal "こんにちは\n", post.body
  end

  def test_本文に区切り線があっても途中で切れない
    post = load_post(<<~MARKDOWN)
      ---
      title: テストタイトル
      date: 2026-12-26
      ---
      こんにちは
      ---
      ごきげんよう
    MARKDOWN

    assert_equal "こんにちは\n---\nごきげんよう\n", post.body
  end

  private

  def load_post(source, filename: "sample.md")
    Dir.mktmpdir do |dir|
      path = File.join(dir, filename)
      File.write(path, source)
      Post.load(path)
    end
  end
end
