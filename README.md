# FDriving — Support Learning Driver License Exam

A full-stack web platform for managing **Class B2 driving license training centers** in Vietnam—covering course discovery, learner registration, offline tuition confirmation, theory & practice class scheduling, mentor attendance tracking (hours & kilometers), and timed 600-question theory mock examinations.

> **For HR & Evaluators:** See **[WebsiteMainFlow.txt](WebsiteMainFlow.txt)** for the step-by-step live demo script and **[Account.txt](Account.txt)** for ready-to-use demo credentials across all roles.

---

## 1. Key Features

- **Public & Learner Portal (Guest / Member / Student)**
  - Browse upcoming B2 courses by month/year, inspect center announcements, and submit online course enrollment dossiers.
  - View personal theory and practice schedules, choose weekly practice class slots, track driving hours & kilometers, and take timed 35-question B2 theory mock exams with instant scoring.
- **Staff Operations Portal**
  - Review learner registrations, inspect exam dossiers, and confirm offline tuition payments (atomically generating invoices, student IDs, and theory class enrollments).
  - Publish center news and create B2 theory examinations.
- **Mentor / Instructor Portal**
  - Register weekly practice teaching shifts (Monday–Friday, Morning/Afternoon).
  - View unified weekly theory + practice teaching schedules (`/lich-day`) and record student attendance, practice hours, and distance driven.
- **Administrator Portal**
  - Manage courses, course schedule phases (`CourseDetails`), theory/practice classes, lesson schedules, staff, mentors, members, students, invoices, exam results, and reports.

---

## 2. Screenshots

![Homepage Overview](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/e93c92c1-9805-48f1-a99d-58d3f5b32e78)

![Course Listing](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/08c4c070-640d-420a-a3f9-d6e908a5dd26)

![Course Registration & Details](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/ac6fe6d0-50bd-493f-bb6c-f9f7566e427a)

![Student Learning Portal](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/63a65124-beb4-459b-ad44-874bbc55d7b3)

![Schedule Management](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/53cab50c-d266-42f5-b579-61feb7daf3e4)

![Theory Examination](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/d89b5e22-5beb-40d7-a194-3f62bd7d645d)

![Staff & Payment Management](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/cfd88760-3a1d-4d27-8076-a2262094f3e4)

![Admin Dashboard](https://github.com/Stayer1231/Support-Learning-Driver-License-Exam/assets/89825940/99f51931-1bcf-474b-8ad6-841c0d420305)

---

## 3. Technology Stack

| Layer | Technologies |
|---|---|
| **Frontend** | React 18, TypeScript 5, Vite 4, Redux Toolkit, React Router v6, Axios, SCSS, Bootstrap 5 / React-Bootstrap, Tailwind CSS (`tw-` prefix), Recharts, React-Toastify, SweetAlert2 |
| **Backend** | ASP.NET Core 6 Web API (C#), Entity Framework Core 6, AutoMapper, Swagger / OpenAPI |
| **Database** | Microsoft SQL Server 2022 (local Docker) & Azure SQL Database (demo cloud) |
| **Containerization** | Docker & Docker Compose (`docker-compose.yml`, `Backend/Dockerfile`) |

---

## 4. Architecture Overview

```text
+------------------------------+        HTTP/JSON (/api/*)        +-------------------------------+
|  React + TypeScript (Vite)   | -------------------------------> |  ASP.NET Core 6 Web API       |
|  Frontend/WebApplication     | <------------------------------- |  Backend/                     |
|  - Redux Toolkit slices      |     VITE_API_BASE_URL            |  - Controllers -> Services    |
|  - Role-based React Router   |                                  |  - Repositories -> EF Core 6  |
+------------------------------+                                  +---------------+---------------+
                                                                                  |
                                                                      TDS / SQL Server Client
                                                                                  |
                                                                  +---------------v---------------+
                                                                  |  SQL Server 2022 / Azure SQL  |
                                                                  |  Database: [DrivingLicense]   |
                                                                  |  21 normalized tables         |
                                                                  +-------------------------------+
```

- **Frontend (`Frontend/WebApplication`)** follows Atomic Design (`atoms`, `molecules`, `organisms`, `templates`, `pages`) with centralized Redux slices (`src/features/`), a shared modal system (`AppModal` + `src/app/shared-modal.scss`), and explicit Create-form prerequisite checklists (`CreatePrerequisitePanel`).
- **Backend (`Backend/`)** separates HTTP routing (`Controllers/`), business rules (`Services/`), data access (`Repository/`), EF Core entities (`DB/Models/`), and request/response contracts (`DTO/`).

---

## 5. Account Roles & Permissions

| Role (`roleID`) | Primary Capabilities | Key Routes |
|---|---|---|
| **Administrator (`1`)** | Manage courses, schedule details, theory/practice lessons, staff, mentors, members, students, invoices, reports, exam results | `/bang-dieu-khien`, `/quan-ly-khoa-hoc`, `/quan-ly-lich-hoc`, `/quan-ly-giao-vien`, `/quan-ly-nhan-vien` |
| **Staff (`2`)** | Confirm offline tuition payments, inspect exam dossiers, manage users/mentors, publish news, create theory exams | `/quan-ly-thanh-vien`, `/quan-ly-ky-thi`, `/quan-ly-tin-tuc`, `/bao-cao` |
| **Mentor (`3`)** | View weekly theory & practice teaching schedule, take attendance (hours & km), register practice shifts | `/lich-day`, `/lich-day/diem-danh/:classId`, `/danh-sach-khoa-hoc-giao-vien` |
| **Member / Student (`4`)** | Browse & register for courses, view personal schedules, pick practice slots, take B2 theory exams & view results | `/khoahoc/:month/:year`, `/khoa-hoc-cua-ban`, `/khoa-hoc-cua-ban/kiem-tra` |

---

## 6. Main Business Workflow

1. **Course Discovery & Registration (Guest / Member):** Browse upcoming B2 courses and submit an enrollment dossier (`isPaid = 0`).
2. **Offline Payment Confirmation (Staff):** Confirm tuition at `/quan-ly-thanh-vien`. In a single backend transaction, the API creates the `Invoice`, marks `Member.isPaid = 1`, generates the `Student` ID, enrolls the student in the course's active Theory `Class` (`ClassStudent`), and increments `Course.numberOfStudents`.
3. **Theory Scheduling & Attendance (Admin & Mentor):** Admin schedules theory `Lesson` sessions within the course's `CourseDetails` date window (`/quan-ly-lich-hoc/lop-ly-thuyet`); the assigned Mentor views them on `/lich-day` and records attendance.
4. **Practice Scheduling & Attendance (Mentor, Member & Admin):** Practice Mentors register weekly shifts, Students pick an open practice class (max 3 students/slot), Admin schedules practice lessons, and Mentors record attendance, hours, and kilometers.
5. **Theory Examination (Staff & Member):** Staff creates a timed B2 theory `Exam` (22 min, 35 questions from the 600-question bank, 3 key questions, min 32/35 to pass); Students take the exam and review scores.

For the full scripted walkthrough, see **[WebsiteMainFlow.txt](WebsiteMainFlow.txt)**.

---

## 7. Database Design (21 Tables)

The `[DrivingLicense]` schema consists of 21 relational tables:

- **Users & Roles:** `Role`, `User`, `Staff`, `Mentor`, `Member`, `Student`
- **Courses & Schedules:** `Course`, `CourseContent`, `CourseDetails`, `Curriculum`
- **Classes & Attendance:** `Class` (`isTheoryClass = 1` for theory, `0` for practice), `ClassStudent`, `Lesson`
- **Payments & Feedback:** `Invoice`, `FeedBack`, `News`, `Image`
- **Examinations:** `Exam`, `Question` (600 official B2 questions), `Test`, `StudentAnswer`

---

## 8. Local Development Setup

### Prerequisites
- **Docker Desktop** (recommended for SQL Server 2022 + .NET 6 API)
- **Node.js 18+** & **npm** (for the React + Vite frontend)
- *(Optional, if running Backend without Docker)* **.NET 6 SDK**

### Step 1: Configure Environment Variables

Create a root `.env` file (never commit real secrets):

```env
SA_PASSWORD=YourStrongLocalPassword123!
DB_HOST_PORT=14333
API_HOST_PORT=8080
```

Configure the frontend API URL in `Frontend/WebApplication/.env` (see `Frontend/WebApplication/.env.example`):

```env
VITE_API_BASE_URL=http://localhost:8080/api/
```

### Step 2: Start SQL Server 2022 & Backend API (Docker Compose)

Start the services in order (`docker-compose.yml` waits for `sqlserver` healthcheck before starting `api`):

```bash
docker compose up -d --build
```

Verify containers are healthy:

```bash
docker compose ps
```

- **Local SQL Server:** `localhost,14333` (Database: `DrivingLicense`)
- **Local Backend API:** `http://localhost:8080/api/` (Swagger: `http://localhost:8080/swagger`)

### Step 3: Initialize & Seed the Local Database

The single canonical database rebuild and seed script is **[Others/DrivingLicense_Demo_Database.sql](Others/DrivingLicense_Demo_Database.sql)** (compatible with both SQL Server 2022 and Azure SQL Database).

> **DESTRUCTIVE OPERATION WARNING:** Running `Others/DrivingLicense_Demo_Database.sql` with `@ConfirmRebuild = 1` **permanently drops and recreates all 21 application tables** inside `[DrivingLicense]` and seeds fresh future-dated 2026–2027 demo data. **No automatic backup is performed.** Always verify the target database before executing.

1. Create the empty database `[DrivingLicense]` (if starting fresh on local Docker):
   ```bash
   docker exec -it driving-license-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$SA_PASSWORD" -C -Q "IF DB_ID('DrivingLicense') IS NULL CREATE DATABASE [DrivingLicense];"
   ```
2. Connect to `[DrivingLicense]` in VS Code MSSQL, SSMS, or Azure Data Studio on a single session.
3. Open `Others/DrivingLicense_Demo_Database.sql` and temporarily change line 28 from `DECLARE @ConfirmRebuild BIT = 0;` to `1` (**keep it `0` in Git**).
4. Execute the entire script in one run. All drops, DDL, seed inserts, and 23 integrity assertions run inside one atomic transaction (`SET XACT_ABORT ON` + `DemoRebuildTx`) and roll back cleanly on any error.
5. Confirm `[DEMO REBUILD] COMMITTED SUCCESSFULLY` and review the 23-column validation summary (`21` tables, `38` users, `9` active future courses, `54` course details, `9` theory classes, `19` practice classes, `600` questions, `10` tests, `0` bad FKs).
6. Revert `@ConfirmRebuild` back to `0` before closing.

### Step 4: Start the Frontend (Vite Dev Server)

```bash
cd Frontend/WebApplication
npm install
npm run dev
```

Open the local URL printed by Vite (default `http://localhost:5173`).

### Running Backend Without Docker (Optional)

If you have .NET 6 SDK installed locally and `ConnectionStrings:DefaultConnection` configured in `Backend/appsettings.Development.json` or environment variables:

```bash
cd Backend
dotnet restore
dotnet run
```

---

## 9. Local Setup vs. Azure Demo Environment

| Aspect | Local Docker Development | Azure Demo Environment |
|---|---|---|
| **Database** | Local container `driving-license-sqlserver` (`localhost,14333`) | Azure SQL Database (`DrivingLicense`, `EngineEdition = 5`) |
| **Backend API** | `http://localhost:8080/api/` via `docker-compose.yml` | Cloud-hosted ASP.NET Core API (configured via environment variables) |
| **Frontend** | `http://localhost:5173` via `npm run dev` | Static build (`npm run build`, Netlify config in `Frontend/WebApplication/netlify.toml`) |
| **DB Rebuild** | Same canonical `Others/DrivingLicense_Demo_Database.sql` | Same canonical script; run preflight `DB_NAME()` / `SERVERPROPERTY('ServerName')` / `EngineEdition` check first |

> Never commit Azure SQL passwords, connection strings, or `.env` files to Git.

---

## 10. Demo Accounts & Demonstration Guides

- **Demo Credentials:** See **[Account.txt](Account.txt)** for all seeded Admin, Staff, Mentor (Theory+Practice, Practice-only, Theory-only), and Member (Paid & Unpaid) accounts.
- **HR & Technical Lead Demo Script:** See **[WebsiteMainFlow.txt](WebsiteMainFlow.txt)** for the complete 10-step HR demo flow and technical architecture walkthrough.

---

## 11. Troubleshooting

- **Frontend cannot reach Backend API:** Verify `Frontend/WebApplication/.env` sets `VITE_API_BASE_URL=http://localhost:8080/api/` (with trailing slash) and restart `npm run dev`.
- **SQL script aborts immediately:** By design, `Others/DrivingLicense_Demo_Database.sql` aborts if `@ConfirmRebuild = 0` or if `DB_NAME() <> 'DrivingLicense'`.
- **"Không có học viên!" when creating theory lessons:** Theory lessons require at least 1 paid/enrolled Student in the course's theory class. Use Staff (`demo_staff_1`) to confirm a member's payment at `/quan-ly-thanh-vien` first, or test with course `1201B2` (which has 5 pre-enrolled students).
- **Admin cannot create News:** `dbo.News.staffID` has a foreign key to `dbo.Staff`, and Admin accounts do not have a Staff row. Log in as `demo_staff_1` to publish news.

---

## 12. Known Limitations & Future Improvements

### Current Limitations (Demo Scope)
- **Authentication:** Demo backend uses direct password comparison and `sessionStorage` role routing rather than hashed passwords + server-side JWT `[Authorize]` policies.
- **Offline Payment:** Tuition confirmation is a manual Staff workflow; no online payment gateway is integrated.
- **Question Bank UI:** `QuestionController.cs` has no CRUD endpoints yet; the 600 official B2 questions are managed via the SQL seed script.

### Planned Improvements
- Migrate authentication to ASP.NET Core Identity / JWT Bearer tokens with BCrypt/PBKDF2 password hashing and server-side `[Authorize(Roles = ...)]`.
- Add Question Bank CRUD APIs and Staff/Admin management UI.
- Add automated integration tests against containerized SQL Server and CI/CD pipelines.
