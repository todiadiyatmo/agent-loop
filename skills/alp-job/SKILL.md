---
name: alp-job
description: Jalankan perintah yang berjalan lama (full suite, E2E, build panjang, migrasi) sebagai proses lepas lewat CLI `~/.agent-loop/bin/alp-job`, lalu pantau di foreground sampai selesai. Pakai saat sebuah perintah kira-kira lebih dari satu menit, saat `wait` kembali exit 75, saat shell timeout memutus monitor, atau saat perlu `status|list|tail|kill|clean`.
---

<!-- alp:harness-header -->

# alp-job — Perintah Lama: Proses Lepas + Monitor Foreground

Perintah yang berjalan menit-menitan selalu lepas dari kendali agent: pid-nya
hilang bersama output tool yang tergulung, shell tool memotongnya di tengah
jalan, dan run kedua yang diluncurkan di sebelahnya merusak keduanya. `alp-job`
menutup ketiga masalah itu dengan satu CLI yang sama di semua harness.

CLI: `"$HOME/.agent-loop/bin/alp-job"`. Kalau file itu tidak ada, laporkan bahwa
agent-loop belum terpasang (`bash install.sh`) — jangan memasangnya sendiri.

## 1. Kapan memakainya

| Pakai `alp-job` | Jalankan biasa |
|---|---|
| perintah yang kira-kira lebih dari satu menit | lint, satu file test, `git diff` |
| full suite di akhir sesi (`alp-execute`) | test satu lane yang selesai dalam detik |
| durasinya tidak bisa kamu sebutkan | perintah yang durasinya jelas pendek |

**Tidak pernah `timeout N`.** Test yang dibunuh jam melewati cleanup-nya sendiri
(`trap EXIT`, `tearDown`, direktori sementara), dan sisanya merusak run
berikutnya. `alp-job` tidak membunuh apa pun karena waktu.

## 2. Perintah

```text
alp-job run    --session <s> --task <t> [--name <slug>] [--cwd <dir>] -- <perintah …>
alp-job wait   <id> [--timeout 300] [--every 10] [--tail 40] [--keep]
alp-job status <id>
alp-job tail   <id> [-n 40]
alp-job list   [--session <s>] [--running]
alp-job kill   <id>
alp-job clean  <id>
```

- Di dalam sesi: `--session {session-id} --task task-{N}` (atau `--task full-suite`).
- Di luar sesi: `--session adhoc --task {nama pekerjaan}`.
- `run` kembali dalam milidetik dan mencetak `{id}  pid {pid}  log {path}`.

## 3. Identitas job

`{id}` = `{session}-{task}-{slug perintah}`, tanpa timestamp. Contoh:
`alp-job run --session vibrant-oak-42 --task task-3 -- bash tests/smoke.sh`
menghasilkan id `vibrant-oak-42-task-3-smoke-sh`.

Karena id tidak memuat waktu, `run` kedua untuk unit dan perintah yang sama
**ditolak** (exit 3) selama yang pertama masih hidup. Itu disengaja. Tetapi CLI
hanya mengenali id yang identik: workload yang sama dengan `--name` lain akan
jalan dua kali. **Jangan pernah meluncurkan ulang dengan nama lain** — tunggu
yang pertama.

## 4. Jalur normal

```text
run ──► wait ──► exit 75? ──ya──► wait lagi (id sama)
                    │
                    tidak
                    ▼
               exit 0 → lulus, berkas job sudah dihapus
               exit 1 → gagal: baca tail, catat nama test yang gagal, lalu clean
               exit 4 → pid hilang tanpa hasil (dibunuh/crash/OOM): catat, lalu clean
```

1. `alp-job run --session S --task T -- PERINTAH` → catat id yang dicetak.
2. `alp-job wait ID` — **sebagai perintah tunggal**. Jangan `; echo $?`,
   `| tail`, atau `|| true`: itu menutupi exit code yang sebenarnya.
3. Baca baris `__EXIT__ N` dan exit code tool-nya. Hasil itulah buktinya.
4. Gagal → tulis nama test yang gagal ke catatan unit, lalu `alp-job clean ID`.

## 5. Tiga jam yang berbeda

Ketiganya berdiri sendiri; mengubah satu tidak mengubah yang lain.

| Jam | Satuan | Milik |
|---|---|---|
| timeout tool shell harness | lihat bagian harness di atas | harness |
| jendela `alp-job wait --timeout` | detik, default 300 | monitor |
| deadline aplikasi atau test | apa pun | workload |

Jendela `wait` habis → exit 75, **bukan** kegagalan dan bukan timeout job.
Timeout tool shell yang memutus `wait` juga bukan hasil: status job hanya belum
diketahui.

## 6. Exit code

| Kode | Arti | Langkah berikutnya |
|---|---|---|
| `0` | job berakhir 0 | lulus |
| `1` | job berakhir bukan 0 | catat kegagalan, `clean` |
| `2` | id tidak dikenal | periksa id dari `run` / `list` |
| `3` | penolakan: id masih hidup atau sedang diluncurkan launcher lain | `wait` id itu, jangan run kedua |
| `4` | pid hilang tanpa `.exit` | catat penyebab, `clean` |
| `64` | salah pakai | perbaiki argumen |
| `75` | jendela `wait` habis, job masih hidup | `wait` lagi, id sama |

`status` memakai kode yang sama: `running` (75), `exited 0` (0), `exited N` (1),
`killed` (4), `unknown` (2).

## 7. Recovery

- **Shell tool timeout saat `wait`** → perbaiki parameter timeout tool (lihat
  bagian harness), lalu `alp-job status ID`:
  `running` → `wait ID` lagi; `exited N` → baca hasilnya lewat `wait ID`;
  `killed` → catat sebagai kegagalan beserta penyebabnya.
- **`unknown`** bukan izin untuk menjalankan ulang. Cari dulu bukti bahwa
  hasilnya sudah dibaca atau dibersihkan (`list`, catatan sesi).
- **Sesi agent baru melanjutkan pekerjaan lama** → `alp-job list --running`
  dulu. Job yang masih hidup ditunggu, bukan disaingi.

## 8. Berkas job

Log, pid, exit, dan meta ada di `~/.agent-loop/log/`. Berkas hanya hidup selama
job berjalan atau kegagalannya belum dicatat:

- `wait` yang berakhir 0 menghapus berkasnya sendiri (`--keep` menahannya);
- yang gagal menyisakan berkas sampai `alp-job clean ID`.

Jadi `alp-job list` selalu berarti sesuatu: setiap baris adalah job yang masih
jalan atau hasil yang belum dicatat. Sebelum commit sebuah unit,
`alp-job list --session {session-id}` harus kosong.

Laporkan perintah dan baris `__EXIT__`, bukan path log — log lulus sudah dihapus.

## 9. `kill`

Hanya untuk job milik pekerjaanmu sendiri yang memang harus dihentikan (salah
perintah, tergantung). `kill` mengirim TERM ke grup proses job, menunggu
sampai **seluruh grup** kosong — bukan hanya wrapper — lalu KILL bila masih ada
anggota. Setelahnya `wait` mengembalikan 4; catat, lalu `clean`. Tidak pernah
`pkill` berdasarkan pola.

`kill` exit 1 berarti job **tidak** dilaporkan berhenti: grup masih punya
anggota setelah TERM dan KILL, atau wrapper sudah tidak bisa dibuktikan milik
job sementara grup ber-id itu masih berisi (tidak disinyal sama sekali).
Periksa dengan perintah `ps` yang dicetaknya sebelum `clean`.

## 10. Batas skill ini

- Hanya mengelola proses yang diluncurkan agent. Bukan untuk job bisnis
  aplikasi (queue, cron di kode project).
- Server dev dan watcher tidak pernah selesai: jangan `wait` mereka. Cek
  kesiapannya lewat port, dan hentikan dengan `kill` saat tidak dipakai lagi.

<!-- alp:harness-footer -->
