# AWS Budget Alerts

สร้าง AWS Budgets 2 ตัว (รายวันและรายเดือน) ด้วย CloudFormation

[← กลับหน้าหลัก](../README.md)

## ก่อนเริ่ม

AWS account ที่ล็อกอินด้วยผู้ใช้ที่มีสิทธิ์จัดการ CloudFormation และ AWS Budgets

## เลือกวิธีติดตั้ง

| | แบบที่ 1: Cloud Shell (แนะนำ) | แบบที่ 2: หน้าเว็บ |
|---|---|---|
| ไฟล์ที่ใช้ | `deploy.sh` ไฟล์เดียว | `budget-alerts.yaml` |
| เหมาะกับ | รันคำสั่งเดียวจบ | คนที่อยากกดเอง |

ใช้แบบใดแบบหนึ่งเท่านั้น

## แบบที่ 1: Cloud Shell

### ขั้นที่ 1: เปิด CloudShell

เข้า AWS Console แล้วกดไอคอน **CloudShell** `>_` ที่แถบด้านบน

### ขั้นที่ 2: อัปโหลดไฟล์

กด **Actions > Upload file** แล้วเลือก `deploy.sh`

### ขั้นที่ 3: รัน

เปลี่ยนเป็นอีเมลของคุณก่อน

```bash
bash deploy.sh --email you@example.com
```

รอจนขึ้น `Done.`

### ขั้นที่ 4: ยืนยันอีเมล

> [!WARNING]
> ถ้าไม่ยืนยัน จะไม่ได้รับแจ้งเตือน

เปิดอีเมลจาก AWS แล้วกดลิงก์ยืนยัน**ภายใน 12 ชั่วโมง** ในเบราว์เซอร์ที่ล็อกอิน account เดียวกัน

### ขั้นที่ 5: ตรวจผล

เปิด **Billing and Cost Management > Budgets** ต้องเห็น budget 2 ตัว และสถานะอีเมลเป็น **Active**

### ค่าที่ตั้งได้

| ตัวเลือก | Default | ค่าที่รับ |
|---|---|---|
| `--email` | ไม่มี | **ต้องใส่** อีเมล 1 ที่อยู่ |
| `--daily` | `0` | `0` หรือ `0.01` ถึง `999999.99` USD |
| `--monthly` | `0` | `0` หรือ `0.01` ถึง `999999.99` USD |
| `--warn1` | `50` | `0` ถึง `99` (`0` = ปิด) |
| `--warn2` | `80` | `0` ถึง `99` (`0` = ปิด) |

### เปลี่ยนงบ

รันซ้ำพร้อมค่าทั้งหมดที่ต้องการ

```bash
bash deploy.sh --email you@example.com --daily 5 --monthly 100
```

### ลบออก

```bash
bash deploy.sh --delete
```

## แบบที่ 2: หน้าเว็บ CloudFormation

### ขั้นที่ 1: เปิด CloudFormation

เข้า AWS Console เลือก region **US East (N. Virginia) `us-east-1`** แล้วเปิด **CloudFormation**

### ขั้นที่ 2: อัปโหลด template

1. กด **Create stack > With new resources (standard)**
2. เลือก **Upload a template file** แล้วเลือก `budget-alerts.yaml`
3. กด **Next**

### ขั้นที่ 3: ใส่ค่า

| ช่อง | ใส่อะไร |
|---|---|
| Stack name | `budget-alerts` |
| Alert email | **อีเมลของคุณ** (ต้องแก้) |
| ช่องอื่น | ปล่อยค่าเริ่มต้นไว้ได้ |

กด **Next** จนถึง **Submit** แล้วรอสถานะ `CREATE_COMPLETE`

### ขั้นที่ 4: ยืนยันอีเมลและตรวจผล

ทำเหมือนขั้นที่ 4 และ 5 ของแบบที่ 1

### เปลี่ยนงบ

เลือก stack แล้วกด **Update > Use existing template** แก้ตัวเลข แล้วกด **Submit**

### ลบออก

เลือก stack `budget-alerts` แล้วกด **Delete**

## ข้อจำกัด

- ข้อมูลค่าใช้จ่ายไม่ใช่ real-time การเตือนอาจช้าได้ประมาณหนึ่งวัน
- การเตือนแบบคาดการณ์ต้องมีประวัติการใช้งานประมาณ 5 สัปดาห์
- การใช้งานที่ยังอยู่ใน Free Tier จะไม่เตือน เพราะไม่มีค่าใช้จ่าย
- ถ้างบรายวันเป็น `0` และมีค่าใช้จ่ายประจำ จะได้อีเมลแทบทุกวัน

## เอกสารอ้างอิง

- [AWS::Budgets::Budget](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-budgets-budget.html)
- [Best practices for AWS Budgets](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-best-practices.html)
- [การยืนยันอีเมล](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-email-recipients.html)
