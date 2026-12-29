# Google Cloud Budget Alerts

สร้าง budget รายเดือน 1 ตัว ครอบคลุมทั้ง billing account ด้วย `gcloud`

[← กลับหน้าหลัก](../README.md)

## ก่อนเริ่ม

- **Project** 1 ตัวที่ผูกกับ billing account แล้ว และคุณมีสิทธิ์ **Owner** หรือ **Editor**
- สิทธิ์ **Billing Account Administrator** หรือ **Billing Account Costs Manager** บน billing account

## เลือกวิธีติดตั้ง

| | แบบที่ 1: Cloud Shell (แนะนำ) | แบบที่ 2: หน้าเว็บ |
|---|---|---|
| ไฟล์ที่ใช้ | `deploy.sh` ไฟล์เดียว | ไม่ใช้ไฟล์ กรอกเองทั้งหมด |
| เหมาะกับ | รันคำสั่งเดียวจบ | คนที่อยากกดเอง |

ใช้แบบใดแบบหนึ่งเท่านั้น

## แบบที่ 1: Cloud Shell

### ขั้นที่ 1: เปิด Cloud Shell

1. เข้า [Google Cloud Console](https://console.cloud.google.com) แล้วเลือก project ที่แถบด้านบน
2. กดไอคอน **Activate Cloud Shell** `>_`

### ขั้นที่ 2: อัปโหลดไฟล์

กดเมนู **⋮ > Upload** แล้วเลือก `deploy.sh`

### ขั้นที่ 3: รัน

เปลี่ยนเป็นอีเมลของคุณก่อน

```bash
bash deploy.sh --email you@example.com
```

ถ้ามีหน้าต่าง **Authorize Cloud Shell** ให้กด **Authorize** แล้วรอจนขึ้น `Done.`

### ขั้นที่ 4: ตรวจผล

เปิด **Billing > Budgets & alerts** ต้องเห็น `budget-alerts-monthly`

### ค่าที่ตั้งได้

| ตัวเลือก | Default | ค่าที่รับ |
|---|---|---|
| `--email` | ไม่มี | **ต้องใส่** อีเมล 1 ที่อยู่ |
| `--monthly` | `0` | จำนวนเต็ม `0` ถึง `999999` ตามสกุลเงินของ billing account |
| `--warn1` | `50` | `0` ถึง `99` (`0` = ปิด) |
| `--warn2` | `80` | `0` ถึง `99` (`0` = ปิด) |
| `--project` | ตัวที่เลือกอยู่ | project ID |
| `--billing-account` | ตัวที่ผูกกับ project | `XXXXXX-XXXXXX-XXXXXX` |

### เปลี่ยนงบ

รันซ้ำพร้อมค่าทั้งหมดที่ต้องการ

```bash
bash deploy.sh --email you@example.com --monthly 100
```

### ลบออก

```bash
bash deploy.sh --delete
```

### แก้ปัญหา

| อาการ | วิธีแก้ |
|---|---|
| `No project selected` | เพิ่ม `--project PROJECT_ID` |
| `No billing account found` | ดูหมายเลขด้วย `gcloud billing accounts list` แล้วเพิ่ม `--billing-account` |
| API ยังไม่พร้อมใช้ | รอ 1 ถึง 2 นาทีแล้วรันซ้ำ |
| `permission` หรือ `403` | ตรวจสิทธิ์บน billing account ตามหัวข้อก่อนเริ่ม |

## แบบที่ 2: หน้าเว็บ Google Cloud Console

Google Cloud ไม่มีหน้าอัปโหลด template แบบ AWS และ Azure จึงต้องกรอกเอง

1. เปิด **Billing > Budgets & alerts** แล้วกด **Create budget**
2. ตั้งชื่อ `budget-alerts-monthly` เลือกช่วงเวลา **Monthly** และเลือกทุก project
3. ในส่วน credit ให้เอาเครื่องหมายหน้า promotion ออก เพื่อให้เห็นการใช้งานจริง
4. ใส่งบ `1`
5. ตั้ง threshold `1%` สองแถว แถวแรกเป็น **Actual** แถวที่สองเป็น **Forecasted**
6. เลือกส่งอีเมลถึง billing admins and users แล้วกด **Finish**

แบบนี้จะเตือนที่ 0.01 เหมือนงบ `0` ของแบบที่ 1 ถ้าจะตั้งงบจริง ให้ใส่งบที่ต้องการแล้วเปลี่ยน threshold เป็น 50%, 80% และ 100%

## ข้อจำกัด

- Google Cloud ไม่มีงบรายวัน
- ข้อมูลค่าใช้จ่ายไม่ใช่ real-time การเตือนจึงมาช้ากว่าการใช้งานจริง
- การใช้งานที่ยังอยู่ใน free tier จะไม่เตือน
- ถ้าใช้ credit โปรโมชันหรือ free trial อยู่ จะยังเตือน เพื่อให้รู้ว่า credit กำลังลด

## เอกสารอ้างอิง

- [Cloud Billing budgets](https://docs.cloud.google.com/billing/docs/how-to/budgets)
- [gcloud billing budgets create](https://docs.cloud.google.com/sdk/gcloud/reference/billing/budgets/create)
