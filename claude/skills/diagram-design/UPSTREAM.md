# 出所

このディレクトリは外部由来 (vendor) skill で、中身は上流のまま編集しない。

- upstream: https://github.com/cathrynlavery/diagram-design
- path: `skills/diagram-design/`（上流の `npx skills add` が入れる skill 本体と同じ範囲）
- commit: `95425ddeaa260935288e498ac36f1a8a7cbd90e6`
- skill version: 2.6（`SKILL.md` の `metadata.version`）
- license: MIT（上流 root の `LICENSE` をこのディレクトリへ同梱）

dotfiles 側で足したのは `LICENSE` とこの `UPSTREAM.md` だけ。更新は上流の新しい commit の
`skills/diagram-design/` で丸ごと置き換え、上の commit を書き換える。

`references/style-guide.md` は Tier 1 の symlink 越しにこの作業ツリーへ書き込まれる。
ブランドの調整は上流の profile（`~/.diagram-design/profiles/`）と project の `.diagram-design`
marker で行い、vendor 側の差分は commit しない。
