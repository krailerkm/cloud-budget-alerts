# AWS Budget Alerts

Creates 2 AWS Budgets (daily and monthly) with CloudFormation.

[← Back to main page](../README.md)

## Before you start

You need an AWS account, signed in as a user with permission to manage CloudFormation and AWS Budgets.

## Choose an installation method

| | Option 1: Cloud Shell (recommended) | Option 2: Web console |
|---|---|---|
| File needed | `deploy.sh` only | `budget-alerts.yaml` |
| Best for | Doing it all with one command | People who prefer to click through it |

Use only one of the two options.

## Option 1: Cloud Shell

### Step 1: Open CloudShell

Open the AWS Console and click the **CloudShell** icon `>_` in the top bar.

### Step 2: Upload the file

Click **Actions > Upload file** and select `deploy.sh`.

### Step 3: Run it

Replace the address with your own email first.

```bash
bash deploy.sh --email you@example.com
```

Wait until you see `Done.`

### Step 4: Confirm your email

> [!WARNING]
> If you do not confirm, you will not receive any alerts.

Open the email from AWS and click the confirmation link **within 12 hours**, in a browser signed in to the same account.

### Step 5: Check the result

Open **Billing and Cost Management > Budgets**. You should see 2 budgets, and the email status should be **Active**.

### Options

| Option | Default | Accepted values |
|---|---|---|
| `--email` | None | **Required**, 1 email address |
| `--daily` | `0` | `0`, or `0.01` to `999999.99` USD |
| `--monthly` | `0` | `0`, or `0.01` to `999999.99` USD |
| `--warn1` | `50` | `0` to `99` (`0` = off) |
| `--warn2` | `80` | `0` to `99` (`0` = off) |

### Change the budget

Run the script again with all the values you want.

```bash
bash deploy.sh --email you@example.com --daily 5 --monthly 100
```

### Remove

```bash
bash deploy.sh --delete
```

## Option 2: CloudFormation web console

### Step 1: Open CloudFormation

Open the AWS Console, select the **US East (N. Virginia) `us-east-1`** region, then open **CloudFormation**.

### Step 2: Upload the template

1. Click **Create stack > With new resources (standard)**
2. Select **Upload a template file**, then choose `budget-alerts.yaml`
3. Click **Next**

### Step 3: Enter the values

| Field | Value |
|---|---|
| Stack name | `budget-alerts` |
| Alert email | **Your email** (must be changed) |
| Other fields | You can keep the defaults |

Click **Next** until you reach **Submit**, then wait for the status `CREATE_COMPLETE`.

### Step 4: Confirm your email and check the result

Follow steps 4 and 5 of Option 1.

### Change the budget

Select the stack, click **Update > Use existing template**, change the amounts, then click **Submit**.

### Remove

Select the `budget-alerts` stack and click **Delete**.

## Limitations

- Cost data is not real-time. Alerts can be delayed by about a day.
- Forecasted alerts need about 5 weeks of usage history.
- Usage that is still within the Free Tier does not trigger alerts, because it costs nothing.
- If the daily budget is `0` and you have regular spend, you will get an email almost every day.

## References

- [AWS::Budgets::Budget](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-budgets-budget.html)
- [Best practices for AWS Budgets](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-best-practices.html)
- [Email confirmation](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-email-recipients.html)
