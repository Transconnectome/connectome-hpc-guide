#!/usr/bin/env bash
# claude_user_init.sh — 사용자별 Claude Code 격리 셋업 (공유 OS 계정)
# 각 멤버가 본인 계정명으로 1회 실행. CLAUDE_CONFIG_DIR 분리 + wrapper 생성.
#
# 사용: bash claude_user_init.sh <username>     (예: snu_wnql)
# 상세: claude_per_user_setup.md

set -euo pipefail

ROOT="${ROOT:-/NHNHOME/WORKSPACE/<WORKSPACE>}"
ME="${1:-}"

if [ -z "$ME" ]; then
    echo "사용법: bash claude_user_init.sh <username>  (예: snu_wnql)" >&2
    exit 1
fi

ME_DIR="$ROOT/connectome/$ME"
CC_DIR="$ME_DIR/.claude"

# claude 바이너리 확인
if ! command -v claude >/dev/null 2>&1; then
    echo "ERROR: claude 바이너리 없음. 관리자가 먼저 설치 필요 (claude_per_user_setup.md §2)." >&2
    exit 1
fi

echo "=== Claude Code 사용자 격리 셋업: $ME ==="
mkdir -p "$CC_DIR" "$ME_DIR/code" "$ME_DIR/bench" "$ME_DIR/checkpoints"
chmod 700 "$ME_DIR"
chmod 700 "$CC_DIR"

# wrapper 생성
cat > "$ME_DIR/claude-me" << 'WRAP'
#!/usr/bin/env bash
ME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CLAUDE_CONFIG_DIR="$ME_DIR/.claude"
export CLAUDE_CODE_OAUTH_TOKEN="$(cat "$ME_DIR/.cc_token" 2>/dev/null)"
export DISABLE_AUTOUPDATER=1
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
exec claude "$@"
WRAP
chmod 700 "$ME_DIR/claude-me"

echo ""
echo "✅ 생성 완료:"
echo "  CLAUDE_CONFIG_DIR : $CC_DIR"
echo "  wrapper           : $ME_DIR/claude-me"
echo ""
echo "다음 단계 (본인이 수동):"
echo "  1. 토큰 발급 (headless 로그인):"
echo "       export CLAUDE_CONFIG_DIR=\"$CC_DIR\""
echo "       claude setup-token        # URL → 로컬 브라우저 인증 → code paste → 토큰 출력"
echo "  2. 토큰 저장:"
echo "       echo '<발급토큰>' > \"$ME_DIR/.cc_token\" && chmod 600 \"$ME_DIR/.cc_token\""
echo "  3. 실행:"
echo "       $ME_DIR/claude-me         # 또는 alias cc=\"$ME_DIR/claude-me\""
echo ""
echo "🔴 맨손 'claude' 직접 실행 금지 — 반드시 본인 claude-me wrapper 사용 (config 충돌 방지)."
echo "⚠️ 같은 OS 계정 공유 시 '실수 방지' 수준. 강한 격리는 NHN에 OS 계정 분리 문의 (claude_per_user_setup.md §1)."
