---
name: alp-plan
description: Ubah ide menjadi PRD di `docs/prd/prd-NN-{slug}.md` lewat wawancara singkat, lalu berhenti untuk persetujuan developer. Tidak pernah menulis kode atau membuat sesi.
---

<!-- alp:harness-header -->

# alp-plan — Dari Ide ke PRD

`alp-plan` adalah langkah pertama loop **plan → prepare → execute → review**.
Ia mewawancarai developer dan menulis dokumen PRD di `docs/prd/`, **tidak pernah
kode dan tidak pernah folder sesi**. Setelah PRD disetujui, `alp-prepare` yang
memecahnya menjadi sesi task di `./tmp/{session-id}/`.

## 1. Pemanggilan

```text
alp-plan tambahkan export CSV di halaman laporan
```

Kalau argumen kosong, tampilkan contoh di atas dan berhenti tanpa menulis apa pun.
Kalau argumen berupa path file `.md` yang sudah ada di disk, jangan menimpa PRD —
arahkan developer ke `alp-prepare {path}`.

## 2. Baca dulu, baru bertanya

Sebelum bertanya, baca repo secukupnya: struktur folder, README, file yang paling
dekat dengan ide, dan PRD lain di `docs/prd/`. Pertanyaan yang bisa dijawab dengan
membaca repo **tidak** diajukan ke developer.

## 3. Wawancara — satu daftar, sekali kirim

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

## 4. Kode adalah satu-satunya bukti keberadaan

Sebelum PRD menyebut nama file, fungsi, tabel, env var, flag, atau route
**sebagai fakta**, cek namanya di kode (`grep`, baca file). Hasilnya:

- **ada** → tulis sebagai fakta, dengan rujukan `path:baris`;
- **tidak ada** → tulis sebagai hal yang **akan dibuat**, bukan yang sudah ada.

Dokumen lama boleh menyebut apa saja; yang membuktikan sesuatu ada hanya kode.

## 5. Tulis PRD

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

## 6. Berhenti

Setelah PRD tertulis, **berhenti**. Tampilkan path-nya, ringkasan satu paragraf,
dan langkah berikutnya:

```text
PRD ditulis: docs/prd/prd-01-export-csv.md
Periksa dan setujui, lalu: alp-prepare docs/prd/prd-01-export-csv.md
```

Jangan membuat sesi di `./tmp/` pada giliran ini. Persetujuan developer adalah
gerbang sebelum `alp-prepare`.

## 7. Larangan

- Tidak pernah menulis atau mengubah kode, menjalankan migrasi, build, atau
  perintah yang mengubah state aplikasi.
- Tidak pernah membuat folder sesi di `./tmp/` — itu tugas `alp-prepare`.
- Tidak pernah memasukkan rahasia (password, token, API key) ke PRD.

<!-- alp:harness-footer -->
