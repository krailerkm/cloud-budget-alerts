#!/usr/bin/env bash
# =============================================================================
# Azure cost alerts by email
#
# Run in Azure Cloud Shell (Bash). Running it again updates the same budget.
#
#   bash deploy.sh --email you@example.com --monthly 100
#   bash deploy.sh --delete
#
# Every run applies the full configuration: an option you leave out goes back
# to its default. Cost: free. Uses only Cost Management budgets.
# Choose "No storage account required" when Cloud Shell starts.
# =============================================================================
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: bash deploy.sh --email ADDRESS [options]

  --email ADDRESS   Who gets the alerts (required)
  --monthly AMOUNT  Monthly limit in your billing currency, whole number.
                    0 = alert on any spend (default: 0)
  --warn1 PERCENT   Early warning, percent of the monthly limit. 0 = off (default: 50)
  --warn2 PERCENT   Second early warning. 0 = off (default: 80)
  --subscription ID Subscription to watch (default: the current one)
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
SUBSCRIPTION=""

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
    --subscription) SUBSCRIPTION=$2 ;;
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

BUDGET="budget-alerts-monthly"
LOCATION="southeastasia" # Where the deployment record is kept. Not a cost.
API_VERSION="2024-08-01"

if [[ -n $SUBSCRIPTION ]]; then az account set --subscription "$SUBSCRIPTION"; fi
SUBSCRIPTION=$(az account show --query id --output tsv)
echo "Azure subscription: $(az account show --query name --output tsv) ($SUBSCRIPTION)"

BUDGETS_URL="https://management.azure.com/subscriptions/$SUBSCRIPTION/providers/Microsoft.Consumption/budgets"

# ----- Delete ----------------------------------------------------------------
if [[ $DELETE == true ]]; then
  az rest --method delete --url "$BUDGETS_URL/$BUDGET?api-version=$API_VERSION" --output none
  echo "Deleted."
  exit 0
fi

# ----- Create or update ------------------------------------------------------
# The template is a copy of azuredeploy.json, so this script works on its own.
# Do not edit it here: change azuredeploy.json, then run tools/sync-templates.sh.
workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
TEMPLATE="$workdir/azuredeploy.json"
cat >"$TEMPLATE" <<'TEMPLATE_EOF'
{
  "$schema": "https://schema.management.azure.com/schemas/2018-05-01/subscriptionDeploymentTemplate.json#",
  "contentVersion": "1.0.0.0",
  "metadata": {
    "_generator": {
      "name": "bicep",
      "version": "0.50.24.23643",
      "templateHash": "11623248375485322109"
    },
    "name": "Azure budget alerts",
    "description": "Monthly Azure cost alerts by email. A limit of 0 alerts on any spend. Alert only."
  },
  "parameters": {
    "alertEmail": {
      "type": "string",
      "minLength": 6,
      "maxLength": 254,
      "metadata": {
        "description": "REQUIRED. Email address that receives the alerts."
      }
    },
    "monthlyLimit": {
      "type": "int",
      "defaultValue": 0,
      "minValue": 0,
      "maxValue": 999999,
      "metadata": {
        "description": "Alert when the month costs, or is forecast to cost, more than this. Whole number in your billing currency. 0 = alert on any spend."
      }
    },
    "warnPercent1": {
      "type": "int",
      "defaultValue": 50,
      "minValue": 0,
      "maxValue": 99,
      "metadata": {
        "description": "Warn when actual cost passes this percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0."
      }
    },
    "warnPercent2": {
      "type": "int",
      "defaultValue": 80,
      "minValue": 0,
      "maxValue": 99,
      "metadata": {
        "description": "Second warning, as a percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0."
      }
    },
    "startDate": {
      "type": "string",
      "defaultValue": "[utcNow('yyyy-MM-01')]",
      "minLength": 10,
      "maxLength": 10,
      "metadata": {
        "description": "First day of the month the budget starts, as YYYY-MM-01. Leave the default the first time. When UPDATING later, enter the original date."
      }
    }
  },
  "variables": {
    "budgetName": "budget-alerts-monthly",
    "isZeroSpend": "[equals(parameters('monthlyLimit'), 0)]",
    "budgetAmount": "[if(variables('isZeroSpend'), 1, parameters('monthlyLimit'))]",
    "limitThreshold": "[if(variables('isZeroSpend'), 1, 100)]",
    "useWarning1": "[and(not(variables('isZeroSpend')), greater(parameters('warnPercent1'), 0))]",
    "useWarning2": "[and(and(not(variables('isZeroSpend')), greater(parameters('warnPercent2'), 0)), not(equals(parameters('warnPercent2'), parameters('warnPercent1'))))]",
    "limitNotifications": {
      "actualLimit": {
        "enabled": true,
        "operator": "GreaterThan",
        "threshold": "[variables('limitThreshold')]",
        "thresholdType": "Actual",
        "contactEmails": [
          "[parameters('alertEmail')]"
        ]
      },
      "forecastLimit": {
        "enabled": true,
        "operator": "GreaterThan",
        "threshold": "[variables('limitThreshold')]",
        "thresholdType": "Forecasted",
        "contactEmails": [
          "[parameters('alertEmail')]"
        ]
      }
    },
    "warning1Notification": "[if(variables('useWarning1'), createObject('actualWarning1', createObject('enabled', true(), 'operator', 'GreaterThan', 'threshold', parameters('warnPercent1'), 'thresholdType', 'Actual', 'contactEmails', createArray(parameters('alertEmail')))), createObject())]",
    "warning2Notification": "[if(variables('useWarning2'), createObject('actualWarning2', createObject('enabled', true(), 'operator', 'GreaterThan', 'threshold', parameters('warnPercent2'), 'thresholdType', 'Actual', 'contactEmails', createArray(parameters('alertEmail')))), createObject())]"
  },
  "resources": [
    {
      "type": "Microsoft.Consumption/budgets",
      "apiVersion": "2024-08-01",
      "name": "[variables('budgetName')]",
      "properties": {
        "category": "Cost",
        "amount": "[variables('budgetAmount')]",
        "timeGrain": "Monthly",
        "timePeriod": {
          "startDate": "[parameters('startDate')]"
        },
        "notifications": "[union(variables('limitNotifications'), variables('warning1Notification'), variables('warning2Notification'))]"
      }
    }
  ],
  "outputs": {
    "budgetName": {
      "type": "string",
      "metadata": {
        "description": "Name of the budget in Cost Management."
      },
      "value": "[variables('budgetName')]"
    },
    "budgetStartDate": {
      "type": "string",
      "metadata": {
        "description": "Keep this date. It is needed when you update the budget."
      },
      "value": "[parameters('startDate')]"
    }
  }
}
TEMPLATE_EOF

parameters=(
  "alertEmail=$EMAIL"
  "monthlyLimit=$MONTHLY"
  "warnPercent1=$WARN1"
  "warnPercent2=$WARN2"
)

# The start date of an existing budget must stay the same, so it is reused.
start_date=$(az rest --method get --url "$BUDGETS_URL?api-version=$API_VERSION" \
  --query "value[?name=='$BUDGET'].properties.timePeriod.startDate | [0]" --output tsv)
if [[ $start_date =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2} ]]; then
  parameters+=("startDate=${start_date:0:10}")
fi

az deployment sub create \
  --name budget-alerts \
  --location "$LOCATION" \
  --template-file "$TEMPLATE" \
  --parameters "${parameters[@]}" \
  --output none

echo
echo "Done. Monthly limit: $MONTHLY (billing currency). Alerts to: $EMAIL"
echo "NEXT: add azure-noreply@microsoft.com to your safe senders."
