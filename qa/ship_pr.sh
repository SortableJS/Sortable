#!/usr/bin/env bash
# Sube rama, abre PR contra la rama por defecto y la fusiona tras CI; verifica MERGED o auto-merge en cola (<=10 líneas).
set -euo pipefail
branch="$(git branch --show-current)"
base=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || echo main)
[ "$branch" != "$base" ] || { echo "Usa una rama distinta de $base" >&2; exit 1; }
git push -u origin "$branch"
gh pr create --fill --base "$base" 2>/dev/null || true
for i in $(seq 40); do [ "$(gh pr checks "$branch" 2>/dev/null | wc -l)" -gt 0 ] && break; sleep 15; done
gh pr merge "$branch" --auto --squash --delete-branch || { gh pr checks "$branch" --watch --interval 20 && gh pr merge "$branch" --squash --delete-branch; }
estado=$(gh pr view "$branch" --json state,autoMergeRequest -q 'if .state=="MERGED" or .autoMergeRequest!=null then "OK" else "FAIL" end'); [ "$estado" = "OK" ] || { echo "ship_pr: PR no fusionada ni en auto-merge; revisar manualmente" >&2; exit 1; }
