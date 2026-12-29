# Azure Budget Alerts

สร้าง budget รายเดือน 1 ตัว ครอบคลุมทั้ง subscription

[← กลับหน้าหลัก](../README.md)

## ก่อนเริ่ม

- สิทธิ์ **Owner** หรือ **Contributor** บน subscription
- ถ้าเพิ่งสร้าง subscription อาจต้องรอถึง 48 ชั่วโมงก่อนสร้าง budget ได้

## เลือกวิธีติดตั้ง

| | แบบที่ 1: Cloud Shell (แนะนำ) | แบบที่ 2: หน้าเว็บ |
|---|---|---|
| ไฟล์ที่ใช้ | `deploy.sh` ไฟล์เดียว | `azuredeploy.json` |
| เหมาะกับ | รันคำสั่งเดียวจบ | คนที่อยากกดเอง |

ใช้แบบใดแบบหนึ่งเท่านั้น

## แบบที่ 1: Cloud Shell

### ขั้นที่ 1: เปิด Cloud Shell

1. เข้า [Azure Portal](https://portal.azure.com) แล้วกดไอคอน **Cloud Shell** `>_` ที่แถบด้านบน
2. เลือก **Bash**
3. เลือก **No storage account required** แล้วเลือก subscription

> [!WARNING]
> อย่าเลือก **Mount storage account** เพราะ storage มีค่าใช้จ่าย

### ขั้นที่ 2: อัปโหลดไฟล์

กด **Manage files > Upload** แล้วเลือก `deploy.sh`

ไฟล์จะหายไปเมื่อปิด Cloud Shell แต่ budget ยังอยู่ ครั้งต่อไปให้อัปโหลดใหม่

### ขั้นที่ 3: รัน

เปลี่ยนเป็นอีเมลของคุณก่อน

```bash
bash deploy.sh --email you@example.com
```

รอจนขึ้น `Done.` ถ้ามีหลาย subscription ให้รันซ้ำโดยเพิ่ม `--subscription SUBSCRIPTION_ID`

### ขั้นที่ 4: ตรวจผล

1. เปิด **Cost Management > Budgets** เลือก scope เป็น subscription ต้องเห็น `budget-alerts-monthly`
2. เพิ่ม `azure-noreply@microsoft.com` เป็นผู้ส่งที่เชื่อถือ เพื่อไม่ให้เมลเข้า Junk

### ค่าที่ตั้งได้

| ตัวเลือก | Default | ค่าที่รับ |
|---|---|---|
| `--email` | ไม่มี | **ต้องใส่** อีเมล 1 ที่อยู่ |
| `--monthly` | `0` | จำนวนเต็ม `0` ถึง `999999` ตามสกุลเงินที่เรียกเก็บ |
| `--warn1` | `50` | `0` ถึง `99` (`0` = ปิด) |
| `--warn2` | `80` | `0` ถึง `99` (`0` = ปิด) |
| `--subscription` | ตัวที่ใช้อยู่ | subscription ID |

### เปลี่ยนงบ

รันซ้ำพร้อมค่าทั้งหมดที่ต้องการ script จะใช้วันเริ่มงบเดิมให้เอง

```bash
bash deploy.sh --email you@example.com --monthly 100
```

### ลบออก

```bash
bash deploy.sh --delete
```

## แบบที่ 2: หน้าเว็บ Azure Portal

### ขั้นที่ 1: เปิดหน้า deploy

เข้า [Azure Portal](https://portal.azure.com) แล้วค้นหา **Deploy a custom template**

### ขั้นที่ 2: อัปโหลด template

1. เลือก **Build your own template in the editor**
2. กด **Load file** แล้วเลือก `azuredeploy.json`
3. กด **Save**

### ขั้นที่ 3: ใส่ค่า

| ช่อง | ใส่อะไร |
|---|---|
| Subscription | subscription ที่ต้องการเฝ้าดู |
| Region | ใกล้ที่สุด เช่น **Southeast Asia** (ใช้เก็บประวัติ deploy เท่านั้น) |
| Alert Email | **อีเมลของคุณ** |
| ช่องอื่น | ปล่อยค่าเริ่มต้นไว้ได้ |

กด **Review + create** แล้ว **Create**

### ขั้นที่ 4: จดวันเริ่มงบ

เมื่อ deploy เสร็จ เปิดแท็บ **Outputs** แล้วจดค่า `budgetStartDate` ไว้ ต้องใช้ตอนเปลี่ยนงบ

### ขั้นที่ 5: ตรวจผล

ทำเหมือนขั้นที่ 4 ของแบบที่ 1

### เปลี่ยนงบ

ทำซ้ำตั้งแต่ขั้นที่ 1 แล้วใส่ `startDate` เป็น**วันเดิม**ที่จดไว้ เพราะ Azure อาจไม่ยอมให้เปลี่ยนวันเริ่มหลังสร้างแล้ว

### ลบออก

เปิด **Cost Management > Budgets** แล้วลบ `budget-alerts-monthly`

## ข้อจำกัด

- Azure ไม่มีงบรายวัน
- ข้อมูลค่าใช้จ่ายมักมาช้า 8 ถึง 24 ชั่วโมง และ Azure ตรวจงบทุก 24 ชั่วโมง
- ถ้างบเป็น `0` และมีค่าใช้จ่ายประจำ จะได้รับแจ้งเตือนทุกเดือน

## เอกสารอ้างอิง

- [Microsoft.Consumption/budgets](https://learn.microsoft.com/azure/templates/microsoft.consumption/budgets)
- [Create and manage budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
