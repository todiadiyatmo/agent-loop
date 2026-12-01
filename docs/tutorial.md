# Tutorial: Membangun Sistem Gudang dengan `agent-loop`

Tutorial ini memandu kamu melewati seluruh loop **`alp-plan` → `alp-prepare` → `alp-execute` → `alp-review`** memakai studi kasus nyata: aplikasi web **Sistem Gudang** (Laravel 13 + Vue Starter Kit + Inertia + MySQL 8.4).

Semua langkah tutorial ini dikerjakan **langsung di dalam repo `agent-loop` ini**. Seluruh hasil kode aplikasi akan ditulis ke folder [`sample/`](../sample/) yang isinya sudah di-gitignore di `.gitignore`, sehingga latihanmu tidak mengotori repo utama.

## Konsep: Prompting → PRD → Sesi (X Step)

![Konsep prompting menjadi PRD, lalu PRD dipecah menjadi sesi berisi X step](images/tutorial-konsep-flow.svg)

Inti `agent-loop` adalah memisahkan **apa yang dibangun** (PRD) dari **urutan langkah pengerjaan** (sesi berisi X step di `./tmp/{session-id}/`):

1. **Prompting → PRD (`alp-plan`)**: ide kasar disaring lewat wawancara singkat menjadi satu dokumen PRD yang punya ERD, mockup 1 layar per gambar, acceptance criteria, dan garis besar task.
2. **PRD → Sesi (`alp-prepare`)**: PRD yang sudah disetujui dipecah menjadi folder sesi `./tmp/{session-id}/` dengan `task-1.md` .. `task-X.md` yang bisa kamu baca dan koreksi sebelum satu baris kode pun ditulis.
3. **Eksekusi & Review (`alp-execute` ↔ `alp-review`)**: agent mengerjakan step 1..X di `sample/`, lalu review mencari selisih dengan bukti `file:line`, dan execute memperbaiki temuan sampai bersih.

## Persiapan

1. Pastikan kamu berada di root repo `agent-loop` dan skill sudah terpasang (`bash install.sh`).
2. Pastikan prasyarat aplikasi Sistem Gudang sudah tersedia di mesinmu: PHP 8.x (`pdo_mysql`, `mbstring`, `xml`, `curl`, `zip`, `intl`, `bcmath`, `gd`), Composer, Node.js + npm, dan Docker + Docker Compose (atau MySQL 8 yang sudah berjalan).
3. Folder `sample/` sudah tersedia (kosong, hanya `.gitkeep`) dan seluruh isinya otomatis diabaikan oleh `.gitignore`. *(Opsional: jika kamu ingin mencatat commit per task khusus untuk proyek latihan, jalankan `git -C sample init`.)*

---

## Step A — Ideasi & Tulis PRD (`alp-plan`)

Di proyek nyata, semuanya dimulai dari ide kasar yang dilempar ke `alp-plan`. Contoh prompt ideasi untuk Sistem Gudang:

```text
/alp-plan Buat aplikasi Sistem Gudang di folder sample/ dengan Laravel 13 Vue Starter Kit (TypeScript, Inertia, Tailwind, shadcn-vue, Fortify) dan MySQL 8.4 via sample/docker/docker-compose-dev.yml. ERD: items (sku unik, name, unit) many-to-many ke storage_locations (code unik, name, description) lewat tabel pivot item_stocks (quantity min 0). Fitur: Master Barang, Master Lokasi, dan Penempatan Barang (pilih 1 lokasi + tambah baris barang & quantity dinamis). Semua aksi CRUD full-page navigation (bukan modal), URI create pakai /new, validasi 100% di Laravel Form Request, dan semua teks UI pakai lokalisasi id & en via Inertia shared props.
```

Saat dipanggil, `alp-plan` akan:

1. Membaca isi repo terlebih dahulu.
2. Mengajukan satu daftar pertanyaan singkat (tujuan, scope/non-scope, acceptance criteria, bukti) untuk mengunci detail yang belum tegas — misalnya perilaku `cascadeOnDelete`, unique constraint pivot, atau perilaku `sync` pada penempatan barang.
3. Menulis `docs/prd/prd-01-sistem-gudang.md` lalu **berhenti** agar kamu bisa membaca dan menyetujuinya.

### Simulasi hasil Step A (sudah di-commit di repo ini)

Supaya kamu bisa langsung melihat seperti apa hasil PRD yang rapi — lengkap dengan ERD dan 8 mockup SVG (1 SVG = 1 layar) — hasil Step A sudah kita siapkan dan commit di repo ini:

- PRD: [`docs/prd/prd-01-sistem-gudang.md`](prd/prd-01-sistem-gudang.md)
- ERD: [`docs/images/prd-01-erd.svg`](images/prd-01-erd.svg)
- 8 layar mockup: [`docs/images/prd-01-screen-*.svg`](images/)

Kamu tidak perlu menyalin file ke mana-mana — cukup baca PRD-nya untuk memahami kontraknya, lalu langsung lanjut ke Step B di repo ini juga.

---

## Step B — Pecah PRD menjadi Sesi Task (`alp-prepare`)

Dari root repo `agent-loop`, jalankan `alp-prepare` menunjuk langsung ke PRD 01:

```text
/alp-prepare docs/prd/prd-01-sistem-gudang.md
```

*(Di Codex atau DSH, panggil dengan teks: `pakai alp-prepare pada docs/prd/prd-01-sistem-gudang.md`.)*

`alp-prepare` tidak menulis kode sama sekali. Ia membaca PRD dari awal sampai akhir, memastikan `tmp/` ada di `.gitignore`, lalu membuat satu folder sesi di `./tmp/{session-id}/` (misalnya `./tmp/vibrant-oak-42/`) berisi **X step** (`task-1.md` .. `task-7.md`):

```text
./tmp/vibrant-oak-42/
├── manifest.md   # PRD sumber, tanggal, harness, perintah test akhir
├── status.md     # tabel Task (id, judul, status, depends, commit) & tabel Review
├── memory.md     # log keputusan & konteks antar-eksekusi (append-only)
├── task-1.md     # step 1: Setup Docker MySQL 8.4 & Laravel di sample/
├── task-2.md     # step 2: Migrasi, Model, Relasi & Seeder
├── task-3.md     # step 3: Lokalisasi id/en & Inertia shared props
├── task-4.md     # step 4: Master Barang CRUD
├── task-5.md     # step 5: Master Lokasi CRUD
├── task-6.md     # step 6: Penempatan Barang
└── task-7.md     # step 7: Navigasi & sample/README.md
```

### Baca dulu folder hasil generate sebelum eksekusi

Jangan langsung eksekusi tanpa memeriksa rencana. Buka `./tmp/{session-id}/` dan cek tiga hal:

1. **`status.md`** — apakah urutan step masuk akal (fondasi → skema/model → lokalisasi → CRUD → integrasi) dan kolom `depends` sudah tepat?
2. **`task-1.md` .. `task-7.md`** — apakah setiap task mengarah ke `sample/`, punya `Acceptance` yang bisa dicek, dan perintah `Cek` yang jelas?
3. **Ada yang kurang?** Tambahkan step baru kapan saja tanpa mengulang dari awal:

```text
/alp-prepare vibrant-oak-42 add tambahkan switcher bahasa id/en di header
```

---

## Step C — Eksekusi Task (`alp-execute`)

Setelah rencana di `./tmp/{session-id}/` terasa pas, kamu bisa memilih cara menjalankan `alp-execute`:

```text
/alp-execute vibrant-oak-42 all      # kerjakan semua unit sampai habis atau blocked
/alp-execute vibrant-oak-42 2        # kerjakan 2 unit berikutnya lalu berhenti (bisa juga 3)
/alp-execute vibrant-oak-42          # kerjakan 1 unit berikutnya lalu berhenti
/alp-execute vibrant-oak-42 task-1   # kerjakan 1 step tertentu
```

### Tips konteks: kerjakan per batch 2–3 unit (atau lewat subagent)

![Strategi eksekusi batch 2-3 unit dengan konteks segar lalu loop review](images/tutorial-batch-execute.svg)

Untuk sesi kecil (1–3 task), `alp-execute {id} all` sudah cukup. Namun untuk proyek 6–10+ task seperti Sistem Gudang, **konteks agent jauh lebih efektif dan akurat jika dikerjakan bertahap 2–2 atau 3–3** (`alp-execute vibrant-oak-42 2` atau `3`) di konteks baru — karena seluruh status dan catatan antar-step sudah tersimpan di disk (`status.md` dan `memory.md`), sehingga konteks boleh segar kembali tanpa kehilangan progres.

Kalau harness-mu mendukung agent/subagent (misalnya Claude Code, opencode, AGY, atau Codex), kamu juga bisa memberi satu perintah orkestrasi agar agent utama menjalankan batch di subagent baru secara berurutan sampai tuntas:

```text
Jalankan `alp-execute vibrant-oak-42 2` berulang lewat subagent/konteks baru sampai semua task selesai, lalu lakukan loop `alp-review vibrant-oak-42` → `alp-execute vibrant-oak-42 all` → `alp-review vibrant-oak-42` sampai 0 temuan.
```

Pada setiap step, `alp-execute` melakukan siklus yang sama:

1. Membaca `manifest.md`, `memory.md` (seluruhnya), `status.md`, dan PRD 01.
2. Menandai status step `in-progress`.
3. Mengerjakan kode di dalam `sample/` sesuai `task-N.md`, lalu menjalankan cek lokal (`php artisan migrate:fresh --seed`, `php artisan route:list`, `npm run build`).
4. Mencatat ringkasan, keputusan, dan catatan untuk step berikutnya ke `memory.md`, lalu menandai `status.md` menjadi `done`.

Jika sebuah step menemui hal yang butuh keputusan developer (misalnya PHP/Docker belum terpasang), step ditandai `blocked` dan mode `all` berhenti dengan laporan jelas.

---

## Step D — Review dan Eksekusi Ulang (`alp-review` → `alp-execute`)

Setelah task selesai (atau di tengah jalan setelah beberapa step `done`), jalankan `alp-review`:

```text
/alp-review vibrant-oak-42
```

`alp-review` **tidak pernah mengubah kode**. Ia memeriksa kode hasil kerja di `sample/` terhadap `docs/prd/prd-01-sistem-gudang.md` dan `task-*.md`, lalu mencatat setiap selisih yang punya bukti `file:line` — misalnya teks UI yang masih hard-coded di Vue, URI `/create` yang lupa diubah ke `/new`, atau validasi yang kurang di Form Request.

Setiap temuan ditulis sebagai:

- File `review-1.md`, `review-2.md`, dst. di `./tmp/vibrant-oak-42/`.
- Baris baru berstatus `todo` pada tabel `## Review` di `status.md`.

Untuk membereskan semua temuan itu, jalankan perintah yang sama lagi:

```text
/alp-execute vibrant-oak-42 all
```

`alp-execute` selalu memprioritaskan baris `Review` yang `todo` sebelum `Task`. Setelah itu, jalankan `/alp-review vibrant-oak-42` sekali lagi. Ketika semua task dan baris review berstatus `done` dan `alp-review` melaporkan **0 temuan baru**, loop selesai.

---

## Ringkasan perintah

| Langkah | Perintah | Hasil |
|---|---|---|
| Step A | `/alp-plan <deskripsi ide>` | `docs/prd/prd-01-sistem-gudang.md` (sudah di-commit sebagai simulasi) |
| Step B | `/alp-prepare docs/prd/prd-01-sistem-gudang.md` | `./tmp/{session-id}/` berisi X step (`task-1.md` .. `task-7.md`) |
| Step C | `/alp-execute {session-id} 2` (atau `3` / `all`) | Implementasi bertahap di `sample/` (disarankan 2–3 unit per konteks segar) |
| Step D | `/alp-review {session-id}` → `/alp-execute {session-id} all` | Temuan `file:line` (`review-*.md`) lalu perbaikan sampai 0 temuan |
