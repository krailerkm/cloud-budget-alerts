#!/usr/bin/env bash
# =============================================================================
# Copies the AWS and Azure templates into their deploy.sh, so that deploy.sh
# can run on its own. Run this after editing a template.
#
#   bash tools/sync-templates.sh           update deploy.sh
#   bash tools/sync-templates.sh --check   only check, used by GitHub Actions
# =============================================================================
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

sync_template() {
  local script=$1 template=$2 mode=$3 result
  # Replaces everything between the two TEMPLATE_EOF lines with the template.
  result=$(awk -v file="$template" '
    /<<.TEMPLATE_EOF.$/ { print; while ((getline line < file) > 0) print line; skip = 1; next }
    /^TEMPLATE_EOF$/    { skip = 0 }
    !skip               { print }
  ' "$script")

  if [[ $result == "$(cat "$script")" ]]; then
    echo "OK       $script"
  elif [[ $mode == --check ]]; then
    echo "OUTDATED $script - run: bash tools/sync-templates.sh" >&2
    return 1
  else
    printf '%s\n' "$result" >"$script"
    echo "UPDATED  $script"
  fi
}

sync_template aws/deploy.sh aws/budget-alerts.yaml "${1:-}"
sync_template azure/deploy.sh azure/azuredeploy.json "${1:-}"
