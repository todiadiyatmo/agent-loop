<!-- alp:harness-header -->
## Harness: DeepSeek Harness (DSH) — memantau job `alp-job`

Tool `bash` DSH memakai parameter `timeoutMs`, satuan **milidetik**. Default-nya tidak
disebutkan, jadi **selalu kirim `timeoutMs` sendiri**: `timeoutMs: 320000` pada setiap
panggilan `alp-job wait` (jendela default 300 detik). Exit 75 berarti panggil `wait` lagi
pada id yang sama.
<!-- /alp:harness-header -->
