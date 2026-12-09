# pstack model configuration

pstack (Claude Code 版、`pstack@pstack-claude`) の user sheet。`setup/link.zsh` が `~/.claude/pstack-models.md` へ symlink し、plugin の SessionStart hook がここを読む。

`session hook: off` で、hook が poteto-mode の routing 指示を起動・再開・clear・compact のたびに注入するのを止める。Issue 選択・review・PR・merge は Hermes が持つので、pstack の playbook は Hermes の実装 brief が名指ししたときだけ使う。

role ごとの model 行は置かない (各 skill の既定値を使う)。model 行を足すなら、`~/.claude/CLAUDE.md` から `@` で読み込ませる配線も要る (setup-pstack skill の「Wire it in」)。

session hook: off
