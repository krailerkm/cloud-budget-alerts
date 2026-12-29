# Azure Budget Alerts

Creates 1 monthly budget that covers the whole subscription.

[← Back to main page](../README.md)

## Before you start

- You need the **Owner** or **Contributor** role on the subscription.
- If the subscription is new, you may have to wait up to 48 hours before you can create a budget.

## Choose an installation method

| | Option 1: Cloud Shell (recommended) | Option 2: Web console |
|---|---|---|
| File needed | `deploy.sh` only | `azuredeploy.json` |
| Best for | Doing it all with one command | People who prefer to click through it |

Use only one of the two options.

## Option 1: Cloud Shell

### Step 1: Open Cloud Shell

1. Open the [Azure Portal](https://portal.azure.com) and click the **Cloud Shell** icon `>_` in the top bar
2. Select **Bash**
3. Select **No storage account required**, then select your subscription

> [!WARNING]
> Do not select **Mount storage account**, because storage costs money.

### Step 2: Upload the file

Click **Manage files > Upload** and select `deploy.sh`.

The file is lost when you close Cloud Shell, but the budget stays. Upload the file again next time.

### Step 3: Run it

Replace the address with your own email first.

```bash
bash deploy.sh --email you@example.com
```

Wait until you see `Done.` If you have several subscriptions, run it again for each one with `--subscription SUBSCRIPTION_ID`.

### Step 4: Check the result

1. Open **Cost Management > Budgets** and set the scope to your subscription. You should see `budget-alerts-monthly`
2. Add `azure-noreply@microsoft.com` as a trusted sender so the emails do not go to Junk

### Options

| Option | Default | Accepted values |
|---|---|---|
| `--email` | None | **Required**, 1 email address |
| `--monthly` | `0` | Whole number from `0` to `999999`, in your billing currency |
| `--warn1` | `50` | `0` to `99` (`0` = off) |
| `--warn2` | `80` | `0` to `99` (`0` = off) |
| `--subscription` | Current subscription | Subscription ID |

### Change the budget

Run the script again with all the values you want. The script reuses the original budget start date for you.

```bash
bash deploy.sh --email you@example.com --monthly 100
```

### Remove

```bash
bash deploy.sh --delete
```

## Option 2: Azure Portal

### Step 1: Open the deployment page

Open the [Azure Portal](https://portal.azure.com) and search for **Deploy a custom template**.

### Step 2: Upload the template

1. Select **Build your own template in the editor**
2. Click **Load file** and select `azuredeploy.json`
3. Click **Save**

### Step 3: Enter the values

| Field | Value |
|---|---|
| Subscription | The subscription you want to monitor |
| Region | The nearest one, such as **Southeast Asia** (only used to store the deployment history) |
| Alert Email | **Your email** |
| Other fields | You can keep the defaults |

Click **Review + create**, then **Create**.

### Step 4: Write down the budget start date

When the deployment finishes, open the **Outputs** tab and write down the `budgetStartDate` value. You will need it to change the budget.

### Step 5: Check the result

Follow step 4 of Option 1.

### Change the budget

Repeat from step 1 and set `startDate` to the **same date** you wrote down, because Azure may not allow the start date to change after the budget is created.

### Remove

Open **Cost Management > Budgets** and delete `budget-alerts-monthly`.

## Limitations

- Azure does not offer daily budgets.
- Cost data usually arrives 8 to 24 hours late, and Azure evaluates budgets every 24 hours.
- If the budget is `0` and you have regular spend, you will get alerts every month.

## References

- [Microsoft.Consumption/budgets](https://learn.microsoft.com/azure/templates/microsoft.consumption/budgets)
- [Create and manage budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
