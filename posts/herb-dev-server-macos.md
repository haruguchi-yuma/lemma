---
title: Herbの開発サーバーがmacOSで起動しない問題を調べて直した
date: 2027-01-02
---
## 概要
Herbの開発サーバー（`herb dev`）が、`No available ports found` と出て起動しなかった。
原因は、特定のmacOSとRubyの組み合わせだと、接続が拒否されてもRubyがソケットを返すことだった。そのせいで、空いているポートまで使用中に見えていた。
返ってきたソケットの `SO_ERROR` も確認するように修正し、PRを出したら無事マージされた。

- https://github.com/marcoroth/herb/pull/3289

## きっかけ
[Herb](https://herb-tools.dev) は HTML + ERB の開発者向けツール群で、HTML と ERB をまとめて1つの AST（抽象構文木）として解析できる。
何が嬉しいのかというと、気づきづらい HTML の閉じタグ忘れや構文エラーを検知したり（Lint）、インデントのずれを直したり（Format）できる。

Herb は RubyKaigi や Kaigi on Rails の発表で気になっていた。また、最近構文解析の学習を通じて興味が湧いていたので、冬休みの自由研究として触ろうと思ったところ、幸運にも？面白いバグに出会った。

## 調べたこと
### 14件のテストが落ちた
テストを動かしてみたところ、何やらエラーが出ていた。（6190件中14件で、すべて `herb dev` 関連）

```bash
bundle exec rake test
```

```
Expected /\AHerb dev server not started. Cannot listen on '192.0.2.1': / to match "Herb dev server not started. No available ports found.".
```

「そのアドレスでは待ち受けできない」というエラーを期待しているのに、実際は「空いているポートがない」と言われている。最初は自分の環境のせいかなと思ったが、どうやら全ポートが使用中に見えていそうだ。
ここからはAIと相談しながら進める。

### nc では空いている
VPNなどが悪さをしてこのポートを待ち受けているのかもしれないと仮説を立て、TCPポートの疎通確認のため、`nc` コマンドで確かめる。

```bash
$ nc -vz 127.0.0.1 65000
nc: connectx to 127.0.0.1 port 65000 (tcp) failed: Connection refused
```

結果は `refused` だった。このポートでは何も動かしていないので、`refused` はどうやら正しそう。
ここで残る容疑者はRubyかHerbだなと睨む。

### Socket.tcp だとつながる
次にHerbを通さず、Ruby側で確認してみる。
下のコードは、Herbの判定メソッド `port_listening?` を模したもの。

```bash
$ ruby -rsocket -e 'Socket.tcp("127.0.0.1", 65000, connect_timeout: 1).close; puts "connected"'
connected
```

このポートで待ち受けているものはないのに、`connected` はおかしい。

ここまでを整理すると

1. Herbの判定ロジックが壊れているわけではなさそう
   - Herbを通さなくても再現したから
2. VPNが悪さをしているわけでもなさそう
   - 何かが接続を受け付けているなら、`nc` も成功するはずだから

## 原因
ここからの調査はAI丸投げタイム。

Ruby側に既存の報告（[Bug #22223](https://bugs.ruby-lang.org/issues/22223)）があることを突き止める。ざっくりまとめると、macOS 27（ベータ版）で `Socket.tcp` が、接続に失敗しているのに、接続成功としてソケットを返してしまう問題だった。ほかでも macOS 15.8.1 以降と 26.7 以降で[同じ挙動の報告](https://github.com/redis/hiredis/pull/1401)がある。

### Rubyが結果を確かめる方法
修正前のRuby側の処理は、おおよそ以下の通り。

1. `connect_nonblock` でノンブロッキング接続を開始する。
2. 結果が出るまで `wait_writable` で待つ。
3. もう一度 `connect_nonblock` を呼び出して接続状態を確認する。
4. `EISCONN` が返ってきたら、接続成功と判断する。

### macOSの答え方が変わっていた
問題は3番。該当する macOS では、接続を拒否されたソケットにもう一度 connect すると、本来の `ECONNREFUSED` ではなく `EISCONN` が返ってくる。Rubyはこれを接続成功として扱うため、誤判定してしまう。

| エラー | 意味 |
| --- | --- |
| ECONNREFUSED | 接続先に拒否された |
| EISCONN | すでに接続されている |

ただし、ソケットに記録されたエラー状態（`SO_ERROR`）には、拒否されたことがちゃんと残っている。

### 手元で確かめる
macOS 15.8.3 で確認した。なお、`exception: false` を付けた `connect_nonblock` は、`EISCONN` のときも `0`（成功）を返す。

```bash
$ cat > /tmp/connect.rb <<'E'
require "socket"
addr = Socket.sockaddr_in(65000, "127.0.0.1")
s = Socket.new(:INET, :STREAM)
p s.connect_nonblock(addr, exception: false)   # 1. 接続を始める
s.wait_writable(1)                             # 2. 結果が出るまで待つ
p s.connect_nonblock(addr, exception: false)   # 3. もう一度接続する
p s.getsockopt(:SOCKET, :SO_ERROR).int         # 4. SO_ERROR を見る
E
$ ruby -v && ruby /tmp/connect.rb
ruby 4.0.2 (2026-03-17 revision d3da9fec82) +PRISM [arm64-darwin24]
:wait_writable
0  # 成功扱い
61 # でも記録は接続拒否（ECONNREFUSED）
```

## 直す
### なぜHerb側で直すのか
Rubyのバージョンごとの対応状況は、以下の表のようになっていた。

| Ruby | 状態 |
| --- | --- |
| 3.3系 | 未修正（最新の3.3.14でも） |
| 3.4系 | 3.4.11で修正 |
| 4.0系 | 4.0.7で修正（Herbの指定は4.0.2） |
| 4.1系 | 最初から修正済み |

Herbの指定は当時4.0.2で、バグが残っていた。4.0.7まで上げれば解決するはずだ。しかし、HerbはRuby 3.3以上をサポートしていて、3.3には修正が入らない見込みだった。そのため、Herb側を修正することにした。

### 修正内容
Ruby本体の修正と同じく、`SO_ERROR` を見て判断するようにした。

```diff
-Socket.tcp(WILDCARD_HOSTS.fetch(host, host), port, connect_timeout: 1).close
-true
+Socket.tcp(WILDCARD_HOSTS.fetch(host, host), port, connect_timeout: 1) do |socket|
+  socket.getsockopt(:SOCKET, :SO_ERROR).int.zero?
+end
```

これで14件とも通り、`herb dev` も起動するようになった。
CIはLinuxで動いているので、`Socket.tcp` をスタブして拒否されたソケットを返すようにし、どのOSでも確認できるテストも1件追加した。

PRは翌日、修正なしでマージされた。

## 感想
実はコードに関わる OSS への貢献はこれが初めてかも。
ネットワークはまだまだ自信がないことが多いが、AIと壁打ちできるので知識がついていくのが面白い。
コードは真心込めて手作業で直した。当面、趣味でAIにコードを生成させる気はない。（コードを書く自体が目的な場合）
