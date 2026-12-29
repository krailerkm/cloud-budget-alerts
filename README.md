# Cloud Budget Alerts

Email alerts for **AWS, Azure and Google Cloud** spending. Run one command in each provider's Cloud Shell, **at no cost**.

By default you are **alerted as soon as there is any spend**, which suits accounts that should not cost anything. Once you start using the account for real, just run the command again with a budget.

> [!IMPORTANT]
> This project **only sends alerts**. It does not stop resources or cap your bill.

## Getting started

There are two options. Choose one.

### Option 1: Cloud Shell (recommended)

You need **only one file**: the `deploy.sh` for your cloud. Upload it to Cloud Shell and run it.

```bash
bash deploy.sh --email you@example.com
```

### Option 2: Web console

Upload the template and fill in the values in the web console. No commands needed.

### Step-by-step guides

| Cloud | Option 1 | Option 2 | Guide |
|---|---|---|---|
| **AWS** | `aws/deploy.sh` | `aws/budget-alerts.yaml` | [aws/README.md](aws/README.md) |
| **Azure** | `azure/deploy.sh` | `azure/azuredeploy.json` | [azure/README.md](azure/README.md) |
| **Google Cloud** | `gcp/deploy.sh` | Fill in the web console manually | [gcp/README.md](gcp/README.md) |

## Common commands (Option 1)

| Goal | Command |
|---|---|
| Alert as soon as there is any spend | `bash deploy.sh --email you@example.com` |
| Set a monthly budget of 100 | `bash deploy.sh --email you@example.com --monthly 100` |
| Change the early warning percentages | `bash deploy.sh --email you@example.com --monthly 100 --warn1 60 --warn2 90` |
| Remove the alerts | `bash deploy.sh --delete` |
| Show all options | `bash deploy.sh --help` |

> [!NOTE]
> Pass every value you want each time you run the script. Any option you leave out goes back to its default.

## When alerts are sent

| Alert | Budget is `0` | Budget is above `0` | AWS | Azure | GCP |
|---|---|---|:---:|:---:|:---:|
| Daily, actual | Above 0.01 | Above the daily budget | ✅ | - | - |
| Monthly, actual | 0.01 | 100% of the budget | ✅ | ✅ | ✅ |
| Monthly, forecasted | 0.01 | 100% of the budget | ✅ | ✅ | ✅ |
| Monthly, early warning | Not used | 50% and 80% (adjustable) | ✅ | ✅ | ✅ |

Azure and Google Cloud do not offer daily budgets.

AWS budget amounts are in **USD**. Azure and Google Cloud amounts are in your **billing currency**.

## Why it costs nothing

| Cloud | What it uses | What to avoid |
|---|---|---|
| AWS | CloudShell, CloudFormation, AWS Budgets (alerts only) | Do not add Budget Actions to more than 2 budgets, and do not turn on Budgets Reports |
| Azure | Cloud Shell, Cost Management budgets | Select **No storage account required** when you open Cloud Shell |
| Google Cloud | Cloud Shell, Cloud Billing budgets, 1 email notification channel | Do not create additional alerting policies in Cloud Monitoring |

Prices can change. Last checked in December 2026.

## Project structure

```text
cloud-budget-alerts/
├── aws/
│   ├── deploy.sh
│   ├── budget-alerts.yaml       CloudFormation template
│   └── README.md
├── azure/
│   ├── deploy.sh
│   ├── azuredeploy.json         Generated from Bicep
│   ├── budget-alerts.bicep      Source file, edit here
│   └── README.md
├── gcp/
│   ├── deploy.sh
│   └── README.md
├── tools/
│   └── sync-templates.sh        Copies the templates into deploy.sh
├── .gitattributes
├── .gitignore
└── README.md
```

## Security

- The files contain no secrets, access keys or real email addresses, and no public endpoints are opened.
- The scripts use the permissions of the user signed in to Cloud Shell. They do not create keys, roles or service accounts.
- The scripts validate your input before calling the cloud provider.
- **Do not commit real email addresses.** Pass them when you run the command.
- Use an account with MFA enabled, and do not use the AWS root user.

## Checking files after changes

The AWS and Azure `deploy.sh` files contain a copy of the template. Edit the template file, then run the sync every time.

```bash
az bicep build --file azure/budget-alerts.bicep --outfile azure/azuredeploy.json
bash tools/sync-templates.sh

cfn-lint --regions us-east-1 --template aws/budget-alerts.yaml
shellcheck */*.sh
```
