# **Welcome to FDriving - An online project**
### **You will find in this repository a group project with the followings features:**
- Create a course
- Enroll into a course
- Login
- Create lessons for a course
- Take a final theory exam
- ...

### **Database Setup**

The single canonical database script is **`Others/DrivingLicense_Demo_Database.sql`** (compatible with Microsoft SQL Server 2022 and Azure SQL Database).

> **DESTRUCTIVE WARNING:** Executing `Others/DrivingLicense_Demo_Database.sql` **permanently deletes all existing application tables and records** in the target `DrivingLicense` database before recreating the 21-table schema and seeding fresh future-dated demo data. **No automatic backup is performed by design**—only run this when you intentionally want a clean demo rebuild.

#### Target & Execution
- **Required database name:** `DrivingLicense` (script aborts automatically on any other database).
- **Supported engines:** SQL Server 2022 (local Docker) and Azure SQL Database.
- **How to execute manually (VS Code MSSQL / SSMS / Azure Data Studio):**
  1. Connect directly to the `DrivingLicense` database on a single connection/session.
  2. Open `Others/DrivingLicense_Demo_Database.sql` and change `DECLARE @ConfirmRebuild BIT = 0;` to `1` temporarily (keep it `0` in Git).
  3. Execute the entire script in one run. All table drops, schema creation, seed inserts, and 20+ integrity assertions run inside one atomic transaction (`SET XACT_ABORT ON` + `DemoRebuildTx`) and roll back completely if any step fails.
  4. Verify the Messages tab prints `[DEMO REBUILD] COMMITTED SUCCESSFULLY` and review the validation summary result set returned at the end.
  5. Revert `@ConfirmRebuild` back to `0` before closing.

#### Seeded Demo Accounts (All Password: `Demo@123456`)
*(Intentional shared plain-text demo password matching the current demo Backend's direct password comparison; do not use in real production.)*

| Role | Username(s) | Notes |
|---|---|---|
| **Administrator** | `demo_admin_1` | Manages courses, theory/practice classes, and lesson scheduling |
| **Staff** | `demo_staff_1` – `demo_staff_5` | Confirms Member payments (`/quan-ly-thanh-vien`) and creates Exams |
| **Mentor (Theory + Practice)** | `demo_mentor_1` (`mentorID = 1`) | Teaches both theory and practice classes |
| **Mentor (Practice only)** | `demo_mentor_2`, `demo_mentor_3` (`mentorID = 2, 3`) | Assigned to practice classes across all 9 courses |
| **Mentor (Theory only)** | `demo_mentor_4`, `demo_mentor_5` (`mentorID = 4, 5`) | Assigned to theory classes across upcoming courses |
| **Member (Pre-enrolled sample)** | `demo_member_1` – `demo_member_3`, `demo_member_26`, `demo_member_27` | Paid & enrolled in `1201B2` (`230B2`, starts `2026-12-06`) |
| **Member (Unpaid payment test)** | `demo_member_4` (`1202B2`), `demo_member_7` (`1203B2`), `demo_member_10` (`0101B2`), `demo_member_13` (`0102B2`) | `isPaid = 0`, 0 Invoices/Students/ClassStudents — ready for Staff payment confirmation |

#### End-to-End Demo Workflow (UI Actions Required After Seed)
1. **Guest / Member:** Browse upcoming courses (all 9 courses start between `2026-12-06` and `2027-02-26`; 0 expired courses), register a new Member or use an unpaid seeded Member.
2. **Staff (`demo_staff_1`):** Open `/quan-ly-thanh-vien`, confirm payment → atomically creates `Invoice`, `Student`, `ClassStudent` (theory), and updates `Course.numberOfStudents`.
3. **Admin (`demo_admin_1`):** Open `/quan-ly-lich-hoc/lop-ly-thuyet`, create real theory `Lesson` records within the course's `CourseDetails` date range (0 dummy lessons are pre-seeded).
4. **Mentor (`demo_mentor_1` / `4` / `5`):** Open `/lich-day` to view both theory and practice teaching schedules and take student attendance.
5. **Member:** Open `/khoa-hoc-cua-ban/lich-hoc-ly-thuyet` to view personal lessons, register practice slots at `/danh-sach-khoa-hoc`, and take theory exams at `/kiem-tra`.
  
### **Screenshots**
![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/e93c92c1-9805-48f1-a99d-58d3f5b32e78)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/08c4c070-640d-420a-a3f9-d6e908a5dd26)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/ac6fe6d0-50bd-493f-bb6c-f9f7566e427a)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/63a65124-beb4-459b-ad44-874bbc55d7b3)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/53cab50c-d266-42f5-b579-61feb7daf3e4)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/d89b5e22-5beb-40d7-a194-3f62bd7d645d)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/cfd88760-3a1d-4d27-8076-a2262094f3e4)

![image](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/99f51931-1bcf-474b-8ad6-841c0d420305)
