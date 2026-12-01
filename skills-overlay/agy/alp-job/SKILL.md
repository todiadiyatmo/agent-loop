<!-- alp:harness-header -->
## Harness: Google Antigravity (AGY) — memantau job `alp-job`

Tool shell AGY adalah `run_command`. Ia **tidak** punya field `timeout` / `timeout_ms` /
`timeoutMs`; jangan mengirimnya. Kontraknya asinkron:

- `WaitMsBeforeAsync` — milidetik, `500`–`10000`; lewat dari itu proses pindah ke background.
- `NotificationTimeoutSeconds` — detik; AGY membangunkan agent setelah selang itu.

Pemakaian:

```text
run_command({CommandLine: '"$HOME/.agent-loop/bin/alp-job" run --session S --task T -- PERINTAH', WaitMsBeforeAsync: 5000})
run_command({CommandLine: '"$HOME/.agent-loop/bin/alp-job" wait ID', WaitMsBeforeAsync: 10000, NotificationTimeoutSeconds: 320})
```

Saat `wait` pindah ke background: **akhiri turn tanpa polling** — tanpa `sleep`, tanpa
timer, tanpa memanggil status berulang. AGY membangunkan agent saat task selesai. Exit 75
→ `wait ID` lagi pada id yang sama.
<!-- /alp:harness-header -->
