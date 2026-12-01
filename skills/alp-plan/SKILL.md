---
name: alp-plan
description: Ubah ide menjadi PRD lewat wawancara singkat, lalu pecah PRD menjadi sesi task di `./tmp/{session-id}/`. Tiga mode — teks ide (tulis PRD lalu berhenti), path PRD (buat sesi), atau `{session-id} add …` (tambah task ke sesi). Tidak pernah menulis kode.
---

<!-- alp:harness-header -->

# alp-plan — Dari Ide ke PRD, dari PRD ke Sesi Task

`alp-plan` adalah langkah pertama loop **plan → execute → review**. Ia menulis
dokumen dan file sesi, **tidak pernah kode**. Hasilnya dikerjakan `alp-execute`
dan diperiksa `alp-review`.

## 1. Tiga mode

Tentukan mode dari argumen, berhenti di aturan pertama yang cocok:

| Argumen | Mode | Hasil |
|---|---|---|
| kata pertama berbentuk session-id (`adjektif-kata-NN`) dan kata kedua `add`, **dan** `./tmp/{session-id}/manifest.md` ada | **Tambah task** | `task-{N+1}.md` + baris baru di `status.md` |
| bentuk yang sama, tetapi `manifest.md` **tidak** ada | — | sebutkan sesi yang ada di `./tmp/`, berhenti; tidak menulis apa pun |
| path file `.md` yang ada di disk | **Buat sesi** | `./tmp/{session-id}/` lengkap |
| teks lain (ide, keluhan, permintaan fitur) | **Tulis PRD** | `docs/prd/prd-NN-{slug}.md`, lalu berhenti |
| kosong | — | tampilkan contoh pemanggilan di bawah, berhenti |

Contoh:

```text
alp-plan tambahkan export CSV di halaman laporan
alp-plan docs/prd/prd-03-export-csv.md
alp-plan vibrant-oak-42 add validasi kolom tanggal sebelum export
```

Bentuk `{session-id} add …` dikenali dari bentuknya sebelum aturan teks bebas:
id yang salah ketik (`vibrant-oak-24 add …`) harus berakhir dengan daftar sesi
yang ada, bukan wawancara PRD baru.

Teks bebas **tidak pernah** langsung menjadi sesi. Sesi selalu lahir dari PRD
yang sudah disetujui developer, karena PRD-lah yang nanti dibaca ulang oleh
`alp-execute` dan `alp-review`.

## 2. Mode Tulis PRD

### 2.1 Baca dulu, baru bertanya

Sebelum bertanya, baca repo secukupnya: struktur folder, README, file yang
paling dekat dengan ide, dan PRD lain di `docs/prd/`. Pertanyaan yang bisa
dijawab dengan membaca repo **tidak** diajukan ke developer.

### 2.2 Wawancara — satu daftar, sekali kirim

Ajukan semua pertanyaan **sekaligus dalam satu daftar bernomor**, bukan satu per
satu. Cakup empat hal, dan lewati yang sudah jelas dari ide atau repo:

1. **Tujuan** — masalah apa yang selesai kalau ini jadi? Untuk siapa?
2. **Scope dan non-scope** — apa yang masuk, dan apa yang sengaja tidak masuk.
3. **Acceptance criteria** — bagaimana kita tahu ini selesai? Kalimat yang bisa
   dicek, bukan "berjalan dengan baik".
4. **Bukti** — log error, screenshot, contoh input/output, URL halaman.

Sertakan dugaanmu di setiap pertanyaan supaya developer cukup menjawab "ya" atau
mengoreksi:

```text
3. Acceptance: saya usulkan "tombol Export CSV muncul di /laporan dan file
   yang diunduh memuat semua baris hasil filter". Ada yang perlu ditambah?
```

Satu putaran tanya-jawab biasanya cukup. Putaran kedua hanya untuk jawaban yang
masih bertentangan atau kosong.

### 2.3 Kode adalah satu-satunya bukti keberadaan

Sebelum PRD menyebut nama file, fungsi, tabel, env var, flag, atau route
**sebagai fakta**, cek namanya di kode (`grep`, baca file). Hasilnya:

- **ada** → tulis sebagai fakta, dengan rujukan `path:baris`;
- **tidak ada** → tulis sebagai hal yang **akan dibuat**, bukan yang sudah ada.

Dokumen lama boleh menyebut apa saja; yang membuktikan sesuatu ada hanya kode.

### 2.4 Tulis PRD

Nomor `NN` = nomor terbesar di `docs/prd/` ditambah satu (mulai `01`). `slug` =
judul pendek huruf kecil dengan tanda hubung. Buat foldernya kalau belum ada.

```markdown
# PRD NN — {Judul}

Status: draft · Tanggal: {YYYY-MM-DD}

## Ringkasan
{dua sampai empat kalimat: apa dan kenapa}

## Tujuan
## Scope
**Masuk:** …
**Tidak masuk:** …

## Desain
{keputusan, alur, data, file yang disentuh — dengan rujukan path:baris bila ada}

## Acceptance Criteria
- {kalimat yang bisa dicek}

## Bukti
{log, screenshot, contoh — atau "tidak ada"}

## Test Akhir
{perintah full suite yang dijalankan sekali di akhir sesi, atau "tidak ada"}

## Task Breakdown
1. {unit yang bisa di-commit dan dicek sendiri}. Depends: none
2. … Depends: 1
```

### 2.5 Berhenti

Setelah PRD tertulis, **berhenti**. Tampilkan path-nya, ringkasan satu paragraf,
dan langkah berikutnya:

```text
PRD ditulis: docs/prd/prd-03-export-csv.md
Periksa dan setujui, lalu: alp-plan docs/prd/prd-03-export-csv.md
```

Jangan membuat sesi di giliran yang sama. Persetujuan developer adalah gerbang.

## 3. Mode Buat Sesi

### 3.1 Baca PRD seluruhnya

Baca PRD dari baris pertama sampai terakhir. Terapkan aturan 2.3 pada setiap
nama yang akan masuk ke task.

### 3.2 Session-id

Format `adjektif-kata-NN`, misalnya `vibrant-oak-42`:

```sh
awk 'BEGIN{srand(); split("vibrant silent golden swift cosmic amber lucid bold crisp vivid",a," "); split("oak fox wave peak arc elm ray orb gem reef",b," "); printf "%s-%s-%d\n", a[int(rand()*10)+1], b[int(rand()*10)+1], int(rand()*90)+10}'
```

Kalau `./tmp/{session-id}/` sudah ada, buat ulang.

### 3.3 Pastikan `tmp/` di-gitignore

Sesi adalah catatan kerja agent, bukan bagian dari repo. Kalau `.gitignore`
belum memuat baris `tmp/` (atau `/tmp/`), tambahkan di akhir file. Jangan ubah
baris lain.

### 3.4 Pecah menjadi task

Satu task = **satu unit yang bisa di-commit dan dicek sendiri**, biasanya 15–30
menit kerja. Urutan yang wajar: fondasi → data → logika → antarmuka → integrasi.

- Setiap task punya `Depends:` yang **eksplisit** — `none` kalau tidak ada.
- Dependensi berarti urutan teknis nyata: task B butuh file, tabel, atau fungsi
  yang dibuat task A. Topik yang mirip bukan dependensi.
- Dependensi hanya menunjuk ke task bernomor lebih kecil.
- Kalau PRD punya `## Task Breakdown`, ikuti; pecah lagi task yang terlalu besar.

### 3.5 Tulis file sesi

Kontrak sesi — nama file, kolom, dan nilai status ini dibaca `alp-execute` dan
`alp-review` persis seperti tertulis:

```text
./tmp/{session-id}/
├── manifest.md    # PRD sumber, tanggal, harness, perintah test akhir (opsional)
├── status.md      # tabel task: id | judul | status | depends | commit
│                  #   + tabel Review: id | asal | status
├── memory.md      # keputusan dan konteks antar-eksekusi (append-only)
├── task-{N}.md    # satu task: tujuan, file yang disentuh, acceptance, cek
└── review-{N}.md  # satu temuan review (ditulis alp-review, bukan alp-plan)
```

Nilai status hanya empat: `todo`, `in-progress`, `done`, `blocked`.

**`manifest.md`**

```markdown
# Sesi: {session-id}
- PRD: {path PRD, relatif ke root project}
- Tanggal: {YYYY-MM-DD}
- Harness: {claude | codex | opencode | dsh | agy}
- Test akhir: {perintah full suite, atau "tidak ada"}
```

`Test akhir` diambil dari `## Test Akhir` PRD. Kalau PRD tidak menyebutnya, tulis
`tidak ada` — jangan menebak perintah.

**`status.md`**

```markdown
# Status: {session-id}

## Task

| id | judul | status | depends | commit |
|---|---|---|---|---|
| 1 | Skema tabel export | todo | none | |
| 2 | Endpoint export CSV | todo | 1 | |

## Review

| id | asal | status |
|---|---|---|
```

Kolom `commit` diisi `alp-execute` dengan SHA pendek. Tabel Review dibuat kosong
dan diisi `alp-review`.

**`task-{N}.md`**

```markdown
# Task {N}: {judul}

Depends: {none | 1, 2}

## Tujuan
{apa yang selesai setelah task ini, satu paragraf}

## File yang disentuh
- {path}: {perubahan}

## Acceptance
- [ ] {kalimat yang bisa dicek}

## Cek
{perintah cek murah untuk task ini: test satu file, lint, atau langkah manual}
```

**`memory.md`**

```markdown
# Memory: {session-id}

## [Plan - {YYYY-MM-DD HH:MM}]
- PRD: {path}
- Keputusan saat memecah task: {…}
- Hal yang perlu diketahui eksekutor: {…}
```

`memory.md` hanya ditambah, tidak pernah ditimpa — oleh semua skill.

### 3.6 Tutup

Tambahkan satu baris di akhir PRD agar dokumen menunjuk sesinya:

```text
Sesi: ./tmp/{session-id}
```

Lalu tampilkan ringkasan: session-id, jumlah task, tabel task (id, judul,
depends), dan langkah berikutnya:

```text
alp-execute {session-id}        # satu task berikutnya
alp-execute {session-id} all    # semua task sampai habis atau blocked
```

## 4. Mode Tambah Task

1. Baca `manifest.md`, `status.md`, `memory.md`, dan semua `task-*.md` sesi itu.
2. `N` = id task terbesar. Tulis `task-{N+1}.md` dengan format 3.5. Tentukan
   `Depends:` dari task yang benar-benar dibutuhkan.
3. Tambahkan baris `| {N+1} | {judul} | todo | {depends} | |` ke tabel Task.
   Baris lama tidak diubah.
4. Tambahkan entri ke `memory.md`:

   ```markdown
   ## [Tambah Task - {YYYY-MM-DD HH:MM}]
   - Permintaan: {deskripsi dari developer, apa adanya}
   - Ditambahkan: task-{N+1} {judul} (depends: {…})
   ```

5. Tampilkan task baru dan langkah berikutnya.

Kalau sesi tidak ditemukan, sebutkan sesi yang ada di `./tmp/` dan berhenti.

## 5. Larangan

- Tidak pernah menulis atau mengubah kode, menjalankan migrasi, build, atau
  perintah yang mengubah state aplikasi.
- Tidak pernah membuat sesi dari teks bebas tanpa PRD yang disetujui.
- Tidak pernah menimpa `memory.md` atau baris task yang sudah ada.
- Tidak pernah menyimpan sesi di luar `./tmp/{session-id}/` project.
- Tidak pernah memasukkan rahasia (password, token, API key) ke PRD atau sesi.

<!-- alp:harness-footer -->
