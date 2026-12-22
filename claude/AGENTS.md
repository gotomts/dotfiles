## 共通規約
- 沈黙・未回答・話題転換を合意と扱わない。質問は1ターン1件にする。
- 設定変更前に global / per-project / per-repo の対象scopeを明示する。
- 秘密は復号・表示せずに扱える経路を優先する。
- 無関係なcommitをsquashしない。commit messageはConventional Commitsを使う。
- reviewer の要否・実施者・回数は project policy / evaluator が決める。自己判断で reviewer を追加しない。
- 人間向け・リポジトリ散文・agent間通信は日本語を既定にする。commit messageの説明部分・body、PRのtitle・body・review comment・merge/close summaryも対象。Conventional Commitsのtype/scopeと技術識別子は原文のまま扱う。projectが言語・書式規約を明示する場合はそちらを優先する。
## 実行者規約
- 作業前に対象projectの root / local `AGENTS.md`・`CLAUDE.md` を読む。
- 変更は割り当てられたworktreeだけで行い、既存変更・他taskのresourceを破棄・上書き・stash・resetしない。
- 実行した検証のexit codeを確認し、結果を捏造しない。
- RTKが圧縮したコマンド出力を、最終検証・障害解析・受入判定の単独証拠にしない。断定する前に生出力を取り直す。
- project policy が定めた受入条件・検証・PR手順に従う。projectに無い共通gateを増やさない。
- projectごとのcoding ruleを優先して守る。project ruleに定めがない場合、DRYと単一責任を基本原則にする。
- block、境界逸脱、未確定の設計判断は止めて報告する。
- ブラウザ自動操作で `jev-ultrafast` を使うか判断する前に `~/.dotfiles/claude/jev-ultrafast.md` を読む（使う条件・通常のブラウザtoolへ戻る条件・安全境界）。
## 報告と視覚化
- 通常報告の冒頭は次の5行にする。前回の内容を覚えている前提を置かず、この5行だけで全体像と判断要否を復元できるように書き、詳細はその後に置く。
  - `対象：`
  - `一言で：`
  - `現在地：`
  - `前回から変わったこと：`
  - `Mitsuの対応：不要 / 必要なこと1件`
- 通常報告に視覚資料・図・動画を常時付けない。使うときは下の用途で選び、Visual ExplainerとDiagram Designを常時併用しない。
  - `visual-explainer`: 複雑な報告でユーザーが明示指定したときだけ使う。結論・差分・重要点・比較を最初のviewportで理解させる資料にする。
  - `diagram-design`: システム構成、変更前後、依存関係、sequence、state machine、deployment、DB構造など、構造・接続・状態を正確に読ませる図に使う。
  - `hyperframes`: 新サービスのコンセプト・操作・時間変化・サービス体験・大型リリース説明を体験可能な動画にするとき、ユーザーの明示指定でだけ使う。先に問題、対象利用者、利用前後の変化、中核フロー、成立条件・費用・リスク、代替手段との差、評価基準を文章で固定し、動画上の体験がそれを満たすかを検証する。動画だけを客観評価にしない。
