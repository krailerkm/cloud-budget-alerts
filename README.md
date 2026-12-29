# Cloud Budget Alerts

แจ้งเตือนค่าใช้จ่าย **AWS, Azure และ Google Cloud** ทางอีเมล รันคำสั่งเดียวใน Cloud Shell ของแต่ละเจ้า **โดยไม่มีค่าใช้จ่าย**

ค่าเริ่มต้นคือ **เตือนทันทีที่มีค่าใช้จ่าย** เหมาะกับ account ที่ไม่ควรมีค่าใช้จ่ายเลย เมื่อเริ่มใช้งานจริงก็แค่รันซ้ำพร้อมใส่งบ

> [!IMPORTANT]
> ระบบนี้**แจ้งเตือนเท่านั้น** ไม่ได้หยุด resource และไม่ได้จำกัดยอดบิล

## เริ่มใช้งาน

มี 2 แบบ เลือกแบบใดแบบหนึ่ง

### แบบที่ 1: Cloud Shell (แนะนำ)

ใช้ `deploy.sh` ของ cloud นั้น**ไฟล์เดียว** อัปโหลดเข้า Cloud Shell แล้วรัน

```bash
bash deploy.sh --email you@example.com
```

### แบบที่ 2: หน้าเว็บ

อัปโหลด template แล้วกรอกค่าในหน้าเว็บ ไม่ต้องใช้คำสั่ง

### คู่มือ step by step

| Cloud | แบบที่ 1 | แบบที่ 2 | คู่มือ |
|---|---|---|---|
| **AWS** | `aws/deploy.sh` | `aws/budget-alerts.yaml` | [aws/README.md](aws/README.md) |
| **Azure** | `azure/deploy.sh` | `azure/azuredeploy.json` | [azure/README.md](azure/README.md) |
| **Google Cloud** | `gcp/deploy.sh` | กรอกเองในหน้าเว็บ | [gcp/README.md](gcp/README.md) |

## คำสั่งที่ใช้บ่อย (แบบที่ 1)

| ต้องการ | คำสั่ง |
|---|---|
| เตือนทันทีที่มีค่าใช้จ่าย | `bash deploy.sh --email you@example.com` |
| ตั้งงบเดือนละ 100 | `bash deploy.sh --email you@example.com --monthly 100` |
| ปรับ % เตือนล่วงหน้า | `bash deploy.sh --email you@example.com --monthly 100 --warn1 60 --warn2 90` |
| ลบออก | `bash deploy.sh --delete` |
| ดูตัวเลือกทั้งหมด | `bash deploy.sh --help` |

> [!NOTE]
> ใส่ค่าให้ครบทุกครั้งที่รัน ตัวเลือกที่ไม่ได้ใส่จะกลับเป็นค่าเริ่มต้น

## เตือนเมื่อไร

| การเตือน | งบเป็น `0` | งบมากกว่า `0` | AWS | Azure | GCP |
|---|---|---|:---:|:---:|:---:|
| รายวัน ใช้จริง | เกิน 0.01 | เกินงบรายวัน | ✅ | - | - |
| รายเดือน ใช้จริง | 0.01 | ถึงงบ 100% | ✅ | ✅ | ✅ |
| รายเดือน คาดการณ์ | 0.01 | ถึงงบ 100% | ✅ | ✅ | ✅ |
| รายเดือน เตือนล่วงหน้า | ไม่ใช้ | 50% และ 80% (ปรับได้) | ✅ | ✅ | ✅ |

Azure และ Google Cloud ไม่มีงบแบบรายวัน

ตัวเลขงบของ AWS เป็น **USD** ส่วน Azure และ Google Cloud เป็น**สกุลเงินที่เรียกเก็บ**

## ทำไมไม่มีค่าใช้จ่าย

| Cloud | สิ่งที่ใช้ | ข้อควรระวัง |
|---|---|---|
| AWS | CloudShell, CloudFormation, AWS Budgets แบบแจ้งเตือน | อย่าเพิ่ม Budget Actions เกิน 2 budget และอย่าเปิด Budgets Reports |
| Azure | Cloud Shell, Cost Management budgets | เลือก **No storage account required** ตอนเปิด Cloud Shell |
| Google Cloud | Cloud Shell, Cloud Billing budgets, ช่องทางอีเมล 1 ช่อง | อย่าสร้าง alerting policy เพิ่มใน Cloud Monitoring |

ราคาเปลี่ยนได้ ตรวจล่าสุดเมื่อธันวาคม 2026

## โครงสร้าง

```text
cloud-budget-alerts/
├── aws/
│   ├── deploy.sh
│   ├── budget-alerts.yaml       CloudFormation template
│   └── README.md
├── azure/
│   ├── deploy.sh
│   ├── azuredeploy.json         สร้างจาก Bicep
│   ├── budget-alerts.bicep      ไฟล์ต้นฉบับ แก้ที่นี่
│   └── README.md
├── gcp/
│   ├── deploy.sh
│   └── README.md
├── tools/
│   └── sync-templates.sh        คัดลอก template เข้า deploy.sh
├── .gitattributes
├── .gitignore
└── README.md
```

## Security

- ไม่มี secret, access key หรืออีเมลจริงในไฟล์ และไม่เปิด endpoint สาธารณะ
- Script ใช้สิทธิ์ของผู้ใช้ที่ล็อกอิน Cloud Shell อยู่ ไม่สร้าง key, role หรือ service account
- Script ตรวจค่าที่ใส่ก่อนเรียกใช้ cloud
- **อย่า commit อีเมลจริง** ให้ใส่ตอนรันคำสั่ง
- ใช้บัญชีที่เปิด MFA และอย่าใช้ AWS root user

## ตรวจไฟล์หลังแก้ไข

`deploy.sh` ของ AWS และ Azure มีสำเนา template อยู่ข้างใน ให้แก้ที่ไฟล์ template แล้วรัน sync ทุกครั้ง

```bash
az bicep build --file azure/budget-alerts.bicep --outfile azure/azuredeploy.json
bash tools/sync-templates.sh

cfn-lint --regions us-east-1 --template aws/budget-alerts.yaml
shellcheck */*.sh
```
