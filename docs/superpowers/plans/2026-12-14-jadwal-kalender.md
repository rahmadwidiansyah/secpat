# Jadwal Kalender Bulanan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ganti daftar jadwal dashboard dengan kalender bulanan; klik tanggal menampilkan jadwal aktifnya dan tombol + untuk menambah jadwal pada tanggal itu.

**Architecture:** Helper murni kalender (grid bulan, pengelompokan per tanggal, judul/tanggal Bahasa Indonesia) di file terpisah yang teruji unit; `ScheduleAdmin.vue` memakai helper itu, memuat jadwal per rentang grid bulan lewat API yang ada, dan memakai ulang modal/aksi yang ada. Eksekusi native di sesi ini (preferensi berjalan pengguna).

**Tech Stack:** Vue 3 + TypeScript + Vitest (dashboard), API Laravel yang ada (`/admin/schedules?from&to`).

**Spec:** `docs/superpowers/specs/2026-12-14-jadwal-kalender-design.md`

## Global Constraints
- Salinan pengguna Bahasa Indonesia; tidak menampilkan raw enum (label status dipetakan manusiawi).
- Jadwal dimuat per rentang tanggal grid yang tampil (`from`/`to`), bukan seluruh riwayat.
- Modal buat/ubah jadwal dan dialog konfirmasi yang ada dipakai ulang tanpa perubahan perilaku.

## Review Focus
- Bulan dengan 4/5/6 baris minggu (Februari pendek vs bulan mulai Minggu) — grid harus selalu kelipatan 7 dan mencakup seluruh bulan.
- Jadwal pada tanggal bulan tetangga (hari redup) harus tetap bisa diklik dan tampil di panel.
- Bulan kosong dan tanggal tanpa jadwal: panel menampilkan keadaan kosong, bukan error.
- Jadwal malam yang melewati tengah malam tetap mengelompok pada `duty_date`-nya.
- Perubahan bulan saat modal terbuka tidak boleh mengganti tanggal yang sedang diedit.

---

### Task 1: Helper kalender murni + tes

**Files:**
- Create: `apps/dashboard/src/pages/admin/scheduleCalendar.ts`
- Test: `apps/dashboard/src/pages/admin/scheduleCalendar.test.ts`

**Interfaces:**
- Produces: `buildMonthGrid(year:number, month:number, today:Date): CalendarCell[]` dengan `CalendarCell={date:string;y-m-d lokal,day:number,inMonth:boolean,isToday:boolean}`; `groupSchedulesByDate<T extends {duty_date:string}>(rows:T[]):Map<string,T[]>`; `shiftMonth(year:number, month:number, delta:number):{year:number,month:number}` (month 0-based); `monthTitle(year,month):string`; `formatDayHeading(dateStr:string):string` (cth. "Selasa, 15 Desember 2026").

- [ ] Step 1: Tulis tes gagal untuk grid (Des 2026 mulai Selasa → sel pertama Senin 30 Nov `inMonth=false`, panjang kelipatan 7, memuat 31 Des; Feb 2027), pengelompokan, shiftMonth lintas tahun, judul Indonesia.
- [ ] Step 2: Jalankan `npx vitest run src/pages/admin/scheduleCalendar.test.ts` — gagal (modul belum ada).
- [ ] Step 3: Implementasi helper murni (nama hari/bulan Indonesia hardcoded, tanggal lokal via `new Date(y,m,d)`).
- [ ] Step 4: Jalankan tes — lulus.

### Task 2: Redesain halaman ScheduleAdmin menjadi kalender

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`

**Interfaces:**
- Consumes: helper Task 1; `admin.list('/admin/schedules',{from,to,per_page:200})`; `todayLocalDate()` dari `lib/datetime`.
- Produces: halaman kalender + panel tanggal; `startCreate(date?:string)` membuka editor dengan `duty_date` terisi.

- [ ] Step 1: Ubah state: `cursor` bulan, `selectedDate`, muat rentang grid; `load()` memakai from/to grid.
- [ ] Step 2: Ganti template tabel dengan grid kalender + panel detail (jadwal aktif, expand penugasan, aksi terbit/batal/ubah/hapus, tombol +).
- [ ] Step 3: Perbaiki label status "Published" → "Terbit"; tombol topbar menjadi "Hari ini".
- [ ] Step 4: CSS grid kalender + panel (panel di bawah pada ≤960px).
- [ ] Step 5: Verifikasi `npx vue-tsc --noEmit` bersih dan suite penuh lulus; deploy dashboard.
