#!/bin/bash
# PR review bot — review các PR đang mở bằng `claude -p` rồi comment lên PR.
# Env cần: ANTHROPIC_API_KEY, GH_TOKEN, REPO (owner/repo). Tùy chọn: MAX_BUDGET_USD.
set -e

REPO="${REPO:?Cần đặt REPO=owner/repo (vd trong agent.env)}"
MARKER="<!-- claude-review -->"
BUDGET="${MAX_BUDGET_USD:-0.50}"

# duyệt từng PR mở: lấy số PR + SHA commit head
gh pr list --repo "$REPO" --state open --json number,headRefOid \
  --jq '.[] | "\(.number) \(.headRefOid)"' | while read -r pr sha; do

  # đã review đúng commit head này chưa? (marker ẩn + sha trong comment của bot)
  if gh pr view "$pr" --repo "$REPO" --json comments --jq '.comments[].body' \
       | grep -qF "${MARKER}${sha}"; then
    echo "PR #$pr (@${sha:0:7}) đã review, bỏ qua."
    continue
  fi

  OUT=$(gh pr diff "$pr" --repo "$REPO" | claude -p --bare \
    --output-format json \
    --allowedTools "" \
    --max-budget-usd "$BUDGET" \
    "Review diff của PR này. Nêu bug, rủi ro, và góp ý cụ thể. Ngắn gọn, tiếng Việt.")

  # agent lỗi (hết budget / chưa login / ...) -> báo, đừng đăng nhầm lỗi lên PR
  if [ "$(echo "$OUT" | jq -r '.is_error')" = "true" ]; then
    echo "Lỗi review PR #$pr: $(echo "$OUT" | jq -r '.result')"
    continue
  fi

  REVIEW=$(echo "$OUT" | jq -r '.result')
  gh pr comment "$pr" --repo "$REPO" --body "${MARKER}${sha}
**[Auto-review]**
$REVIEW"
  echo "Đã review PR #$pr."
done
