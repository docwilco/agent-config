#!/usr/bin/env bash
# Put this repo's configuration on a machine (ADR 0002): every skill under
# skills/ is symlinked into ~/.claude/skills, so a `git pull` keeps them
# current; the global file is reached through ~/.claude/CLAUDE.md, a real
# file of two lines whose @ line imports it (a symlinked CLAUDE.md is
# documented as skipped in one session kind, the import form is the
# documented one); and the marketplace plugins the skills lean on are
# installed. Re-run after adding or renaming a skill. It never overwrites
# a file it did not write: a ~/.claude/CLAUDE.md of the operator's own is
# reported, with the line to add, and left alone.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
claude_dir="$HOME/.claude"
dest="$claude_dir/skills"
mkdir -p "$dest"

# Skills: one symlink per skills/<name>/SKILL.md.
for skill_md in "$repo"/skills/*/SKILL.md; do
  src="$(dirname "$skill_md")"
  name="$(basename "$src")"
  target="$dest/$name"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "error: $target exists and is not a symlink; move it aside first" >&2
    exit 1
  fi
  ln -sfn "$src" "$target"
  echo "linked $target -> $src"
done

# A link left behind by a skill that was renamed or removed, or by this
# repo at a path it no longer lives at: dangling, and shaped like a skill
# link (its target ends in skills/<its own name>).
for link in "$dest"/*; do
  [ -L "$link" ] && [ ! -e "$link" ] || continue
  case "$(readlink "$link")" in
    */skills/"$(basename "$link")") rm "$link"; echo "removed stale $link" ;;
  esac
done

# The import line. The first line marks the file as this script's, so a
# re-run can rewrite it and a file the operator wrote is never touched; a
# symlink there is the operator's too (a write would go through it). The
# path is spelled from $HOME when the repo is under it, so the file reads
# the same on every machine; a moved repo needs a re-run either way.
marker='<!-- written by agent-config/scripts/install.sh; edit global/AGENTS.md in the repo instead -->'
case "$repo" in
  "$HOME"/*) import="@~${repo#"$HOME"}/global/AGENTS.md" ;;
  *) import="@$repo/global/AGENTS.md" ;;
esac
global="$claude_dir/CLAUDE.md"
if [ -L "$global" ]; then
  echo "left $global alone: it is a symlink, not this script's. To use the global file, point it at a file holding:" >&2
  echo "    $import" >&2
elif [ ! -e "$global" ] || [ "$(head -n 1 "$global" 2>/dev/null)" = "$marker" ]; then
  printf '%s\n%s\n' "$marker" "$import" > "$global"
  echo "wrote $global -> $import"
else
  echo "left $global alone: it is not this script's. To use the global file, add this line to it:" >&2
  echo "    $import" >&2
fi

# The prompt hooks (ADR 0008, ADR 0009, ADR 0010): one UserPromptSubmit entry each in
# ~/.claude/settings.json, running a skill's hook script through its skill
# link: frontier-coordinator's for /implement-spec, implement-coordinator's for
# /implement, mega-grill's for /triage. A fourth runs global/question-hook.sh
# from this repo: on a prompt that ends in a question mark it repeats the
# global file's rule for a question.
# The entries are this script's, found by the scripts' names: a re-run drops
# them, adds back each one whose script exists, and leaves every other setting
# and hook as it was (jq does re-indent the file). The new file is written
# beside the real one and moved over it, so a symlinked settings.json keeps
# its link and a kill leaves the old file whole. A settings.json jq cannot
# read is reported and left alone.
settings="$claude_dir/settings.json"
hook_cmds=("$dest/frontier-coordinator/implement-spec-hook.sh" "$dest/implement-coordinator/implement-hook.sh" "$dest/mega-grill/triage-hook.sh" "$repo/global/question-hook.sh")
if ! command -v jq >/dev/null; then
  echo "jq is not on PATH; add these UserPromptSubmit hooks to $settings by hand: ${hook_cmds[*]}" >&2
else
  [ -s "$settings" ] || echo '{}' > "$settings"
  real="$(readlink -f "$settings")"
  if ! jq empty "$real" 2>/dev/null; then
    echo "left $settings alone: jq cannot read it. Add these UserPromptSubmit hooks by hand: ${hook_cmds[*]}" >&2
  else
    names=() present=()
    for cmd in "${hook_cmds[@]}"; do
      names+=("/$(basename "$cmd")")
      [ -x "$cmd" ] && present+=("$cmd")
    done
    tmp="$(mktemp "$real.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    jq --argjson names "$(printf '%s\n' "${names[@]}" | jq -R . | jq -s .)" \
       --argjson add "$(printf '%s\n' "${present[@]+"${present[@]}"}" | jq -R 'select(length > 0)' | jq -s .)" '
      .hooks.UserPromptSubmit = (
        [(.hooks.UserPromptSubmit // [])[]
          | .hooks |= map(select((.command // "") as $c | any($names[]; . as $n | $c | endswith($n)) | not))
          | select(.hooks | length > 0)]
        + [$add[] | {hooks: [{type: "command", command: .}]}])
    ' "$real" > "$tmp"
    if [ -s "$tmp" ]; then
      chmod --reference="$real" "$tmp"
      mv "$tmp" "$real"
      for cmd in "${hook_cmds[@]}"; do
        if [ -x "$cmd" ]; then echo "hooked $cmd into $settings"; else echo "no prompt hook for $cmd in $settings: the script is gone"; fi
      done
    else
      echo "left $settings alone: jq wrote nothing" >&2
    fi
  fi
fi

# Plugins, from their marketplaces; `claude plugin install` is idempotent.
if command -v claude >/dev/null; then
  for plugin in mattpocock-skills@claude-plugins-official rust-analyzer-lsp@claude-plugins-official; do
    claude plugin install "$plugin"
  done
else
  echo "claude is not on PATH; install the plugins once it is:" >&2
  echo "    claude plugin install mattpocock-skills@claude-plugins-official rust-analyzer-lsp@claude-plugins-official" >&2
fi
