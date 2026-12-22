# リポジトリ構造

このリポジトリは macOS の開発環境を再現するための dotfiles である。

- `CONTEXT.md` — AI エージェント指示の層（グローバル / プロジェクト AGENTS.md・SOUL.md・CLAUDE.local.md・channel prompt）を区別する用語集
- `aliases` — alias 定義の SSOT（root 直下、`~/.aliases` にシンボリックリンク）。旧 `nix/modules/home/zsh.nix` の `shellAliases` から移行（`setup/link.zsh` が配置、Tier 1）
- `scripts/` — 外部シェルスクリプト（`aliases` の alias から呼び出される。旧 `aliase/` から改名）。`jev-development-control-plane.py` は global scope の補助 CLI（alias `jev-dev`、stdlib のみ）で、開発 lane の状態照合・次 gate 候補を TypeSafe Jev に型付きで提案させる shadow-mode 基盤。返るのは提案だけで実行根拠にはならず（結果は常に `automatic_action: false`）、`TYPESAFE_API_KEY` が無いときは外部 API を呼ばない。運用は `docs/jev-development-control-plane.md`。`opsa-infra.zsh` は 1Password Service Account の token を Keychain から取り `op run --env-file <非追跡 template> -- <command>` にだけ流す wrapper（設計と runbook は `docs/superpowers/specs/2026-09-14-onepassword-claude-code-secret-boundary.md` の 4 章）。`opsa-development.zsh` は同じ形の Development 用 wrapper（alias `opsa-development`）で、token・env-file template・Vault scope をインフラ用とは分けた別系統として持つ（運用は `docs/jev-development-control-plane.md` の「秘密の注入」）。`jev-ultrafast.zsh` は Claude Code と Hermes が共有する Jev Ultrafast（browser-use/jev-ultrafast）の CLI で、Tier 1 が `${HOME}/.local/bin/jev-ultrafast` に置く。Jev 専用 profile の Chrome だけを起動・接続し、使う条件・通常のブラウザ tool へ戻る条件・安全境界は `claude/jev-ultrafast.md`
- `setup/` — Tier 1（リアルタイム symlink）・Tier 2（明示的スクリプト実行）・Tier 3（カットオーバー・ロールバック）の実装。`darwin-rebuild switch` を使わず、`zsh setup/link.zsh` で dotfiles を配置し（Tier 1）、`setup/languages.zsh`（mise による言語ランタイム + corepack + バージョン固定 CLI）／`setup/defaults.zsh`（macOS defaults・IME）／`setup/pam.zsh`（Touch ID for sudo）／`setup/claude-code.zsh`（Claude Code CLI をネイティブ版として公式インストーラで `${HOME}/.local/bin` へ install-if-absent。版は固定せず Claude Code 自身の自動更新に任せる。パスは `setup/lib/claude-code.zsh` に集約し、`setup/migrate.zsh` の health check も同じ定義から引く）／`setup/claude-sync.zsh`（skills clone・plugin sync・MCP merge）／`setup/codex-sync.zsh`（config.toml seed-if-absent）／`setup/herdr-sync.zsh`（Herdr ローカルプラグインの link・allowlist 配置）／`setup/hermes-sync.zsh`（Hermes へ RTK 連携プラグインを `rtk init --agent hermes` で、catalog 版 pstack を commit 固定の `hermes plugins install` で導入。パスと導入判定は `setup/lib/hermes.zsh` に集約し、`setup/migrate.zsh` の health check も同じ定義から引く）／`setup/jev-ultrafast.zsh`（Jev Ultrafast を commit SHA 固定で `uv tool install` し、専用ブラウザの profile を用意する。revision・導入先・profile のパスは `setup/lib/jev-ultrafast.zsh` に集約し、`setup/migrate.zsh` の health check も同じ定義から引く）／`setup/notion.zsh`（Notion CLI `ntn` を公式インストーラで `${HOME}/.local/bin` へ install-if-absent。宣言する版とパスは `setup/lib/notion.zsh` に集約し、`setup/migrate.zsh` の health check も同じ定義から引く）を個別実行する（Tier 2）。既存 PC を home-manager 込みの旧構成から移行する場合は `setup/cutover.zsh`（pre-flight build 確認 + `darwin-rebuild switch`）／`setup/rollback.zsh`（`.before-nix` 衝突検出付きロールバック）を使う（Tier 3）。**実機での実行は `setup/migrate.zsh` が唯一のエントリポイント**（`--dry-run`/`--apply`。Tier 1/2/3 を依存順（Phase 1: link → Phase 2: cutover/pam [root] → Phase 3: languages/defaults/claude-code/claude-sync/codex-sync/herdr-sync/hermes-sync/notion/jev-ultrafast）で実行し、`~/.dotfiles-migrate/manifest.log` で部分適用を検出・再開する。fail-closed、rollback.zsh は自動では呼ばない）。個別スクリプトの直接実行はメンテナンス目的のみ。詳細は `setup/README.md` と `docs/superpowers/specs/2026-08-21-restore-script-management-inventory.md`・`docs/superpowers/specs/2026-08-22-restore-script-management-tier3-cutover-design.md`・`docs/superpowers/specs/2026-08-22-migrate-orchestrator-recovery-plan.md` を参照
- `claude/` — Claude Code 設定（`~/.claude/` にシンボリックリンク）
- `claude/hermes/SOUL.md` — Hermes Agent 用グローバル指示（`~/.hermes/SOUL.md` にシンボリックリンク）
- `claude/pstack-models.md` — pstack (Claude Code 版 `pstack@pstack-claude`) 公式の user sheet（`~/.claude/pstack-models.md` にシンボリックリンク）。`session hook: off` で SessionStart の自動 routing を止め、playbook は Hermes の実装 brief が名指しして使う。marketplace は `claude/settings.json` の `source.ref` で hook を確認した commit に固定し、`setup/claude-sync.zsh` が `<repo>#<ref>` で add する
- `claude/jev-ultrafast.md` — Claude Code と Hermes が共有する Jev Ultrafast の利用規約（使う条件・戻る条件・安全境界）。on-demand で読む md で、`claude/AGENTS.md` と `claude/hermes/SOUL.md` には 1 行のポインタだけを置く
- `claude/skills/` — Claude Code 個人スキル層（`~/.claude/skills` にシンボリックリンク）。自作 skill は `gotomts/skills` が SSOT で相対 symlink だけを置き、外部由来のみ実体を持つ
- `claude/hooks/` — Claude Code hook スクリプト（`~/.claude/hooks/<name>` へファイル単位でシンボリックリンク）
- `claude/mcp-servers.json` — user scope の MCP server 宣言（`setup/claude-sync.zsh` 実行時に `~/.claude.json` に merge、Tier 2）
- `codex/config.base.toml` — Codex CLI の宣言的 seed 設定（`~/.codex/config.toml` 不在時のみ `setup/codex-sync.zsh` が cp する、Tier 2。`~/.codex/config.toml` はアプリ所有の running config なので symlink・追跡しない）
- `config/` — アプリケーション設定（starship, yazi, cmux, ghostty, zed）（`~/.config/` にシンボリックリンク）
- `config/git/` — git 設定・ignore（`config`/`ignore`、`~/.config/git/` にシンボリックリンク）。Tier 1 移行時に新設した plain ini（旧 SSOT は `nix/modules/home/git.nix` の `programs.git`）
- `docs/` — 設計ドキュメント・実装プラン（シンボリックリンク対象外）
- `functions/` — zsh カスタム関数（`~/.functions/` にシンボリックリンク）
- git 設定は `config/git/config`（plain ini）が SSOT で、Tier 1 (`setup/link.zsh`) が `~/.config/git/config` へ symlink する（旧 SSOT は nix の `programs.git`、`nix/modules/home/git.nix` は Tier 3 で削除済み）。`~/.gitconfig` は `setup/link.zsh` の `fs::ensure_realfile` が書き込み可能な実体ファイルとして用意し、`git config --global` で書き込むツール（coderabbit の machineId 等）の PC 固有値を隔離する落書き帳として使う（リポジトリには格納しない）
- `.gitignore` — リポジトリ内に偶発的に作られたローカル overlay ファイル（例: `nix/modules/darwin/homebrew.local.nix`）を保険的に除外する
- `gitignore_global` — グローバル gitignore（`~/.gitignore_global` にシンボリックリンク）
- `grip/` — grip 設定（`~/.grip/` にシンボリックリンク）
- `herdr/` — Herdr のローカルプラグイン置き場。`herdr/plugins/safe-worktree/` は allowlist 済みリポジトリでリモート既定ブランチの最新 SHA を base に linked worktree を作り、`worktree.created` イベントで直接作成を監査する（削除・自動修復はしない）。`setup/herdr-sync.zsh`（Tier 2）が `herdr plugin link` で作業ツリーを直接登録し、allowlist の SSOT `config/repos.json` をプラグイン設定ディレクトリへシンボリックリンクする（非公開リポジトリは追跡しない `repos.local.json` 側に書く）。登録先パスがそのまま保存されるため、link と設定配置は primary チェックアウト（`~/.dotfiles`）から実行したときだけ行う（使い捨て worktree を登録すると削除時に壊れるため）。パス解決は `setup/lib/herdr.zsh` に集約し、`setup/migrate.zsh` の health check も同じ関数から引く。詳細は `herdr/plugins/safe-worktree/README.md`
- `nix/` — nix-darwin + flakes による Homebrew パッケージ管理定義（`darwin-rebuild` から参照される。home-manager は Tier 3 で廃止済み、詳細は `nix/README.md`。`nix/lib/` は Brewfile 生成用の小さな Nix ヘルパー、`nix/tests/` は生成 Brewfile 側ロジックの bats テストで、`nix-check` workflow が実行する）
- `ssh/` — SSH 設定（`~/.ssh/` にシンボリックリンク）
- `zsh/` — zsh 補完ファイル（`~/.zsh/` にシンボリックリンク）
- `zshrc` — zsh 設定（`~/.zshrc` にシンボリックリンク）
- `zshenv` — zsh 環境変数（`~/.zshenv` にシンボリックリンク）。`${HOME}/.local/bin` を PATH へ載せる唯一の場所（pipx の出力先であり、Homebrew formula が無い CLI の導入先。例: `setup/notion.zsh` が入れる `ntn`）。追加は **append で 1 回だけ** — prepend にすると Homebrew/mise が供給する同名コマンドを横取りして既存の解決順が変わる。`zshrc` 側に同じ追加を書かない（`setup/tests/zshrc.bats` が重複を落とす）

# シンボリックリンク管理

シンボリックリンクは Tier 1 (`setup/link.zsh`) で管理する（home-manager は Tier 3 で廃止済み）。新規 dotfiles は `setup/link.zsh` に `fs::link_file <repo path> <$HOME path>` 呼び出しを 1 行追加して宣言すること。

`fs::link_file` は常にリポジトリの実ファイルを直接指す plain symlink を作る（nix store を経由しないため read-only 問題はそもそも起きない）。`config/zed/settings.json` がこの対象で、Zed で UI 操作（テーマ変更・パネル配置）をすると dotfiles に差分が出る。`claude/settings.json` と同じく、コミット時は意図した変更だけ stage すること。

# Homebrew パッケージ管理

- パッケージの追加・削除は `nix/modules/darwin/homebrew.nix` で管理する
- 手動 `brew install` は role に関わらず避ける。`homebrew.nix` に記録が残らず別 PC で復元されないため、再現性が必要なものは必ず `homebrew.nix` に追記する
- ただし **`switch` は宣言外パッケージを削除しない**（`onActivation.cleanup = "none"`、全 role 共通）。宣言から行を消しても実機には残り続けるので、落としたいものは `brew uninstall` / `brew uninstall --cask <cask>` を手動で実行する。`--zap` はアプリ固有のユーザーデータまで消すため、zap stanza の中身を確認してから付けること
- `homebrew.nix` は role 別 declarative セットの宣言。`Brewfile` は削除済み
- 既存のパッケージのみを対象とする。ユーザーが明示的に依頼していないパッケージを追加しない
- `taps` / `brews` / `casks` / `masApps` の区分を守る
- CLI tool は Homebrew (`homebrew.nix` の `brews`) で管理する（Tier 3 で home-manager の `packages.nix` から完全移行済み）
- 例外として、**バージョンを固定する必要がある CLI tool だけは mise で供給する**（`setup/languages.zsh`、Tier 2）。Homebrew formula は任意バージョンの pin を表現できず、nix-darwin の `homebrew.brews` にも version フィールドが無いため、宣言的に版を固定できる経路が mise しかないことによる。現状の対象は standalone `dolt`（beads が要求する 2.2.0）。Homebrew が同名 formula を他パッケージの依存として引き込んでいてもそれは削除せず、PATH 先頭を mise が取ることで実行体だけを mise 側に寄せる（non-interactive shell は `zshenv` の `mise activate --shims`、interactive shell は `zshrc` の `mise activate zsh` が `brew shellenv` の後に走ることによる）
- もう 1 つの例外は **Homebrew 経由では版の運用が成立せず、かつ宣言的に供給できる経路が公式インストーラしか無い CLI tool** で、その場合だけ公式インストーラを呼ぶ専用の Tier 2 スクリプトを立てる。現状の対象は 2 つで、版の扱いが逆になっている
  - Notion CLI の `ntn`（`setup/notion.zsh`）— Homebrew formula が無い。mise の npm backend でも導入できるが、グローバル CLI を Node ランタイムに依存させないため公式配布バイナリを選んでいる。**版は宣言側で固定する**（`setup/lib/notion.zsh` の `NTN_PINNED_VERSION`）。インストーラ既定の `latest`（導入した日で版が決まる）には倒さない。更新は dotfiles 側の明示変更で行い、実機の版ずれは `setup/migrate.zsh` の health check が fail-closed で検出する（自動差し替えはしない）
  - Claude Code CLI の `claude`（`setup/claude-code.zsh`）— cask (`claude-code`) は存在したが、cask 経由だと Claude Code 自身のバックグラウンド自動更新が効かず、`brew upgrade` を回した PC だけが新しい版になって複数台で版が食い違う（公式もネイティブ版を推奨）。**版は固定しない** — 自動更新が効くことが移行理由そのものなので、宣言側で pin すると更新が走るたびに health check が落ちる。health check は実体（`${HOME}/.local/bin/claude`）の存在だけを fail-closed で見る。導入先は環境変数で渡せず、`claude install` が置く固定パスを `setup/lib/claude-code.zsh` に書き留めている
- PC ローカル専用の cask は `~/.config/dotfiles/homebrew.local.nix`（リポジトリ外配置）で declarative に宣言する。`homebrew.nix` が絶対パスで `builtins.pathExists` + `import` する。用途は「git に追跡させたくないが、この PC では declarative に宣言しておきたい cask」（例: 特定アカウントの個人用ツール、業務用アプリ）。cleanup を将来 zap に戻したときに消されない保険でもある。別 PC では復元されないため、再現性が必要なものは `homebrew.nix` 本体に書くこと。現状 casks のみ対応（brews / taps / masApps の overlay が必要になったら `homebrew.nix` の `local` 解決を拡張する）。nix flake は git tree のみコピーするため、`.gitignore` で除外したリポジトリ内ファイルは flake から不可視になる点に注意（リポジトリ外配置を選んでいる理由）

# zsh スクリプト規約

- シバンは `#!/bin/zsh` を使用する
- 環境変数の参照は `${VAR}` 形式で統一する（`$VAR` ではなく）
- パスの参照には `${HOME}` を使用する（`~` ではなく）

# Claude Code 設定

- Claude Code CLI 本体はネイティブ版（`${HOME}/.local/bin/claude`）で、Tier 2 の `setup/claude-code.zsh` が install-if-absent で入れる。版は dotfiles では宣言せず Claude Code 自身の自動更新に任せる
- Homebrew cask (`claude-code`) は `homebrew.nix` から削除済み。ただし `onActivation.cleanup = "none"` なので **宣言から外しても実機の cask は消えない**。既存 PC では `brew uninstall --cask claude-code` を手動で 1 度だけ実行する（未実行のままだと `/opt/homebrew/bin/claude` が PATH 上でネイティブ版より先に来て、cask 版が使われ続ける）
- その uninstall に **`--zap` を付けてはいけない**。`claude-code` cask の zap stanza は `~/.local/bin/claude`・`~/.local/share/claude`・`~/.claude.json*`・`~/.claude` を消す、つまり **ネイティブ版の実体と MCP / 認証設定ごと吹き飛ぶ**。落としたいのは `binary "claude"` の symlink と Caskroom エントリだけなので `--zap` 無しで足りる
- `claude/` 配下の静的ファイル（settings.json/CLAUDE.md/AGENTS.md/skills/hooks）は Tier 1 (`setup/link.zsh`) により `~/.claude/` にシンボリックリンクされる
- そのため `~/.claude/` を書き換えるツール (plugin install・skill install・settings の UI 操作) の出力は、別リポジトリで作業していてもこのリポジトリの作業ツリーに着地する。commit 前に対象リポジトリ (dotfiles か案件か) を確認し、意図した変更だけを stage すること
- `claude/settings.json` の `agent-hooks/claude-hook` を含む hook entry は Orca（Herdr と併用）の生成物で、`orca agent hooks on` の出力をそのまま追跡する（Hermes 側の Orca hook は `~/.hermes/config.yaml` で別管理）。手で編集しない。手書き hook は同じ event の managed entry より前に置き、ファイルは `jq .` と同じ整形を保つ — Orca は起動のたびに managed entry を各 event 末尾へ付け直し、結果が同一なら書かないので、この形を守る限り source checkout は dirty にならない（`setup/tests/claude-settings.bats` が検証）。Orca 更新や Claude の版上げで managed entry が変わると、Orca 起動時に symlink 越しに書き戻されるので、その差分を確認して commit する（隣に作られる `settings.json.bak` は ignore 済み）。`orca agent hooks off` は Hermes を含む全 agent の hook を外し、Orca の設定で Claude を無効化すると tracked entry が消えるため、どちらも実行しない
- グローバル指示は `claude/AGENTS.md` と `claude/hermes/SOUL.md` をそれぞれ独立に直接編集する。両者に共通する規約があっても、片方を他方から生成しない
  - `claude/AGENTS.md` — 実装ワーカー向け。Claude Code は `claude/CLAUDE.md` の `@AGENTS.md` import で取り込み、Codex CLI は `~/.codex/AGENTS.md` への symlink 経由 (`setup/link.zsh`) で同じファイルを読む
  - `claude/hermes/SOUL.md` — オーケストレーター向け。Hermes は `~/.hermes/SOUL.md` への symlink 経由 (`setup/link.zsh`) で読む
  - Tier 1 の symlink が常に working tree を直接指すため、編集はそのまま即時反映される
  - ルールを足すときの行き先: 実装ワーカー (Claude Code / Codex) なら `claude/AGENTS.md`、オーケストレーター (Hermes) の委譲の作法なら `claude/hermes/SOUL.md`。両方に効かせたいなら両方へ書く
  - **グローバルに置いてよいのは「モデルの既定挙動と異なり、かつコードや履歴から読み取れない」ものだけ**。既定でやることを書き直すと、system prompt と競合して判断を鈍らせる。特定リポジトリでしか効かないものは対象リポジトリの `AGENTS.md`、発火条件が限られるものは skill か on-demand の md (`claude/handoff-policy.md` 等) へ置き、常時ルールには 1 行のポインタだけ残す
  - `claude/AGENTS.md` は Claude Code の system prompt が既に持つ規範 (周辺コードに合わせる / 検証結果を忠実に報告する / メモリ管理 / スコープを勝手に広げない) を重複させない
- `claude/CLAUDE.md` は `@AGENTS.md` / `@CLAUDE.local.md` の import 行のみの薄い参照ファイル。プロジェクト固有のルールはここに書かない (グローバル指示は `claude/AGENTS.md` 側に集約)
- `claude/settings.json` は全プロジェクト共通の設定（パーミッション、プラグイン、フック等）を管理する
- `settings.json` の `enabledPlugins` は `setup/claude-sync.zsh`（Tier 2）が同期するが、**未インストールのものを install するだけ**で既存 plugin は更新しない（`homebrew.onActivation.upgrade = false` と同じ方針）。plugin の更新手順は `nix/README.md`「Claude plugin の定期メンテナンス」を参照
- `claude/skills/` は個人スキル層。`setup/link.zsh`（Tier 1）が `~/.claude/skills` に symlink で展開する。中身は 2 系統に分かれ、配置で判別できる
  - **自作 skill = 相対 symlink**。別リポジトリ `gotomts/skills` が SSOT で、`claude/skills/<name>` は `../../../ghq/github.com/gotomts/skills/<name>` を指す。dotfiles 側に実体は置かない。編集は skills リポの working tree で行い、`~/.claude/skills` から 3 段の symlink を辿って即反映される（再実行不要）。絶対パスにするとユーザー名が公開リポに載るため相対で書く（参照先を固定できるのは `ghq.root = ~/ghq` のため）。clone が無いと dangling になるので、`setup/claude-sync.zsh`（Tier 2）が不在時のみ clone する（既存 clone は pull もチェックアウト変更もしない）
  - **外部由来（vendor）skill = 実体**。中身は編集しない（更新は upstream の手順に従う）。SKILL.md frontmatter の `maintainer: gotomts` は自作の出所マーカーで、skills リポ側の SKILL.md に残る
  - 上流 commit を固定して取り込んだ vendor skill は、上流の中身に手を入れず、出所・commit・license を同じディレクトリの `UPSTREAM.md` と同梱 `LICENSE` に残す（現状 `diagram-design`）
- Claude Code 版の Visual Explainer（`visual-explainer@visual-explainer-marketplace`）と HyperFrames（`hyperframes@hyperframes`）は、上流 README の公式経路どおり marketplace + plugin で入れ、pstack と同じく `extraKnownMarketplaces.<name>.source.ref` で中身を確認した commit に固定する（`setup/tests/claude-settings.bats` が検証）。HyperFrames は Git LFS を含む monorepo なので vendor しない。報告・視覚化での使い分けは `claude/AGENTS.md`（実装ワーカー）と `claude/hermes/SOUL.md`（委譲）にある
- `claude/hooks/` は hook スクリプト置き場。`settings.json` の `hooks` から `$HOME/.claude/hooks/<name>` で参照する。ブロック目的の hook は exit code を 0（通過）か 2（ブロック）のみに限定すること。それ以外の非ゼロは Claude Code が non-blocking error として扱い、hook が素通りする
- `claude/hooks/` の symlink は `setup/link.zsh`（Tier 1）でファイル単位に宣言する（ディレクトリごとの symlink にしない）。`~/.claude/hooks/` を実体ディレクトリのまま残し、公開リポジトリに載せられない PC 固有 hook を同じディレクトリに同居させるため。ディレクトリごと symlink すると実体と衝突する事故が旧 home-manager 運用時代に実際に起き、`~/.claude` 配下だけでなく **全 symlink が張られなくなった**（system 側は成功するので気づきにくい）。Tier 1 の `fs::link_file` でも同種の衝突は起き得るため、単一ファイル symlink の運用は維持する。dotfiles に hook を追加したら `setup/link.zsh` に `fs::link_file` 呼び出しを 1 行足すこと
- `claude/mcp-servers.json` は user scope の MCP server を declarative 宣言する。`setup/claude-sync.zsh`（Tier 2）実行時に `~/.claude.json` の `mcpServers` キーに recursive merge する (add-only、claude.ai connector など宣言外エントリは保持)。`~/.claude.json` は Claude Code が動的に書き換える running config (OAuth token を含む) のため symlink 化できない事情への対応
- `~/.codex/config.toml` は Codex / ChatGPT desktop アプリが動的に書き換える running config (絶対パス・marketplaces・plugins・trust_level 等) のため symlink・追跡しない。`codex/config.base.toml` を宣言的 seed とし、`setup/codex-sync.zsh`（Tier 2）が **seed-if-absent** (ファイル不在時のみ cp、既存はアプリ所有として一切触らない) で配置する。Codex の MCP server を宣言的に効かせたい場合は `config.base.toml` に書く (新規 PC のみ反映。既存機は `~/.codex/config.toml` へ手動追記)。`~/.claude.json` と同種の「symlink 化不可な running config」対応
- コンテキスト節約ツールは 2 つを併用する。削るトークンの場所が直交しているため、どちらか一方では代替にならない
  - **RTK** (`rtk`、Apache-2.0、`homebrew.nix` の `coreBrews` で宣言) — Bash に渡すコマンドを `rtk <cmd>` へ書き換えて**コマンド出力**を圧縮する。Claude Code 連携は `claude/settings.json` の `PreToolUse: Bash` hook (`rtk hook claude`) に直接宣言する。**`rtk init -g` は実行しないこと** — Tier 1 の symlink 越しに追跡済みの `claude/settings.json` を書き換えてしまう（PC ローカルの設定 `~/Library/Application Support/rtk/config.toml` は rtk 自身が持つ running config なので、dotfiles では宣言しない）。hook 順序は「破壊的コマンドブロック → rtk hook」で、`rm -rf` 等が書き換えを通る前に exit 2 で止まる。rtk 不在の PC では hook 自身が `command -v rtk` で素通りする。過去に一度撤去した経緯（hook のプロセス起動オーバーヘッドと出力潰し、`de29cfb`）があるため、体感が悪化したらまず settings.json から hook を外して切り分ける
  - **Context Mode** (`context-mode@context-mode` plugin、marketplace は `mksglu/context-mode`) — MCP の sandbox tool 側へ大きな出力を退避し、セッション状態を SQLite に持つことで**ツール入出力とコンパクション**を削る。Claude Code だけに入れる（Hermes には入れない）。**ライセンスは Elastic License 2.0 (ELv2) で OSI 承認のオープンソースではない**。ソースは公開され自分で使う分には制限が無いが、(1) ホスティング/マネージドサービスとしての提供、(2) ライセンス表示の削除、の 2 つが禁止される。**永続データを残す**点も踏まえて使うこと: セッションイベント・統計と索引済みコンテンツをプロジェクト単位の SQLite DB に保存する（保存先 root は adapter 既定で、Claude Code なら `~/.claude/context-mode`。`<root>/sessions` と `<root>/content` に分かれ、`CONTEXT_MODE_DIR` で移せる。索引済みコンテンツには `~/.context-mode/content/` も使われる）。公式の説明ではネットワーク送信もテレメトリも無く全てローカルで、セッション DB に落とす前に token / secret 類はマスクされるが、リポジトリの中身が `~` 配下に第 2 のコピーとして残ることは変わらない。索引の消去は `/context-mode:ctx-purge`
- 外部由来 (vendor) の skill を両 agent で共有する場合は `claude/skills/<name>/` を単一ソースとし、`~/.codex/skills/<name>` を `setup/link.zsh`（Tier 1）で個別 entry symlink する (Codex skills ディレクトリはアプリ管理 skill と同居するため全体 symlink はしない)。外部 skill を install すると `~/.claude/skills` 経由で dotfiles 作業ツリーに着地するので、機微情報を grep 確認のうえ vendor として commit する

# Hermes Agent 設定

Hermes はオーケストレーター役の AI エージェントで、実装は Claude Code へ委譲する。読み込み経路の詳細は `docs/memory-loading.md` を参照。

- グローバル規範の注入口は `~/.hermes/SOUL.md` (`setup/link.zsh` が `claude/hermes/SOUL.md` へ symlink)。**cwd に依存せず必ず system prompt に入る唯一のファイル**であり、他の候補 (`~/AGENTS.md` / `~/.hermes.md`) は cwd がリポジトリへ移ると失効する
- Hermes の context file 探索は「最初に見つかった 1 種類だけ」を読む (`.hermes.md` → `AGENTS.md` の git root→cwd チェーン → `CLAUDE.md` → `.cursorrules`)。チェーンは git root より上へ遡らない
- gateway の cwd はホーム固定 (`terminal.cwd: .` はホームに解決される)。ホームは git リポジトリではないため、**対象リポジトリの AGENTS.md は自動注入されない**。Hermes 側は作業開始時に自分で Read する規約を `claude/hermes/SOUL.md` に持つ
- SOUL.md は Hermes の identity 区画に載り、既定の自己紹介文を置き換える
- `~/.hermes/config.yaml` は Hermes が動的に書き換える running config (channel_prompts / onboarding / telemetry 等) なので symlink・追跡しない。`~/.claude.json` や `~/.codex/config.toml` と同種の扱い
- RTK 連携プラグインは Tier 2 の `setup/hermes-sync.zsh` が `rtk init --agent hermes` で入れる（生成先 `~/.hermes/plugins/rtk-rewrite/`、登録先は `config.yaml` の `plugins.enabled`）。生成物もその登録先も Hermes 所有の running config なので追跡しない。宣言側で固定するのは「rtk を入れること（`homebrew.nix`）」と「その rtk に Hermes 用アダプタを張らせること（このスクリプト）」だけ。Hermes が入っていない PC（`~/.hermes/config.yaml` が無い）では何もしない — `~/.hermes` ディレクトリ自体は Tier 1 が SOUL.md を置くために必ず作るので、導入判定には使えない
- pstack は Tier 2 の `setup/hermes-sync.zsh` が plugin catalog の `pstack`（実体 `Cloeille/pstack`）を `setup/lib/hermes.zsh` の `HERMES_PSTACK_REF` に固定して入れる。固定した commit は skill 登録だけで hook を持たない。補助 skill 扱いで、`pstack:poteto-mode` を Hermes の実行オーケストレーターにしない規約は `claude/hermes/SOUL.md` にある
- Context Mode は Hermes には入れない（Claude Code 専用）。Hermes 側の compression 設定も変更しない
- channel prompt (config.yaml の `discord.channel_prompts`) は SOUL.md より後に注入される上書き層。リポジトリ固有の事実 (checkout パス・origin・既定ブランチ・権限の差分・期限付きの暫定例外) だけを置き、汎用ルールは `claude/hermes/SOUL.md` に集約する

# Nix 環境

`~/.dotfiles/nix/` 配下で nix-darwin + flakes による Homebrew パッケージの宣言的管理を行う（home-manager は Tier 3 で廃止済み、`setup/*.zsh` に移行）。詳細手順は `nix/README.md` を参照。

## 主要コマンド

```sh
cd ~/.dotfiles/nix

# 副作用なしビルド確認 (CI と同じ検証を手元で)
# --extra-experimental-features: このリポジトリは nix.conf を所有しないため、
# bare な nix サブコマンドには用途単位で明示する (nix/README.md の「前提」を参照)
USER=ciuser nix --extra-experimental-features "nix-command flakes" \
  build .#darwinConfigurations.default.system --no-link --impure

# 適用 (sudo 必須、USER=$USER は sudo の env_reset で USER=root になるのを回避、--impure は username 動的解決のため必須)
sudo USER=$USER darwin-rebuild switch --flake .#default --impure

# 直前世代に戻す
sudo darwin-rebuild switch --rollback

# 世代一覧
darwin-rebuild --list-generations
```

## 重要な設計判断

- **`nix.enable = false`**: ローカル PC に Determinate Nix がインストールされている前提。nix-darwin の native Nix 管理は Determinate daemon と競合するため、`nix/darwin.nix` で明示的に無効化している
- **experimental-features はこのリポジトリの所有物ではない**: `nix.enable = false` により nix-darwin は `/etc/nix/nix.conf` を生成しないため、nix-command / flakes の有効・無効はホスト任せ（Determinate Nix を入れてあっても無効なホストは実在する）。恒久的に有効化したい場合は Determinate 公式の管理経路で行い、dotfiles / nix-darwin では宣言しない
  - 実行契約: bare な `nix` サブコマンドを呼ぶ側が用途単位で `--extra-experimental-features "nix-command flakes"` を明示する。`darwin-rebuild` は自前で有効化して呼ぶ生成物なので明示不要
  - CI 例外: `nix-check` workflow は installer action が有効化するため、workflow 内は bare のままでよい
  - 診断手順と背景は `nix/README.md` の「前提: experimental-features は用途単位で明示する」を参照
- **PC 名・ユーザー名のリポジトリ非格納**: `darwinConfigurations.default` で output 名を hostname フリーに固定し、`username = builtins.getEnv "USER"` で macOS ローカルアカウント名を実行時解決する。公開リポジトリに PC 名や個人アカウント名を晒さないための設計。`--impure` フラグが必須になる代償と引き換え (S15)
- **`homebrew.onActivation.cleanup = "none"`**: 全 role で何も削除しない。activation 中の `brew bundle --cleanup --zap` が出力なしの exit 1 を返して `darwin-rebuild switch` ごと落ちる事象が実機で発生したため、cleanup を activation から外して switch を通す方を選んでいる（`fd5df95`）。トレードオフは「宣言から外したパッケージ・手動 install したパッケージが自動削除されず残る」ことで、削除は手動 `brew uninstall` に委ねる (`nix/modules/darwin/homebrew.nix` のコメントと `nix/README.md` を参照)

## 棚卸 → triage → 翻訳ワークフロー (S10)

macOS の `defaults` 値を `setup/defaults.zsh` に翻訳するための人間 in-the-loop プロセス
（Tier 3 で `nix/modules/darwin/defaults.nix` から移行済み）:

1. `zsh nix/scripts/inventory.zsh` を実行 → `docs/inventory/<hostname>-<date>.md` 生成 (READ-ONLY)
2. 生成された Markdown を開き、各項目に `nix化 / 無視 / 検討` をマーク
3. triage 結果を `setup/defaults.zsh` に `defaults write` 行として翻訳
4. `bats setup/tests/defaults.bats` で検証 → 対象マシンで `zsh setup/defaults.zsh` を適用

triage で「無視」マークした項目は OS デフォルト値が PC 間で異なる可能性があるため、複数 PC で運用する場合は PC 別に再評価する必要がある。

## CI 検証 (`nix-check` workflow)

`.github/workflows/nix-check.yml` で PR と main への直接 push で以下を検証する:

- `nix flake check` (構文・型・依存解決)
- `USER=ciuser nix build .#darwinConfigurations.default.system --no-link --impure` (closure ビルド)

workflow 内が bare な `nix` なのは、`DeterminateSystems/nix-installer-action` が nix-command / flakes を有効化するため。ローカルで同じ検証を回すときはホスト任せになるので `--extra-experimental-features "nix-command flakes"` を明示する（「主要コマンド」節の形が対応する）。

`darwin-rebuild switch` の activation 自体は CI 範囲外 (環境差で消耗するため)。実機での `darwin-rebuild build` → `switch` で検証する方針。

# main への直接 push

- 専用の worktree で作業し、PR を介さず main へ直接 push してよい変更がある。対象は「1 commit = 完結した変更 + その場で実行した直接検証」に収まり、既存の設計・運用のレール内で、必須の検証が成功し、未解決の人間判断が無い通常変更に限る
- 次のいずれかに当たる場合は直接 push しない。変更を適切に分離するか、PR を作るか、質問へ戻す
  - 秘密情報・権限・課金・本番設定・migration・外部契約に触れる
  - 設計・受入条件が未確定、または作業の途中で変更された
  - 手本となる既存実装が無い新規アーキテクチャの導入
  - 複数コミットを要する変更
  - stack した作業
  - 人間判断が残る変更
- 「必須の検証」は変更種別に対応する既存のローカル検証を指す。新しいテスト基盤や CI は作らない
  - `setup/` / `herdr/` / `claude/hooks/` / `claude/settings.json`: 該当する既存テスト（`setup/tests/*.bats`・`herdr/plugins/*/tests/*.bats`・`claude/hooks/*.test.py`）
  - `nix/`: 「Nix 環境」の「主要コマンド」にある副作用なしビルド確認
- 「公開リポジトリでの参照ポリシー」に触れる変更（コミットメッセージ・散文・ドキュメント）は、非公開リポジトリ・非公開 issue への参照を含まないことを push 前に確認する
- 直接 push は最新の origin/main を base にして fast-forward だけで行う。force push はしない

# 公開リポジトリでの参照ポリシー

このリポジトリは公開されている。本文・コメント・ドキュメント・コミットメッセージのいずれにも、以下を含めないこと:

- 非公開リポジトリへの参照 (`owner/private-repo` 形式のリポジトリ名・パス・URL)
- 非公開 issue / チケットへの参照 (Linear の `TEAM-123` 形式の issue ID、非公開リポジトリの issue/PR 番号・URL、GitHub Project の内部 ID など)

理由: 公開リポジトリから非公開のプロジェクトや issue を参照すると、その存在や内部識別子が外部に漏れる。

守り方:

- スキルやドキュメントの実例は、架空・汎用のサービス名や ID で書く (実在の非公開プロジェクトを焼き込まない)
- 参照先・出力先のリポジトリはプレースホルダ (例: `{prototype-repo}`) で表し、実体は実行時にユーザーへ確認する
- 公開リポジトリ (このリポジトリ自身 `gotomts/dotfiles` や外部 OSS など) への参照は問題ない
- スキルやドキュメントを書き換える際は、旧成果物 (`references/` の取り残しなど) に非公開参照が残っていないか棚卸しすること

# AGENTS.md の自己更新

- リポジトリに新しいディレクトリやファイルを追加した場合、「リポジトリ構造」セクションを更新すること
- 新しい運用ルールが生じた場合、該当するセクションに追記するか、新しいセクションを作成すること
- 更新はユーザー承認後に行うこと
