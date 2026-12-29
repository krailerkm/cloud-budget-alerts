// =============================================================================
// Azure cost alerts by email
//
// Creates one monthly budget for the whole subscription, with alerts on actual
// cost, forecasted cost and two early warnings.
//
// A limit of 0 means "alert on any spend". See README.md for deployment steps.
//
// azuredeploy.json is compiled from this file for upload in the Azure portal.
// Edit this file, then run:
//   az bicep build --file budget-alerts.bicep --outfile azuredeploy.json
//
// Security notes
//   * Creates no identities, role assignments, keys or public endpoints.
//   * Holds no secrets. The email address is a parameter; do not commit a real one.
//   * Alerts only. It never stops or deletes resources, and does not cap the bill.
// =============================================================================
targetScope = 'subscription'

metadata name = 'Azure budget alerts'
metadata description = 'Monthly Azure cost alerts by email. A limit of 0 alerts on any spend. Alert only.'

// -----------------------------------------------------------------------------
// Parameters
// -----------------------------------------------------------------------------

@description('REQUIRED. Email address that receives the alerts.')
@minLength(6)
@maxLength(254)
param alertEmail string

@description('Alert when the month costs, or is forecast to cost, more than this. Whole number in your billing currency. 0 = alert on any spend.')
@minValue(0)
@maxValue(999999)
param monthlyLimit int = 0

@description('Warn when actual cost passes this percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0.')
@minValue(0)
@maxValue(99)
param warnPercent1 int = 50

@description('Second warning, as a percent of the monthly limit. 0 = off. Ignored when the monthly limit is 0.')
@minValue(0)
@maxValue(99)
param warnPercent2 int = 80

@description('First day of the month the budget starts, as YYYY-MM-01. Leave the default the first time. When UPDATING later, enter the original date.')
@minLength(10)
@maxLength(10)
param startDate string = utcNow('yyyy-MM-01')

// -----------------------------------------------------------------------------
// Variables
//
// Zero-spend mode (limit = 0): the budget is set to 1 and alerts at 1 percent,
// so it fires above 0.01. Otherwise it alerts at 100 percent of the limit.
// -----------------------------------------------------------------------------
var budgetName = 'budget-alerts-monthly'
var isZeroSpend = monthlyLimit == 0
var budgetAmount = isZeroSpend ? 1 : monthlyLimit
var limitThreshold = isZeroSpend ? 1 : 100

// Early warnings only make sense when there is a real monthly limit.
var useWarning1 = !isZeroSpend && warnPercent1 > 0
// The second warning is skipped when it repeats the first one.
var useWarning2 = !isZeroSpend && warnPercent2 > 0 && warnPercent2 != warnPercent1

// Alerts that are always on
var limitNotifications = {
  // Limit passed: money already spent
  actualLimit: {
    enabled: true
    operator: 'GreaterThan'
    threshold: limitThreshold
    thresholdType: 'Actual'
    contactEmails: [alertEmail]
  }
  // Limit expected to be passed by month end
  forecastLimit: {
    enabled: true
    operator: 'GreaterThan'
    threshold: limitThreshold
    thresholdType: 'Forecasted'
    contactEmails: [alertEmail]
  }
}

var warning1Notification = useWarning1
  ? {
      actualWarning1: {
        enabled: true
        operator: 'GreaterThan'
        threshold: warnPercent1
        thresholdType: 'Actual'
        contactEmails: [alertEmail]
      }
    }
  : {}

var warning2Notification = useWarning2
  ? {
      actualWarning2: {
        enabled: true
        operator: 'GreaterThan'
        threshold: warnPercent2
        thresholdType: 'Actual'
        contactEmails: [alertEmail]
      }
    }
  : {}

// -----------------------------------------------------------------------------
// Resources
// -----------------------------------------------------------------------------
resource monthlyBudget 'Microsoft.Consumption/budgets@2024-08-01' = {
  name: budgetName
  properties: {
    category: 'Cost'
    amount: budgetAmount
    // Azure has no daily budget. Monthly is the shortest period.
    timeGrain: 'Monthly'
    // Without an end date, Azure ends the budget 10 years after the start.
    timePeriod: {
      startDate: startDate
    }
    // Azure allows up to 5 notifications per budget. This uses at most 4.
    notifications: union(limitNotifications, warning1Notification, warning2Notification)
  }
}

// -----------------------------------------------------------------------------
// Outputs. The email is not exposed.
// -----------------------------------------------------------------------------
@description('Name of the budget in Cost Management.')
output budgetName string = monthlyBudget.name

@description('Keep this date. It is needed when you update the budget.')
output budgetStartDate string = startDate
