# review-agent

Bot tự review **các pull request đang mở** bằng `claude -p` rồi **comment thẳng lên PR**.
Không clone, không volume — chỉ gọi GitHub API qua `gh`. Repo private chỉ cần token.

## Cách hoạt động
`gh pr diff` (lấy diff qua API) → `claude -p` (review) → `gh pr comment` (đăng lên PR).
Idempotent: mỗi comment nhúng một marker ẩn + SHA commit head; lần sau gặp đúng SHA thì bỏ qua (có commit mới mới review lại). Chạy được bằng cron mà không spam.

## Yêu cầu (env)
| Biến | Bắt buộc | Ý nghĩa |
|------|----------|---------|
| `ANTHROPIC_API_KEY` | ✅ | Key API (trả-theo-lượt) |
| `GH_TOKEN` | ✅ | GitHub PAT — quyền đọc PR + comment (`repo`, hoặc fine-grained Pull requests: write) |
| `REPO` | ✅ | `owner/repo` cần review |
| `MAX_BUDGET_USD` | ⛔ (mặc định 0.50) | Trần chi phí mỗi lần chạy |

## Thiết lập
```bash
cp .env.example agent.env   # rồi điền giá trị thật (KHÔNG commit file này)
```

### Đẩy lên repo private trên GitHub (anh tự chạy)
```bash
git init && git add . && git commit -m "init review-agent"
gh repo create review-agent --private --source=. --push
```

### Chạy thử local
```bash
docker build -t review-agent .
docker run --rm --env-file agent.env review-agent
```
Kỳ vọng: in "Đã review PR #..." và comment xuất hiện trên PR. Chạy lại → "đã review, bỏ qua".

### Deploy lên VPS (cron, quét mỗi 15 phút)
```bash
# trên VPS: build image, đặt /home/deploy/agent.env (chmod 600), rồi:
crontab -e
```
```bash
*/15 * * * * docker run --rm --env-file /home/deploy/agent.env review-agent >> /home/deploy/agent.log 2>&1
```

## An toàn
- `--allowedTools ""` → agent chỉ đọc diff (qua stdin) rồi trả lời, **không đụng file nào**.
- `--max-budget-usd` → chặn cứng chi phí mỗi lần chạy.
- `--bare` → xác thực bằng `ANTHROPIC_API_KEY` (không đụng keychain/login).
- **Đừng commit** `agent.env` (đã có trong `.gitignore`).

> Đã kiểm chứng flag với Claude Code CLI v2.1.186. Lưu ý: `--max-turns` KHÔNG phải flag CLI (chỉ có trong Agent SDK) — dùng `--max-budget-usd`.
