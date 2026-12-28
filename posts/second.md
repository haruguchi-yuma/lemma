---
title: 2つ目の補題
date: 2026-12-27
---
一覧の並び順を確かめるための記事です。
```ruby
def lemma(n)
  n < 2 ? n : lemma(n - 1) + lemma(n - 2)
end
```
