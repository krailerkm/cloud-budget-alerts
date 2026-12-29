#!/usr/bin/env bash
# =============================================================================
# Google Cloud cost alerts by email
#
# Run in Google Cloud Shell. Running it again updates the same budget.
#
#   bash deploy.sh --email you@example.com --monthly 100
#   bash deploy.sh --delete
#
# Every run applies the full configuration: an option you leave out goes back
# to its default. Cost: free. Uses only Cloud Billing budgets and one email
# notification channel. No service account, key, build or storage is created.
# =============================================================================
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: bash deploy.sh --email ADDRESS [options]

  --email ADDRESS   Who gets the alerts (required)
  --monthly AMOUNT  Monthly limit in the billing account currency, whole number.
                    0 = alert on any spend (default: 0)
  --warn1 PERCENT   Early warning, percent of the monthly limit. 0 = off (default: 50)
  --warn2 PERCENT   Second early warning. 0 = off (default: 80)
  --project ID      Project that holds the email channel (default: the current one)
  --billing-account ID
                    Billing account to watch (default: the one linked to the project)
  --delete          Remove everything this script created
  --help            Show this help
HELP
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

# ----- Settings --------------------------------------------------------------
EMAIL=""
MONTHLY=0
WARN1=50
WARN2=80
DELETE=false
PROJECT=""
BILLING=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --delete) DELETE=true; shift; continue ;;
    --help | -h) usage; exit 0 ;;
  esac
  [[ $# -ge 2 ]] || die "Missing value for $1. Run with --help."
  case "$1" in
    --email) EMAIL=$2 ;;
    --monthly) MONTHLY=$2 ;;
    --warn1) WARN1=$2 ;;
    --warn2) WARN2=$2 ;;
    --project) PROJECT=$2 ;;
    --billing-account) BILLING=$2 ;;
    *) die "Unknown option $1. Run with --help." ;;
  esac
  shift 2
done

# ----- Check the input before touching the cloud -----------------------------
if [[ $DELETE == false ]]; then
  [[ -n $EMAIL ]] || { usage >&2; exit 1; }
  [[ $EMAIL =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$ ]] ||
    die "--email must be one valid address."
  [[ $EMAIL != you@example.com ]] || die "Replace you@example.com with your own address."
  [[ $MONTHLY =~ ^(0|[1-9][0-9]{0,5})$ ]] || die "--monthly must be a whole number from 0 to 999999."
  for percent in "$WARN1" "$WARN2"; do
    [[ $percent =~ ^(0|[1-9][0-9]?)$ ]] || die "--warn1 and --warn2 must be whole numbers from 0 to 99."
  done
  # The same warning twice is not useful, so the second one is turned off.
  if [[ $WARN1 == "$WARN2" ]]; then WARN2=0; fi
fi

NAME="budget-alerts-monthly"

# Every credit type except PROMOTION, so that promotional credits (such as the
# free trial) do not hide spending. FREE_TIER must stay in this list, otherwise
# usage inside the free tier would raise an alert.
CREDIT_TYPES="COMMITTED_USAGE_DISCOUNT,COMMITTED_USAGE_DISCOUNT_DOLLAR_BASE,DISCOUNT,FEE_UTILIZATION_OFFSET,FREE_TIER,RESELLER_MARGIN,SUBSCRIPTION_BENEFIT,SUSTAINED_USAGE_DISCOUNT"

# ----- Find the project and billing account ----------------------------------
[[ -n $PROJECT ]] || PROJECT=$(gcloud config get-value project 2>/dev/null)
[[ -n $PROJECT && $PROJECT != "(unset)" ]] || die "No project selected. Add --project PROJECT_ID."

echo "Google Cloud project: $PROJECT"
echo "Enabling the APIs (free, can take a minute)..."
gcloud services enable --project="$PROJECT" \
  cloudbilling.googleapis.com billingbudgets.googleapis.com monitoring.googleapis.com

if [[ -z $BILLING ]]; then
  BILLING=$(gcloud billing projects describe "$PROJECT" --format="value(billingAccountName)")
fi
BILLING=${BILLING#billingAccounts/}
[[ $BILLING =~ ^[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}$ ]] ||
  die "No billing account found for this project. Add --billing-account XXXXXX-XXXXXX-XXXXXX."
echo "Billing account: $BILLING"

# Prints the full name of our budget, or nothing when it does not exist yet.
budgets=$(gcloud billing budgets list --billing-account="$BILLING" --billing-project="$PROJECT" \
  --format="value(name,displayName)")
budget=$(awk -F'\t' -v name="$NAME" '$2 == name && !found { print $1; found = 1 }' <<<"$budgets")

# Same for the email channels made by this script.
channels=$(gcloud beta monitoring channels list --project="$PROJECT" \
  --format="value(name,displayName,labels.email_address)")

# ----- Delete ----------------------------------------------------------------
if [[ $DELETE == true ]]; then
  if [[ -n $budget ]]; then
    gcloud billing budgets delete "$budget" --billing-project="$PROJECT" --quiet
  fi
  while read -r old; do
    [[ -z $old ]] || gcloud beta monitoring channels delete "$old" --project="$PROJECT" --quiet
  done < <(awk -F'\t' -v name="$NAME" '$2 == name { print $1 }' <<<"$channels")
  echo "Deleted."
  exit 0
fi

# ----- Email channel ---------------------------------------------------------
channel=$(awk -F'\t' -v name="$NAME" -v email="$EMAIL" \
  '$2 == name && $3 == email && !found { print $1; found = 1 }' <<<"$channels")
if [[ -z $channel ]]; then
  channel=$(gcloud beta monitoring channels create --project="$PROJECT" \
    --display-name="$NAME" --type=email --channel-labels="email_address=$EMAIL" \
    --format="value(name)")
fi

# ----- Budget ----------------------------------------------------------------
# Zero-spend mode (limit = 0): the budget is 1 and alerts at 1 percent, so it
# fires at 0.01. Otherwise it alerts at 100 percent of the limit.
if [[ $MONTHLY == 0 ]]; then
  amount=1
  rules=("percent=0.01,basis=current-spend" "percent=0.01,basis=forecasted-spend")
else
  amount=$MONTHLY
  rules=("percent=1.0,basis=current-spend" "percent=1.0,basis=forecasted-spend")
  for percent in "$WARN1" "$WARN2"; do
    if [[ $percent != 0 ]]; then
      rules+=("percent=$(printf '0.%02d' "$percent"),basis=current-spend")
    fi
  done
fi

# No currency is given, so the billing account currency is used.
settings=(
  --billing-project="$PROJECT"
  --display-name="$NAME"
  --budget-amount="$amount"
  --calendar-period=month
  --credit-types-treatment=include-specified-credits
  --filter-credit-types="$CREDIT_TYPES"
  --notifications-rule-monitoring-notification-channels="$channel"
  # Without this, billing administrators would get every alert twice.
  --disable-default-iam-recipients
)

if [[ -z $budget ]]; then
  gcloud billing budgets create --billing-account="$BILLING" "${settings[@]}" \
    "${rules[@]/#/--threshold-rule=}"
else
  gcloud billing budgets update "$budget" "${settings[@]}" \
    --clear-threshold-rules "${rules[@]/#/--add-threshold-rule=}"
fi

echo
echo "Done. Monthly limit: $MONTHLY (billing account currency). Alerts to: $EMAIL"
