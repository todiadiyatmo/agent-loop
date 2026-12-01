<!-- alp:harness-header -->
## Harness: opencode — memantau job `alp-job`

Tool shell opencode memakai field `timeout`, satuan **milidetik**. Jendela `alp-job wait`
(default 300 detik) berdiri sendiri, jadi pakai `timeout: 320000` pada setiap panggilan `wait`.
Field lain (`timeoutMs`, `timeout_ms`) tidak dikenal opencode dan diabaikan diam-diam.

- `alp-job run` sudah detached: jangan bungkus dengan background native dan jangan
  `sleep` sebelum `wait` — langsung `wait ID`.
- Exit 75 → `wait ID` lagi dengan id yang sama, bukan `run` baru.
<!-- /alp:harness-header -->
