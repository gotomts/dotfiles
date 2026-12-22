#!/usr/bin/env bats
# setup/tests/claude-settings.bats
#
# claude/settings.json は Claude Code のハーネス設定 SSOT。ここで検証するのは
# 「事故防止のレールが宣言から落ちていないこと」であって、境界の強度ではない
# （deny は文字列マッチであり、境界ではない。docs 3 章を参照）。

REPO_ROOT="$(cd "$(dirname "${BATS_TEST_FILENAME}")/../.." && pwd)"
SETTINGS="${REPO_ROOT}/claude/settings.json"

@test "settings.json is valid JSON" {
    run jq -e . "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

@test "secret-handling commands stay on the deny list" {
    for rule in 'Bash(op *)' 'Bash(sops *)' 'Bash(security find-generic-password *)'; do
        run jq -e --arg r "${rule}" '.permissions.deny | index($r)' "${SETTINGS}"
        [ "${status}" -eq 0 ]
    done
}

# opsa-infra は wrapper 名が op / security と別なので、deny の文字列マッチに掛からない。
# Claude Code の deny は Bash ツールに渡すコマンド文字列を見るだけで、スクリプトが内部で
# 起動する子プロセス（この wrapper が呼ぶ security / op）までは辿らない。
@test "no deny rule matches the opsa-infra entry point" {
    # `Bash(op *)` は「op<空白>」で始まるコマンドに掛かる glob なので、末尾の `*` だけを
    # 落として空白を残した接頭辞で判定する（空白まで落とすと opsa-infra が op に誤ヒットする）。
    run jq -e '[.permissions.deny[] | select(startswith("Bash("))]
               | map(sub("^Bash\\("; "") | sub("\\)$"; "") | sub("\\*$"; ""))
               | map(select(. as $p | "opsa-infra run -- terraform plan" | startswith($p)))
               | length == 0' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# RTK の Bash hook は追跡済みのこのファイルに直接宣言する（`rtk init -g` を実機で走らせると
# Tier 1 の symlink 越しにリポジトリ側を書き換えてしまう）。ここで守りたいのは 2 点だけ:
# 宣言が落ちていないことと、破壊的コマンドブロックより後ろに居ること。
@test "the RTK Bash hook stays declared, after the destructive-command guard" {
    run jq -e '
        [.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[].command]
        | (map(test("destructive-command-guard")) | index(true)) as $guard
        | (map(test("rtk hook claude")) | index(true)) as $rtk
        | $guard != null and $rtk != null and $guard < $rtk
    ' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# rtk 不在の PC（新規 Mac の Tier 1 直後、darwin-rebuild switch 前）でも Bash が通らないと
# 環境構築が進まない。hook 自身が素通りする作りであることを宣言側で固定する。
@test "the RTK Bash hook fails open when rtk is not installed" {
    run jq -e '
        [.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[].command]
        | map(select(test("rtk hook claude")))
        | all(test("command -v rtk"))
    ' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# Context Mode は claude-plugins-official 外なので、marketplace の宣言が無いと
# setup/claude-sync.zsh の `claude plugin install` が解決先を持たない。
@test "context-mode is enabled together with the marketplace it resolves through" {
    run jq -e '.enabledPlugins["context-mode@context-mode"] == true
               and .extraKnownMarketplaces["context-mode"].source.repo == "mksglu/context-mode"' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# pstack (Claude Code 版) も claude-plugins-official 外。SessionStart routing を止める宣言は
# settings.json ではなく pstack 公式の sheet (claude/pstack-models.md) 側にある (link.bats で検証)。
# SessionStart hook を持つので、marketplace は hook を確認した commit へ固定する。plugin の source は
# marketplace 内の相対パスなので、marketplace の ref が plugin の中身まで固定する。
# 固定値を動かすときは hook を確かめ直してからここも一緒に変える。
PSTACK_CLAUDE_REF='5613ca3276880e31a193fc10a899072f808968da'

@test "pstack is enabled together with the marketplace it resolves through, pinned to the reviewed commit" {
    run jq -e --arg ref "${PSTACK_CLAUDE_REF}" '.enabledPlugins["pstack@pstack-claude"] == true
               and .extraKnownMarketplaces["pstack-claude"].source == {
                   source: "github", repo: "michael-denyer/pstack-claude", ref: $ref }' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# Visual Explainer と HyperFrames も claude-plugins-official 外。どちらも上流 README の
# Claude Code 公式経路 (marketplace add → plugin install) で入れ、marketplace を中身を確認した
# commit へ固定する (pstack と同じ理由: marketplace の ref が plugin の中身まで固定する)。
# key は上流 marketplace.json の name と一致させる (不一致だと claude-sync が毎回 add し直す)。
VISUAL_EXPLAINER_REF='916b21212eac7ed002d00ef5dd12695099775521'
HYPERFRAMES_REF='c5637d3ddb69e96bb6b39b7c9117d4589910ab80'

@test "visual-explainer is enabled through its marketplace, pinned to the reviewed commit" {
    run jq -e --arg ref "${VISUAL_EXPLAINER_REF}" '.enabledPlugins["visual-explainer@visual-explainer-marketplace"] == true
               and .extraKnownMarketplaces["visual-explainer-marketplace"].source == {
                   source: "github", repo: "nicobailon/visual-explainer", ref: $ref }' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

@test "hyperframes is enabled through its marketplace, pinned to the reviewed commit" {
    run jq -e --arg ref "${HYPERFRAMES_REF}" '.enabledPlugins["hyperframes@hyperframes"] == true
               and .extraKnownMarketplaces["hyperframes"].source == {
                   source: "github", repo: "heygen-com/hyperframes", ref: $ref }' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# enabledPlugins の <plugin>@<marketplace> は、その marketplace が宣言されて初めて解決できる。
# context-mode 追加で踏みかけた穴なので、宣言全体に対する不変条件として残す。
@test "every enabled plugin resolves to a declared marketplace" {
    run jq -e '(.extraKnownMarketplaces | keys) as $known
               | .enabledPlugins | keys
               | map(split("@")[1])
               | all(. as $m | $known | index($m) != null)' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# Orca の Claude status hook は Orca 自身が `~/.claude/settings.json` に merge する生成物で、
# 中身は `orca agent hooks on` の出力をそのまま追跡している。Orca は起動のたびに
# 「既存の managed entry を外して各 event の末尾へ付け直し、JSON.stringify(cfg, null, 2) + "\n"
# で直列化した結果が現ファイルと同じなら書かない」という再 install を走らせる。
# 以下の 3 件は、その再 install が no-op になる（= source checkout を dirty にしない）形を守る。
ORCA_MANAGED='agent-hooks/claude-hook'

# 手で整形すると Orca の直列化と食い違い、Orca 起動のたびに書き戻しが起きる。
@test "settings.json keeps the canonical 2-space JSON form Orca serializes" {
    run bash -c "jq . '${SETTINGS}' | cmp -s - '${SETTINGS}'"
    [ "${status}" -eq 0 ]
}

# Orca は managed entry を各 event 配列の末尾へ付け直す。手書き hook を後ろに足すと順序が
# 変わって書き戻しが起きるので、手書き hook は managed entry より前に置く。
@test "Orca managed hook entries sit last in every event they appear in" {
    run jq -e --arg m "${ORCA_MANAGED}" '
        [.hooks | to_entries[] | .value
         | select(any(.[]; any(.hooks[]?; .command | contains($m))))
         | (last | any(.hooks[]?; .command | contains($m)))
           and (.[:-1] | all(all(.hooks[]?; .command | contains($m) | not)))]
        | length > 0 and all
    ' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# command は ${HOME} 相対の Orca 所有スクリプトを呼ぶ。Orca 未導入の PC ではスクリプトが無いので
# stdin を読み捨てる fallback に倒れる（公開リポなので絶対パスも持たない）。Orca は event ごとに
# 別世代の command を出すことがある（1.4.224 は PostCompact だけ短い形）ため、世代の一致は求めない。
@test "Orca managed hook commands are HOME-relative and fail open" {
    run jq -e --arg m "${ORCA_MANAGED}" '
        [.hooks[][] | .hooks[]? | .command | select(contains($m))] | unique
        | length > 0
          and all(contains("\"${HOME-}/.orca/agent-hooks/claude-hook.sh\""))
          and all(contains("command -p cat"))
          and all(test("/Users/|/home/") | not)
    ' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}
