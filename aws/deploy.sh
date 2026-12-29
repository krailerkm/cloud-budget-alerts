#!/usr/bin/env bash
# =============================================================================
# AWS cost alerts by email
#
# Run in AWS CloudShell. Running it again updates the same budget.
#
#   bash deploy.sh --email you@example.com --daily 5 --monthly 100
#   bash deploy.sh --delete
#
# Every run applies the full configuration: an option you leave out goes back
# to its default. Cost: free. Uses only AWS Budgets alerts and CloudFormation.
# =============================================================================
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: bash deploy.sh --email ADDRESS [options]

  --email ADDRESS   Who gets the alerts (required)
  --daily USD       Daily limit. 0 = alert on any spend (default: 0)
  --monthly USD     Monthly limit. 0 = alert on any spend (default: 0)
  --warn1 PERCENT   Early warning, percent of the monthly limit. 0 = off (default: 50)
  --warn2 PERCENT   Second early warning. 0 = off (default: 80)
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
DAILY=0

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
    --daily) DAILY=$2 ;;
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
  for limit in "$DAILY" "$MONTHLY"; do
    [[ $limit =~ ^(0|0\.(0[1-9]|[1-9][0-9]?)|[1-9][0-9]{0,5}(\.[0-9]{1,2})?)$ ]] ||
      die "--daily and --monthly must be 0, or 0.01 to 999999.99."
  done
  for percent in "$WARN1" "$WARN2"; do
    [[ $percent =~ ^(0|[1-9][0-9]?)$ ]] || die "--warn1 and --warn2 must be whole numbers from 0 to 99."
  done
  # The same warning twice is not useful, so the second one is turned off.
  if [[ $WARN1 == "$WARN2" ]]; then WARN2=0; fi
fi

STACK="budget-alerts"
REGION="us-east-1"

ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
echo "AWS account: $ACCOUNT"

# ----- Delete ----------------------------------------------------------------
if [[ $DELETE == true ]]; then
  aws cloudformation delete-stack --region "$REGION" --stack-name "$STACK"
  aws cloudformation wait stack-delete-complete --region "$REGION" --stack-name "$STACK"
  echo "Deleted."
  exit 0
fi

# ----- Create or update ------------------------------------------------------
# The template is a copy of budget-alerts.yaml, so this script works on its own.
# Do not edit it here: change budget-alerts.yaml, then run tools/sync-templates.sh.
workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
TEMPLATE="$workdir/budget-alerts.yaml"
cat >"$TEMPLATE" <<'TEMPLATE_EOF'
AWSTemplateFormatVersion: "2010-09-09"

# =============================================================================
# AWS cost alerts by email
#
# Creates two AWS Budgets for the whole account:
#   * Daily   - actual cost
#   * Monthly - actual cost, forecasted cost and two early warnings
#
# A limit of 0 means "alert on any spend". See README.md in this folder for deployment steps.
#
# Security notes
#   * Creates no IAM roles, policies, access keys, SNS topics or public endpoints.
#   * Holds no secrets. The email address is a parameter; do not commit a real one.
#   * Alerts only. It never stops or deletes resources, and does not cap the bill.
# =============================================================================
Description: >-
  Daily and monthly AWS cost alerts by email. A limit of 0 alerts on any spend.
  Alert only - does not stop resources.

# -----------------------------------------------------------------------------
# Metadata: controls how the parameters are grouped and labelled in the console
# -----------------------------------------------------------------------------
Metadata:
  AWS::CloudFormation::Interface:
    ParameterGroups:
      - Label:
          default: "1. Who gets the alerts (required)"
        Parameters:
          - AlertEmail
      - Label:
          default: "2. Cost limits in USD (0 = alert on any spend)"
        Parameters:
          - DailyLimitUSD
          - MonthlyLimitUSD
      - Label:
          default: "3. Early warnings, percent of the monthly limit (0 = off)"
        Parameters:
          - WarnPercent1
          - WarnPercent2
      - Label:
          default: "4. Advanced"
        Parameters:
          - IncludeCredits
    ParameterLabels:
      AlertEmail:
        default: Alert email
      DailyLimitUSD:
        default: Daily limit (USD)
      MonthlyLimitUSD:
        default: Monthly limit (USD)
      WarnPercent1:
        default: First warning (%)
      WarnPercent2:
        default: Second warning (%)
      IncludeCredits:
        default: Subtract AWS credits from cost?

# -----------------------------------------------------------------------------
# Parameters: every input has a default and only accepts valid values.
#
# The numbers are typed as String so that AllowedPattern can reject input such
# as "$5", "1,000" or "0.0" before anything is created.
# -----------------------------------------------------------------------------
Parameters:
  AlertEmail:
    Type: String
    # Placeholder on purpose: the rule below blocks deployment until it is changed.
    Default: you@example.com
    Description: REQUIRED - replace with the email address that receives the alerts.
    MaxLength: 254
    AllowedPattern: '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$'
    ConstraintDescription: Must be one valid email address, for example name@company.com.

  DailyLimitUSD:
    Type: String
    Default: "0"
    Description: Alert when one day costs more than this. 0 = alert on any spend. Example - 5
    AllowedPattern: '^(0|0\.(0[1-9]|[1-9][0-9]?)|[1-9][0-9]{0,5}(\.[0-9]{1,2})?)$'
    ConstraintDescription: Must be 0, or 0.01 to 999999.99. Digits only, no currency sign or comma.

  MonthlyLimitUSD:
    Type: String
    Default: "0"
    Description: Alert when the month costs, or is forecast to cost, more than this. 0 = alert on any spend. Example - 100
    AllowedPattern: '^(0|0\.(0[1-9]|[1-9][0-9]?)|[1-9][0-9]{0,5}(\.[0-9]{1,2})?)$'
    ConstraintDescription: Must be 0, or 0.01 to 999999.99. Digits only, no currency sign or comma.

  WarnPercent1:
    Type: String
    Default: "50"
    Description: Warn when actual cost passes this percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0.
    AllowedPattern: '^(0|[1-9][0-9]?)$'
    ConstraintDescription: Must be a whole number from 0 to 99, without a percent sign.

  WarnPercent2:
    Type: String
    Default: "80"
    Description: Warn when actual cost passes this percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0.
    AllowedPattern: '^(0|[1-9][0-9]?)$'
    ConstraintDescription: Must be a whole number from 0 to 99, without a percent sign.

  IncludeCredits:
    Type: String
    Default: "false"
    Description: Keep false to see real usage. With true, credits lower the cost and can hide spending until they run out.
    AllowedValues: ["true", "false"]

# -----------------------------------------------------------------------------
# Rules: checks across parameters, run before any resource is created
# -----------------------------------------------------------------------------
Rules:
  EmailMustBeChanged:
    Assertions:
      - Assert: !Not [!Equals [!Ref AlertEmail, you@example.com]]
        AssertDescription: Replace AlertEmail with your own email address.

  # AWS rejects two identical notifications on the same budget.
  WarningsMustDiffer:
    Assertions:
      - Assert: !Or
          - !Equals [!Ref WarnPercent1, "0"]
          - !Not [!Equals [!Ref WarnPercent1, !Ref WarnPercent2]]
        AssertDescription: WarnPercent1 and WarnPercent2 must differ. Use 0 to turn one off.

# -----------------------------------------------------------------------------
# Conditions
#
# Zero-spend mode (limit = 0): the budget is set to 1 USD and alerts at 1 percent,
# so it fires above 0.01 USD. Otherwise it alerts at 100 percent of the limit.
# -----------------------------------------------------------------------------
Conditions:
  DailyIsZero: !Equals [!Ref DailyLimitUSD, "0"]
  MonthlyIsZero: !Equals [!Ref MonthlyLimitUSD, "0"]
  # Early warnings only make sense when there is a real monthly limit.
  UseWarning1: !And
    - !Not [!Condition MonthlyIsZero]
    - !Not [!Equals [!Ref WarnPercent1, "0"]]
  UseWarning2: !And
    - !Not [!Condition MonthlyIsZero]
    - !Not [!Equals [!Ref WarnPercent2, "0"]]

# -----------------------------------------------------------------------------
# Resources
#
# BudgetName is left out on purpose. CloudFormation replaces a budget when its
# email or threshold changes, and a fixed name would clash with the old budget.
# -----------------------------------------------------------------------------
Resources:
  DailyCostBudget:
    Type: AWS::Budgets::Budget
    Properties:
      Budget:
        BudgetType: COST
        TimeUnit: DAILY
        BudgetLimit:
          Amount: !If [DailyIsZero, 1, !Ref DailyLimitUSD]
          Unit: USD
        CostTypes:
          IncludeCredit: !Ref IncludeCredits
          # Refunds would lower the total and could hide new spending.
          IncludeRefund: false
      NotificationsWithSubscribers:
        # Daily budgets support ACTUAL only. AWS does not offer a daily forecast.
        - Notification:
            NotificationType: ACTUAL
            ComparisonOperator: GREATER_THAN
            ThresholdType: PERCENTAGE
            Threshold: !If [DailyIsZero, 1, 100]
          Subscribers:
            - SubscriptionType: EMAIL
              Address: !Ref AlertEmail

  MonthlyCostBudget:
    Type: AWS::Budgets::Budget
    Properties:
      Budget:
        BudgetType: COST
        TimeUnit: MONTHLY
        BudgetLimit:
          Amount: !If [MonthlyIsZero, 1, !Ref MonthlyLimitUSD]
          Unit: USD
        CostTypes:
          IncludeCredit: !Ref IncludeCredits
          IncludeRefund: false
      # AWS allows up to 5 notifications per budget. This uses at most 4.
      NotificationsWithSubscribers:
        # Limit passed: money already spent
        - Notification:
            NotificationType: ACTUAL
            ComparisonOperator: GREATER_THAN
            ThresholdType: PERCENTAGE
            Threshold: !If [MonthlyIsZero, 1, 100]
          Subscribers:
            - SubscriptionType: EMAIL
              Address: !Ref AlertEmail
        # Limit expected to be passed by month end (needs about 5 weeks of history)
        - Notification:
            NotificationType: FORECASTED
            ComparisonOperator: GREATER_THAN
            ThresholdType: PERCENTAGE
            Threshold: !If [MonthlyIsZero, 1, 100]
          Subscribers:
            - SubscriptionType: EMAIL
              Address: !Ref AlertEmail
        # First early warning
        - !If
          - UseWarning1
          - Notification:
              NotificationType: ACTUAL
              ComparisonOperator: GREATER_THAN
              ThresholdType: PERCENTAGE
              Threshold: !Ref WarnPercent1
            Subscribers:
              - SubscriptionType: EMAIL
                Address: !Ref AlertEmail
          - !Ref AWS::NoValue
        # Second early warning
        - !If
          - UseWarning2
          - Notification:
              NotificationType: ACTUAL
              ComparisonOperator: GREATER_THAN
              ThresholdType: PERCENTAGE
              Threshold: !Ref WarnPercent2
            Subscribers:
              - SubscriptionType: EMAIL
                Address: !Ref AlertEmail
          - !Ref AWS::NoValue

# -----------------------------------------------------------------------------
# Outputs: names to look for on the AWS Budgets page. The email is not exposed.
# -----------------------------------------------------------------------------
Outputs:
  DailyBudgetName:
    Description: Name of the daily budget
    Value: !Ref DailyCostBudget
  MonthlyBudgetName:
    Description: Name of the monthly budget
    Value: !Ref MonthlyCostBudget
TEMPLATE_EOF

if ! aws cloudformation deploy \
  --region "$REGION" \
  --stack-name "$STACK" \
  --template-file "$TEMPLATE" \
  --no-fail-on-empty-changeset \
  --parameter-overrides \
  "AlertEmail=$EMAIL" \
  "DailyLimitUSD=$DAILY" \
  "MonthlyLimitUSD=$MONTHLY" \
  "WarnPercent1=$WARN1" \
  "WarnPercent2=$WARN2"; then
  aws cloudformation describe-stack-events --region "$REGION" --stack-name "$STACK" \
    --query "StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]" \
    --output text >&2 || true
  die "Deployment failed. The reason is shown above."
fi

echo
echo "Done. Daily limit: $DAILY USD. Monthly limit: $MONTHLY USD. Alerts to: $EMAIL"
echo "NEXT: open the verification email from AWS within 12 hours, in a browser"
echo "      signed in to this account. No alerts are sent until you do."
