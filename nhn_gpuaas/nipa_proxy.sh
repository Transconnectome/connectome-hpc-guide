#!/usr/bin/env bash
# nipa_proxy.sh — NIPA 접속용 SOCKS5 프록시 (랩서버 경유) 토글 스크립트
#
# 내 PC 브라우저 트래픽만 랩서버(방화벽 인가 IP)를 SOCKS5 프록시로 태워서
# NIPA 포털(aiinfrahub.kr) / 컨테이너 web(*.gpuhub.nhncloud.com) 에 접속.
# 데스크톱 통째 스트리밍(NoMachine) 불필요 — 브라우저만 우회.
#
# ── 사전 준비 ────────────────────────────────────────────────
#   1) ~/.ssh/config 에 경유 서버 등록 (alias 기본값: node1-server)
#        Host node1-server
#            HostName <랩서버 공인 IP>     # 관리자에게 문의
#            IdentityFile ~/.ssh/<key>
#            User <id>
#   2) (선택) 브라우저 ZeroOmega 도메인 자동전환 — nipa_remote_access_guide.md §Step2
#
# ── 설정 (환경변수로 override) ───────────────────────────────
#   NIPA_PROXY_HOST  경유 서버 SSH alias/host  (기본: node1-server)
#   NIPA_PROXY_PORT  로컬 SOCKS5 포트          (기본: 1080)
#
# ── 사용 ─────────────────────────────────────────────────────
#   bash nipa_proxy.sh on       # SOCKS 터널 ON (localhost:1080)
#   bash nipa_proxy.sh off      # 종료
#   bash nipa_proxy.sh status   # 상태
#   bash nipa_proxy.sh ip       # 현재 경유(출구) IP — 랩서버 IP 나와야 정상
#
# ── alias 등록 (개인 터미널) ─────────────────────────────────
#   ~/.zshrc 또는 ~/.bashrc 에:
#       alias nipaproxy='bash ~/bin/nipa_proxy.sh'
#   이후:  nipaproxy on  /  nipaproxy ip  /  nipaproxy off

set -uo pipefail

PORT="${NIPA_PROXY_PORT:-1080}"
HOST="${NIPA_PROXY_HOST:-node1-server}"

PAT="ssh.*-D ?$PORT"   # -o 옵션이 중간에 있어도 매칭 (robust)

case "${1:-status}" in
  on)
    if pgrep -f "$PAT" >/dev/null; then echo "이미 실행 중 (localhost:$PORT)"; exit 0; fi
    # ServerAliveInterval: 간헐 끊김 대비 keepalive / ExitOnForwardFailure: 포워딩 실패 시 즉시 종료
    ssh -D "$PORT" -N -f \
        -o ServerAliveInterval=30 -o ServerAliveCountMax=3 -o ExitOnForwardFailure=yes "$HOST" \
      && echo "✅ SOCKS on → 브라우저 프록시: socks5://localhost:$PORT (원격 DNS는 socks5h)" \
      || echo "🔴 터널 실패 — 서버 도달 확인:  ssh $HOST hostname"
    ;;
  off)
    pkill -f "$PAT" && echo "SOCKS off" || echo "(실행 중 아님)"
    ;;
  status)
    pgrep -fl "$PAT" || echo "off"
    ;;
  ip)
    if ! pgrep -f "$PAT" >/dev/null; then echo "터널 off — 먼저 '$0 on'"; exit 1; fi
    curl -s --socks5-hostname "localhost:$PORT" --max-time 15 https://ipinfo.io/json 2>/dev/null \
      | grep -E '"ip"|"city"|"org"' || echo "IP 조회 실패"
    ;;
  *)
    echo "usage: nipa_proxy.sh on|off|status|ip   (env: NIPA_PROXY_HOST, NIPA_PROXY_PORT)"
    ;;
esac
