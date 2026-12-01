---
name: alp-execute
description: Kerjakan sesi task di `./tmp/{session-id}/` yang dibuat alp-prepare — satu unit berikutnya, semua unit (`all`), atau satu task tertentu (`task-3`). Baris review yang `todo` dikerjakan lebih dulu. Setiap unit yang selesai menjadi tepat satu commit; tidak pernah push.
---

<!-- alp:harness-header -->

# alp-execute — Mengerjakan Sesi, Satu Unit Satu Commit

`alp-execute` adalah langkah ketiga loop **plan → prepare → execute → review**. Ia membaca
sesi yang ditulis `alp-prepare`, mengerjakan task dan baris review satu per satu,
dan meninggalkan jejak di `status.md`, `memory.md`, dan riwayat git.

## 1. Pemanggilan

| Bentuk | Yang dikerjakan |
|---|---|
| `alp-execute {session-id}` | **satu** unit berikutnya, lalu berhenti dan tawarkan lanjut |
| `alp-execute {session-id} {N}` | maksimal **`N` unit** berikutnya berurutan (mis. `2` atau `3`), lalu berhenti; cocok untuk menjaga konteks tetap segar |
| `alp-execute {session-id} all` | semua unit berurutan, tanpa bertanya, sampai habis atau ada `blocked` |
| `alp-execute {session-id} task-3` | hanya task 3 (dependensinya harus sudah `done`) |

Sesi dicari di `./tmp/{session-id}/`. Kalau `manifest.md` tidak ada di sana,
sebutkan sesi yang tersedia di `./tmp/` dan berhenti. Jangan mencari sesi di
folder project lain.

**Unit** adalah satu baris tabel Task atau satu baris tabel Review di
`status.md`. Keduanya diperlakukan sama: dibaca, dikerjakan, dicek, dicatat,
di-commit.

## 2. Baca dulu — setiap kali dipanggil

Urutan baca, sebelum memilih unit:

1. `manifest.md` — path PRD dan `Test akhir`.
2. `memory.md` — **seluruhnya**. Ini satu-satunya ingatan antar-eksekusi. Kalau
   satu hal dicatat lebih dari sekali, entri **terbaru** yang berlaku.
3. `status.md` — tabel Task dan tabel Review.
4. PRD — baca ulang supaya keputusan tetap selaras.
5. `git status --porcelain` dan `git log --oneline` — apa yang sudah di-commit,
   apa yang masih berubah di working tree. File berubah yang bukan milik unit
   mana pun adalah pekerjaan developer: **biarkan, jangan pernah di-stage**.
   Untuk unit yang **baru** dimulai, dua daftar ini adalah baseline-nya dan
   dicatat di entri `Mulai` (bagian 4, langkah 1):
   - **sudah di-stage**: `git diff --cached --name-only`;
   - **sudah berubah**: semua path di `git status --porcelain`.

   Untuk unit `in-progress` yang dilanjutkan, **jangan** mengambil daftar baru:
   perubahan yang sekarang ada sebagian adalah hasil unit itu sendiri. Pakai
   baseline dari entri `Mulai` terakhir unit tersebut. Tidak ada entri `Mulai`
   (unit dimulai versi lama) → kepemilikan tidak bisa dibuktikan: file yang
   berubah diperlakukan sebagai campuran (bagian 5), kecuali file baru yang
   jelas dibuat unit itu menurut catatannya.

## 3. Memilih unit berikutnya

Berhenti di aturan pertama yang menghasilkan unit:

1. Unit berstatus `in-progress` — eksekusi sebelumnya terputus. Lanjutkan dari
   apa yang sudah ada di working tree; jangan mulai dari nol. Kepemilikan file
   dinilai terhadap baseline di entri `Mulai` unit itu, bukan `git status`
   saat ini.
2. **Baris Review berstatus `todo`**, id terkecil dulu. Review didahulukan karena
   ia memperbaiki hasil task yang sudah dianggap selesai.
3. **Task berstatus `todo` yang semua `depends`-nya `done`**, id terkecil dulu.
4. Tidak ada lagi → kalau semua baris `done`, sesi selesai (lihat bagian 7);
   kalau masih ada baris `todo` tetapi tak satu pun bisa dikerjakan, laporkan
   rantai yang tertahan (task mana menunggu task `blocked` yang mana).

Unit `blocked` **tidak pernah** dipilih otomatis. Hanya developer yang
membukanya kembali (mengubah statusnya menjadi `todo`).

Mode `task-3`: lewati urutan di atas, tetapi **status task 3 tetap menentukan**:

| Status task 3 | Tindakan |
|---|---|
| `done` | laporkan "sudah selesai" beserta SHA di kolom `commit`; tidak ada perubahan file, status, atau commit |
| `blocked` | laporkan blocker dari entri `BLOCKED` terakhir di `memory.md`; tidak ada perubahan. Developer membukanya dengan mengubah status menjadi `todo` |
| `in-progress` | lanjutkan dari yang sudah tercatat di `memory.md` dan ada di working tree, dengan baseline dari entri `Mulai`-nya; jangan mengulang pekerjaan yang sudah ada |
| `todo` | kerjakan kalau semua `depends`-nya `done`; kalau belum, sebutkan yang kurang dan berhenti tanpa mengubah apa pun |

## 4. Siklus satu unit

Tampilkan dulu apa yang akan dikerjakan:

```text
──────────────────────────────────────
Unit    : task-3 — Endpoint export CSV
Status  : todo → in-progress
Depends : 1 ✓, 2 ✓
──────────────────────────────────────
```

Lalu:

1. **Tandai** — ubah status baris di `status.md` menjadi `in-progress`, lalu
   catat baseline unit di `memory.md` **sebelum menyentuh file apa pun**:

   ```markdown
   ## [Task {N} Mulai - {YYYY-MM-DD HH:MM}]
   - Sudah di-stage sebelum unit: {path…, atau "tidak ada"}
   - Sudah berubah sebelum unit: {path…, atau "tidak ada"}
   ```

   Untuk baris review: `## [Review {N} Mulai - …]`. Unit `in-progress` yang
   dilanjutkan tidak menulis entri `Mulai` baru.
2. **Baca** — `task-{N}.md` (atau `review-{N}.md`) seluruhnya, ditambah entri
   `memory.md` yang menyangkut file atau keputusan yang sama.
3. **Kerjakan** — ubah kode sesuai `## Tujuan` dan `## Acceptance`. Yang tidak
   diminta tidak dikerjakan. Kalau harus menyimpang dari task, catat alasannya.
4. **Cek murah** — hanya yang disentuh unit ini:
   - `git diff` untuk membaca ulang perubahanmu sendiri;
   - lint atau type-check pada file yang berubah, bila project punya;
   - test yang mencakup bagian yang disentuh, dengan filter (satu file, satu
     nama test) — **bukan** full suite;
   - perintah di `## Cek` task.
   Baca output sampai habis. Output terpotong bukan lulus. Perintah yang
   kira-kira lebih dari satu menit dijalankan lewat `alp-job` (lihat bagian 6).
   Kalau tidak ada test yang mencakupnya, tulis itu dan catat cek manual yang
   menggantikannya.
5. **Catat** — centang `## Acceptance` di file task yang terpenuhi, lalu tambahkan
   entri ke `memory.md`:

   ```markdown
   ## [Task {N} - {YYYY-MM-DD HH:MM}]
   - Dikerjakan: {ringkasan}
   - File: {path — perubahan, satu baris per file}
   - Keputusan: {pilihan dan alasannya, atau "tidak ada"}
   - Cek: {perintah} → {hasil, mis. "12 passed" / exit 0}
   - Untuk unit berikutnya: {hal yang perlu diketahui, atau "tidak ada"}
   ```

   Untuk baris review, judul entrinya `## [Review {N} - …]`.
6. **Commit** — lihat bagian 5.
7. **Tutup** — ubah status baris menjadi `done` dan isi kolom `commit` (tabel
   Task) dengan SHA pendek. Untuk baris review, ubah statusnya menjadi `done`
   dan ubah `## Status` di `review-{N}.md` menjadi `done — {sha}`.

## 5. Commit

- **Satu unit = tepat satu commit.** Jangan gabungkan dua unit.
- Commit **hanya** file yang dibuat, diubah, atau dihapus unit ini, dengan path
  eksplisit — baik di `git add` maupun di `git commit`:

  ```bash
  git add -- src/export/csv.ts tests/export/csv.test.ts
  git commit -m "{session-id} task-{N}: {judul}" -- src/export/csv.ts tests/export/csv.test.ts
  ```

  `git commit -- {path}` hanya mengambil path yang disebut. File lain yang
  sudah di-stage developer sebelum unit ini mulai tetap di index, tidak ikut
  commit, dan tidak di-unstage.
- **Milik unit** = file yang **tidak** ada di daftar "sudah berubah" entri
  `Mulai` unit ini dan memang tercantum di `## File yang disentuh` task (atau
  dibuat unit ini dan disebut di catatannya). File seperti itu di-commit,
  termasuk setelah unit dilanjutkan dari interupsi.
- **File yang sudah berubah sebelum unit mulai** (ada di entri `Mulai`) dan
  juga harus disentuh unit ini: perubahannya bercampur dengan pekerjaan
  developer, dan commit path itu akan membawa keduanya. Jangan commit campuran
  dan jangan membuang perubahan developer. Tandai unit `blocked` (bagian 8)
  dengan kebutuhan: developer meng-commit pekerjaannya sendiri dulu, lalu unit
  ini dilanjutkan.
- **File berubah yang tidak bisa diatribusikan** — tidak ada di baseline,
  tidak tercantum di task, tidak disebut di catatan unit: bukan milik unit.
  Jangan commit, jangan sentuh; sebutkan di laporan.
- **Periksa sesudah commit**: `git show --name-only --format= HEAD` harus sama
  persis dengan daftar file unit. Kalau ada file lain, laporkan sebagai
  kegagalan unit — jangan `reset` atau `revert` sendiri; developer yang
  memutuskan.

  Baris review: `git commit -m "{session-id} review-{N}: {judul}" -- {path…}`. `{judul}`
  diambil persis dari `status.md` (untuk review: dari judul `review-{N}.md`).
- **Tidak pernah** `git add .`, `git add -A`, atau `git commit` tanpa path —
  itu menyapu pekerjaan developer yang belum di-commit atau sudah di-stage.
- **Tidak pernah** `git push`, membuat atau pindah branch, `rebase`, `reset`,
  `stash`, `checkout`/`restore` pada file. Push adalah keputusan developer.
- File sesi di `./tmp/` di-gitignore dan tidak pernah ikut commit.
- Unit yang cek-nya masih merah **tidak** di-commit.

## 6. Perintah lama

Perintah yang kira-kira lebih dari satu menit — full suite, E2E, build panjang
— dijalankan lewat skill `alp-job`:

```bash
"$HOME/.agent-loop/bin/alp-job" run --session {session-id} --task task-{N} -- {perintah}
"$HOME/.agent-loop/bin/alp-job" wait {id}
```

Exit 75 berarti jendela `wait` habis sementara job masih hidup: panggil `wait`
lagi dengan id yang sama. Jangan pernah membungkus perintah dengan `timeout N`,
dan jangan meluncurkan run kedua di sebelah yang pertama.

## 7. Akhir sesi — full suite sekali

Syaratnya: **setiap** baris tabel Task dan **setiap** baris tabel Review
berstatus `done`. Satu baris saja yang `todo`, `in-progress`, atau `blocked` —
di tabel mana pun — berarti sesi belum selesai, dan full suite tidak berjalan.

- `Test akhir:` di `manifest.md` bernilai `tidak ada` → tidak ada yang dijalankan.
- Berisi perintah → bandingkan dulu dengan hasil sebelumnya. Ambil entri
  `## [Full Suite - …]` terbaru di `memory.md` dan SHA sekarang
  (`git rev-parse --short HEAD`):
  - `HEAD` sama dengan yang tercatat → **jangan jalankan ulang**; laporkan hasil
    yang tersimpan apa adanya. Tidak ada perubahan sejak suite itu.
  - belum ada entri, atau `HEAD` berbeda (ada commit baru, mis. dari baris
    review) → jalankan **sekali** lewat `alp-job` (`--task full-suite`), tunggu
    sampai selesai, lalu catat:

    ```markdown
    ## [Full Suite - {YYYY-MM-DD HH:MM}]
    - HEAD: {sha pendek}
    - Perintah: {perintah}
    - Hasil: __EXIT__ {N} · {ringkasan runner}
    - Gagal: {nama test, atau "tidak ada"}
    ```

Full suite yang merah **tidak** membuka ulang task yang sudah `done`. Hasilnya
bahan untuk `alp-review`, yang akan menuliskannya sebagai baris review.

Full suite tidak pernah dijalankan per unit — hanya di titik ini, dan hanya
kalau `manifest.md` menuliskannya.

## 8. Gagal dan `blocked`

Kegagalan yang bisa diperbaiki di dalam unit — test merah karena salah ketik,
asumsi yang keliru — diperbaiki di situ juga. Unit menjadi `blocked` hanya
kalau:

- butuh keputusan yang bukan milik agent (biaya, akses, kredensial, kebijakan
  produk), **atau**
- harus mengubah file yang sudah berisi perubahan developer sebelum unit mulai
  (bagian 5), **atau**
- sudah tiga kali dicoba dengan pendekatan berbeda dan tetap gagal.

Mencoba ulang dengan cara yang sama bukan percobaan baru. Kalau kamu tidak bisa
menyebut apa yang berbeda kali ini, tandai `blocked` sekarang.

Unit `blocked`:

1. status di `status.md` menjadi `blocked`;
2. **tidak** di-commit — perubahannya dibiarkan di working tree;
3. `memory.md` mendapat entri:

   ```markdown
   ## [Task {N} BLOCKED - {YYYY-MM-DD HH:MM}]
   - Error: {apa yang gagal, dengan pesan aslinya}
   - Sudah dicoba: {pendekatan 1, 2, 3}
   - Tertinggal di working tree: {path}
   - Yang dibutuhkan: {keputusan / akses / informasi apa, dari siapa}
   ```

4. mode `all` **berhenti** di sini dan melaporkannya.

## 9. Laporan

Setelah setiap unit:

```text
✓ task-3 selesai — Endpoint export CSV
  Commit : a1b2c3d — vibrant-oak-42 task-3: Endpoint export CSV
  Cek    : npm test -- tests/export → 12 passed
  Task   : 3/5 done · Review: 0/0
  Berikut: task-4 — Tombol export di halaman laporan
```

- Tanpa modifier: tanya apakah lanjut ke unit berikutnya.
- `{N}` (angka bulat ≥ 1, mis. `2` atau `3`): langsung lanjut tanpa bertanya sampai `N` unit selesai (atau habis / `blocked`), lalu berhenti dan laporkan sisa unit.
- `all`: langsung lanjut tanpa bertanya.
- Semua unit `done`: laporkan hasil full suite (bila ada), lalu sarankan
  `alp-review {session-id}`. Loop selesai ketika semua task dan
  review `done` dan review berikutnya tidak lagi menghasilkan baris baru.

## 10. Larangan

- Tidak pernah mengubah PRD atau file task selain mencentang acceptance.
- Tidak pernah menimpa `memory.md` — hanya menambah.
- Tidak pernah menjalankan full suite di tengah sesi.
- Tidak pernah `git push`, `git add .`, `git add -A`.
- Tidak pernah menghapus data, volume, atau database di luar folder project.

<!-- alp:harness-footer -->
