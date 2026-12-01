---
name: alp-prepare
description: Pecah PRD menjadi sesi task di `./tmp/{session-id}/`, atau tambahkan task baru ke sesi yang sudah ada (`{session-id} add …`). Tidak pernah menulis kode.
---

<!-- alp:harness-header -->

# alp-prepare — Dari PRD ke Sesi Task

`alp-prepare` adalah langkah kedua loop **plan → prepare → execute → review**.
Ia membaca PRD yang sudah disetujui developer lalu membuat folder sesi task di
`./tmp/{session-id}/`, **tidak pernah menulis kode**. Hasilnya dikerjakan
`alp-execute` dan diperiksa `alp-review`.

## 1. Dua mode

Tentukan mode dari argumen, berhenti di aturan pertama yang cocok:

| Argumen | Mode | Hasil |
|---|---|---|
| kata pertama berbentuk session-id (`adjektif-kata-NN`) dan kata kedua `add`, **dan** `./tmp/{session-id}/manifest.md` ada | **Tambah task** | `task-{N+1}.md` + baris baru di `status.md` |
| bentuk yang sama, tetapi `manifest.md` **tidak** ada | — | sebutkan sesi yang ada di `./tmp/`, berhenti; tidak menulis apa pun |
| path file `.md` yang ada di disk | **Buat sesi** | `./tmp/{session-id}/` lengkap |
| teks lain atau kosong | — | tampilkan contoh pemanggilan di bawah (dan arahkan ide baru ke `alp-plan`), berhenti |

Contoh:

```text
alp-prepare docs/prd/prd-01-export-csv.md
alp-prepare vibrant-oak-42 add validasi kolom tanggal sebelum export
```

Bentuk `{session-id} add …` dikenali dari bentuknya sebelum aturan path: id yang
salah ketik (`vibrant-oak-24 add …`) harus berakhir dengan daftar sesi yang ada.
Sesi **selalu** lahir dari file PRD yang ada di disk — teks ide bebas harus
lewat `alp-plan` dulu.

## 2. Mode Buat Sesi

### 2.1 Baca PRD seluruhnya dan cek kode

Baca PRD dari baris pertama sampai terakhir. Sebelum menyebut nama file, fungsi,
tabel, env var, flag, atau route **sebagai fakta** di task, cek di kode (`grep`,
baca file):

- **ada** → tulis sebagai fakta, dengan rujukan `path:baris`;
- **tidak ada** → tulis sebagai hal yang **akan dibuat**, bukan yang sudah ada.

### 2.2 Session-id

Format `adjektif-kata-NN`, misalnya `vibrant-oak-42`:

```sh
awk 'BEGIN{srand(); split("vibrant silent golden swift cosmic amber lucid bold crisp vivid",a," "); split("oak fox wave peak arc elm ray orb gem reef",b," "); printf "%s-%s-%d\n", a[int(rand()*10)+1], b[int(rand()*10)+1], int(rand()*90)+10}'
```

Kalau `./tmp/{session-id}/` sudah ada, buat ulang.

### 2.3 Pastikan `tmp/` di-gitignore

Sesi adalah catatan kerja agent, bukan bagian dari repo. Kalau `.gitignore`
belum memuat baris `tmp/` (atau `/tmp/`), tambahkan di akhir file. Jangan ubah
baris lain.

### 2.4 Pecah menjadi task

Satu task = **satu unit yang bisa di-commit dan dicek sendiri**, biasanya 15–30
menit kerja. Urutan yang wajar: fondasi → data → logika → antarmuka → integrasi.

- Setiap task punya `Depends:` yang **eksplisit** — `none` kalau tidak ada.
- Dependensi berarti urutan teknis nyata: task B butuh file, tabel, atau fungsi
  yang dibuat task A. Topik yang mirip bukan dependensi.
- Dependensi hanya menunjuk ke task bernomor lebih kecil.
- Kalau PRD punya `## Task Breakdown`, ikuti; pecah lagi task yang terlalu besar.

### 2.5 Tulis file sesi

Kontrak sesi — nama file, kolom, dan nilai status ini dibaca `alp-execute` dan
`alp-review` persis seperti tertulis:

```text
./tmp/{session-id}/
├── manifest.md    # PRD sumber, tanggal, harness, perintah test akhir (opsional)
├── status.md      # tabel task: id | judul | status | depends | commit
│                  #   + tabel Review: id | asal | status
├── memory.md      # keputusan dan konteks antar-eksekusi (append-only)
├── task-{N}.md    # satu task: tujuan, file yang disentuh, acceptance, cek
└── review-{N}.md  # satu temuan review (ditulis alp-review, bukan alp-prepare)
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

## [Prepare - {YYYY-MM-DD HH:MM}]
- PRD: {path}
- Keputusan saat memecah task: {…}
- Hal yang perlu diketahui eksekutor: {…}
```

`memory.md` hanya ditambah, tidak pernah ditimpa — oleh semua skill.

### 2.6 Tutup

Tambahkan satu baris di akhir PRD agar dokumen menunjuk sesinya:

```text
Sesi: ./tmp/{session-id}
```

Lalu tampilkan ringkasan: session-id, path folder sesi (`./tmp/{session-id}/`),
jumlah task, tabel task (id, judul, depends), dan langkah berikutnya:

```text
Periksa isi ./tmp/{session-id}/, lalu:
alp-execute {session-id}        # satu task berikutnya
alp-execute {session-id} all    # semua task sampai habis atau blocked
```

## 3. Mode Tambah Task

1. Baca `manifest.md`, `status.md`, `memory.md`, dan semua `task-*.md` sesi itu.
2. `N` = id task terbesar. Tulis `task-{N+1}.md` dengan format 2.5. Tentukan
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

## 4. Larangan

- Tidak pernah menulis atau mengubah kode, menjalankan migrasi, build, atau
  perintah yang mengubah state aplikasi.
- Tidak pernah membuat sesi dari teks bebas tanpa file PRD di disk.
- Tidak pernah menimpa `memory.md` atau baris task yang sudah ada.
- Tidak pernah menyimpan sesi di luar `./tmp/{session-id}/` project.
- Tidak pernah memasukkan rahasia (password, token, API key) ke sesi.

<!-- alp:harness-footer -->
