# Lemma

プログラミングと数学のブログです。記事の置き場所と、サイトを組み立てる Ruby のコードをまとめています。

**https://haruguchi-yuma.github.io/lemma/**

数式をストレスなく書ける場所がほしくて、静的サイトジェネレーターから自作しました。

## 仕組み

`posts/` の Markdown を `bin/build` が読み、`_site/` に HTML を書き出します。

| 役割 | 使っているもの |
| --- | --- |
| front matter の読み取り | `YAML.safe_load` と `Data`（`lib/post.rb`） |
| Markdown の変換 | [Commonmarker](https://github.com/gjtorikian/commonmarker) |
| コードの色付け | [Rouge](https://github.com/rouge-ruby/rouge) |
| 数式 | [KaTeX](https://katex.org/)（ブラウザで描画） |
| ページの組み立て | ERB（`templates/`） |

`main` に push すると、GitHub Actions がテストとビルドを行い、GitHub Pages に公開します。

## 記事を書く

Ruby 4.1 以降が必要です。

```sh
bundle install
ruby bin/new my-post         # posts/my-post.md を作る
bundle exec ruby bin/serve   # ビルドして http://localhost:8000 で見る
```

`bin/serve` は起動時に一度だけビルドします。記事を直したら、別のターミナルで `bundle exec ruby bin/build` を実行してください。

数式は `$...$` と `$$...$$` で書けます。

## テスト

```sh
bundle exec ruby -e 'Dir.glob("./test/*_test.rb") { require it }'
```
