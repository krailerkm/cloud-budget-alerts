# Google Cloud Budget Alerts

Creates 1 monthly budget that covers the whole billing account, using `gcloud`.

[← Back to main page](../README.md)

## Before you start

- You need 1 **project** that is already linked to a billing account, with the **Owner** or **Editor** role on it.
- You need the **Billing Account Administrator** or **Billing Account Costs Manager** role on the billing account.

## Choose an installation method

| | Option 1: Cloud Shell (recommended) | Option 2: Web console |
|---|---|---|
| File needed | `deploy.sh` only | None, you fill in everything yourself |
| Best for | Doing it all with one command | People who prefer to click through it |

Use only one of the two options.

## Option 1: Cloud Shell

### Step 1: Open Cloud Shell

1. Open the [Google Cloud Console](https://console.cloud.google.com) and select your project in the top bar
2. Click the **Activate Cloud Shell** icon `>_`

### Step 2: Upload the file

Open the **⋮ > Upload** menu and select `deploy.sh`.

### Step 3: Run it

Replace the address with your own email first.

```bash
bash deploy.sh --email you@example.com
```

If the **Authorize Cloud Shell** window appears, click **Authorize**. Then wait until you see `Done.`

### Step 4: Check the result

Open **Billing > Budgets & alerts**. You should see `budget-alerts-monthly`.

### Options

| Option | Default | Accepted values |
|---|---|---|
| `--email` | None | **Required**, 1 email address |
| `--monthly` | `0` | Whole number from `0` to `999999`, in the billing account's currency |
| `--warn1` | `50` | `0` to `99` (`0` = off) |
| `--warn2` | `80` | `0` to `99` (`0` = off) |
| `--project` | Currently selected project | Project ID |
| `--billing-account` | The one linked to the project | `XXXXXX-XXXXXX-XXXXXX` |

### Change the budget

Run the script again with all the values you want.

```bash
bash deploy.sh --email you@example.com --monthly 100
```

### Remove

```bash
bash deploy.sh --delete
```

### Troubleshooting

| Problem | Solution |
|---|---|
| `No project selected` | Add `--project PROJECT_ID` |
| `No billing account found` | Find the ID with `gcloud billing accounts list`, then add `--billing-account` |
| The API is not ready yet | Wait 1 to 2 minutes, then run the script again |
| `permission` or `403` | Check your role on the billing account, as described in [Before you start](#before-you-start) |

## Option 2: Google Cloud Console

Unlike AWS and Azure, Google Cloud has no page for uploading a template, so you fill in the values yourself.

1. Open **Billing > Budgets & alerts** and click **Create budget**
2. Name it `budget-alerts-monthly`, set the time range to **Monthly**, and select all projects
3. In the credits section, clear the promotions checkbox so that you see your actual usage
4. Set the budget amount to `1`
5. Add two threshold rows at `1%`: set the first to **Actual** and the second to **Forecasted**
6. Choose to email billing admins and users, then click **Finish**

This alerts at 0.01, the same as a budget of `0` in Option 1. To set a real budget, enter the amount you want and change the thresholds to 50%, 80% and 100%.

## Limitations

- Google Cloud does not offer daily budgets.
- Cost data is not real-time, so alerts arrive later than the actual usage.
- Usage that is still within the free tier does not trigger alerts.
- If you are using promotional credits or a free trial, you still get alerts, so you know your credit is being used up.

## References

- [Cloud Billing budgets](https://docs.cloud.google.com/billing/docs/how-to/budgets)
- [gcloud billing budgets create](https://docs.cloud.google.com/sdk/gcloud/reference/billing/budgets/create)
