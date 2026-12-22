#!/usr/bin/env bats
# setup/tests/claude-sync.bats

SETUP_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." && pwd)"
REPO_ROOT="$(cd "${SETUP_DIR}/.." && pwd)"

_install_git_clone_stub() {
    local bin_dir="${1}"
    mkdir -p "${bin_dir}"
    cat > "${bin_dir}/git" <<EOF
#!/bin/zsh
echo "\$*" >> "${GIT_LOG}"
if [[ "\$1" == "clone" ]]; then
    mkdir -p "\$3"
    exit 0
fi
exec /usr/bin/git "\$@"
EOF
    chmod +x "${bin_dir}/git"
}

_install_claude_stub() {
    local bin_dir="${1}"
    local installed_json="${2}"
    mkdir -p "${bin_dir}"
    cat > "${bin_dir}/claude" <<EOF
#!/bin/zsh
echo "\$*" >> "${CLAUDE_LOG}"
if [[ "\$1" == "plugin" && "\$2" == "list" ]]; then
    cat <<'JSON'
${installed_json}
JSON
    exit 0
fi
if [[ "\$1" == "plugin" && "\$2" == "marketplace" && "\$3" == "list" ]]; then
    echo '${MARKETPLACES_JSON:-[]}'
    exit 0
fi
if [[ "\$1" == "plugin" && "\$2" == "install" ]]; then
    exit 0
fi
exit 0
EOF
    chmod +x "${bin_dir}/claude"
}

setup() {
    STUB_BIN="${BATS_TEST_TMPDIR}/stub-bin"
    GIT_LOG="${BATS_TEST_TMPDIR}/git.log"
    CLAUDE_LOG="${BATS_TEST_TMPDIR}/claude.log"
    : > "${GIT_LOG}"
    : > "${CLAUDE_LOG}"
    export GIT_LOG CLAUDE_LOG
    export HOME="${BATS_TEST_TMPDIR}/home"
    mkdir -p "${HOME}/.claude"
    # claude-sync.zsh now calls util::ensure_homebrew_path, which hardcodes the
    # real /opt/homebrew and /usr/local paths unless overridden. Point it at
    # the stub dir so these tests never resolve this machine's real Homebrew
    # claude CLI (which exists here) instead of the stub.
    export HOMEBREW_PATH_PREFIX_OVERRIDE="${STUB_BIN}"
}

@test "zsh -n syntax check passes" {
    run zsh -n "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]
}

@test "skips skills repo clone when it already exists as a git worktree" {
    local skills_dir="${HOME}/ghq/github.com/gotomts/skills"
    mkdir -p "${skills_dir}"
    (cd "${skills_dir}" && /usr/bin/git init -q)
    _install_git_clone_stub "${STUB_BIN}"
    _install_claude_stub "${STUB_BIN}" '[]'

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^clone ' "${GIT_LOG}"
    [ "${status}" -eq 1 ]
}

@test "clones skills repo when absent" {
    _install_git_clone_stub "${STUB_BIN}"
    _install_claude_stub "${STUB_BIN}" '[]'

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run cat "${GIT_LOG}"
    [[ "${output}" == *"clone ssh://git@github.com/gotomts/skills.git ${HOME}/ghq/github.com/gotomts/skills"* ]]
}

@test "MCP merge creates ~/.claude.json and preserves unrelated existing keys" {
    _install_git_clone_stub "${STUB_BIN}"
    _install_claude_stub "${STUB_BIN}" '[]'
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    cat > "${HOME}/.claude.json" <<'JSON'
{
  "oauthAccount": { "id": "keep-me" },
  "mcpServers": { "custom-local": { "type": "stdio", "command": "custom" } }
}
JSON

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run jq -r '.oauthAccount.id' "${HOME}/.claude.json"
    [ "${output}" = "keep-me" ]

    run jq -r '.mcpServers["custom-local"].command' "${HOME}/.claude.json"
    [ "${output}" = "custom" ]

    run jq -r '.mcpServers.linear.url' "${HOME}/.claude.json"
    [ "${output}" = "https://mcp.linear.app/mcp" ]

    run jq -r '.mcpServers.sentry.url' "${HOME}/.claude.json"
    [ "${output}" = "https://mcp.sentry.dev/mcp" ]

    run jq -r '.mcpServers.sentry.type' "${HOME}/.claude.json"
    [ "${output}" = "http" ]
}

@test "MCP merge preserves Sentry OAuth/runtime keys across re-sync" {
    _install_git_clone_stub "${STUB_BIN}"
    _install_claude_stub "${STUB_BIN}" '[]'
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    # 初回 OAuth 済み状態を模す: Claude Code が実行時に足す想定の runtime key
    # (accessToken 等) が、宣言側 (type/url のみ) との add-only merge で
    # 消えないことを確認する。
    cat > "${HOME}/.claude.json" <<'JSON'
{
  "mcpServers": {
    "sentry": {
      "type": "http",
      "url": "https://mcp.sentry.dev/mcp",
      "oauth": { "accessToken": "runtime-token-do-not-clobber" }
    }
  }
}
JSON

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]
    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run jq -r '.mcpServers.sentry.oauth.accessToken' "${HOME}/.claude.json"
    [ "${output}" = "runtime-token-do-not-clobber" ]

    run jq -r '.mcpServers.sentry.url' "${HOME}/.claude.json"
    [ "${output}" = "https://mcp.sentry.dev/mcp" ]
}

@test "plugin sync installs only the plugins missing from claude plugin list" {
    _install_git_clone_stub "${STUB_BIN}"
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    cat > "${HOME}/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": {
    "superpowers@claude-plugins-official": true,
    "context7@claude-plugins-official": true
  }
}
JSON

    _install_claude_stub "${STUB_BIN}" '[{"id": "superpowers@claude-plugins-official"}]'

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^plugin install context7@claude-plugins-official$' "${CLAUDE_LOG}"
    [ "${status}" -eq 0 ]
    run grep -c '^plugin install superpowers@claude-plugins-official$' "${CLAUDE_LOG}"
    [ "${status}" -eq 1 ]
}

@test "plugin sync adds only declared github marketplaces that are not registered yet" {
    _install_git_clone_stub "${STUB_BIN}"
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    cat > "${HOME}/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": { "foo@foo": true },
  "extraKnownMarketplaces": {
    "foo": { "source": { "source": "github", "repo": "example/foo" } },
    "bar": { "source": { "source": "github", "repo": "example/bar" } }
  }
}
JSON

    MARKETPLACES_JSON='[{"name": "bar"}]' _install_claude_stub "${STUB_BIN}" '[]'

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^plugin marketplace add example/foo$' "${CLAUDE_LOG}"
    [ "${status}" -eq 0 ]
    run grep -c '^plugin marketplace add example/bar$' "${CLAUDE_LOG}"
    [ "${status}" -eq 1 ]
    # marketplace を先に登録してから plugin を入れる
    run awk '/^plugin marketplace add example\/foo$/{a=NR} /^plugin install foo@foo$/{i=NR} END{exit !(a && i && a < i)}' "${CLAUDE_LOG}"
    [ "${status}" -eq 0 ]
}

# ref を宣言した marketplace は `<repo>#<ref>` で add する (Claude Code の公式な pin 形式)。
# list に無いものだけを add するので、宣言と違う ref で登録済みの marketplace (list からは
# 見えなくなる) も、同じ経路で宣言どおりの ref へ登録し直される。ref の無い宣言は従来どおり。
@test "plugin sync pins a marketplace that declares a ref, and leaves ref-less ones as before" {
    _install_git_clone_stub "${STUB_BIN}"
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    cat > "${HOME}/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": { "foo@foo": true, "baz@baz": true },
  "extraKnownMarketplaces": {
    "foo": { "source": { "source": "github", "repo": "example/foo", "ref": "0123456789abcdef0123456789abcdef01234567" } },
    "baz": { "source": { "source": "github", "repo": "example/baz" } }
  }
}
JSON

    MARKETPLACES_JSON='[]' _install_claude_stub "${STUB_BIN}" '[]'

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^plugin marketplace add example/foo#0123456789abcdef0123456789abcdef01234567$' "${CLAUDE_LOG}"
    [ "${output}" -eq 1 ]
    run grep -c '^plugin marketplace add example/baz$' "${CLAUDE_LOG}"
    [ "${output}" -eq 1 ]
}

@test "plugin sync finds claude via util::ensure_homebrew_path even when the ambient PATH excludes it (models /etc/zshenv clobbering the delegated PATH, real-machine incident 2026-08-23)" {
    # Real incident: nix-darwin's system-wide /etc/zshenv unconditionally
    # overwrites PATH on every zsh startup with a fixed list that excludes
    # Homebrew's bin dirs, before this script's own code (or whatever PATH
    # migrate.zsh's delegation passed in) ever gets a say. claude-sync.zsh
    # originally had no defense against this (unlike languages.zsh, fixed
    # earlier), so its `command -v claude` silently failed and the fail-open
    # design (exit 0 always) let it report manifest "success" while plugin
    # sync never ran. Model that here with a PATH that deliberately excludes
    # the claude stub entirely; only util::ensure_homebrew_path's override
    # should be able to find it.
    _install_git_clone_stub "${STUB_BIN}"
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)

    cat > "${HOME}/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": {
    "context7@claude-plugins-official": true
  }
}
JSON

    _install_claude_stub "${STUB_BIN}" '[]'

    HOMEBREW_PATH_PREFIX_OVERRIDE="${STUB_BIN}" PATH="/usr/bin:/bin" \
        run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^plugin install context7@claude-plugins-official$' "${CLAUDE_LOG}"
    [ "${status}" -eq 0 ]
}

@test "plugin sync is skipped (exit 0) when settings.json is absent" {
    _install_git_clone_stub "${STUB_BIN}"
    _install_claude_stub "${STUB_BIN}" '[]'
    mkdir -p "${HOME}/ghq/github.com/gotomts/skills"
    (cd "${HOME}/ghq/github.com/gotomts/skills" && /usr/bin/git init -q)
    rm -f "${HOME}/.claude/settings.json"

    PATH="${STUB_BIN}:${PATH}" run zsh "${SETUP_DIR}/claude-sync.zsh"
    [ "${status}" -eq 0 ]

    run grep -c '^plugin install' "${CLAUDE_LOG}"
    [ "${status}" -eq 1 ]
}

# skill 更新処理の退避物だけを ignore し、通常の skill 追加は status に出す。
@test "only claude/skills/.trash/ is gitignored among skill paths" {
    run git -C "${REPO_ROOT}" check-ignore -q --no-index "claude/skills/.trash/1-abc/SKILL.md"
    [ "${status}" -eq 0 ]
    run git -C "${REPO_ROOT}" check-ignore -q --no-index "claude/skills/new-skill/SKILL.md"
    [ "${status}" -eq 1 ]
}
