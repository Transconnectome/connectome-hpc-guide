# NHN B200 — Claude Code 사용자별 격리 셋업 (공유 OS 계정)

> 🟢 **2026-06-12 업데이트 — 대부분 불필요해짐**: NIPA에서 **사용자별 OS 계정 추가(가사용자)** 가 가능함이 확인됨.   
> OS 계정이 분리되면 `~/.claude` 도 계정마다 분리 → **본 문서의 `CLAUDE_CONFIG_DIR` 격리·`claude-me` wrapper 없이 각자 그냥 `claude` auth 하면 됨.**   
> 구성원 표준 안내는 [`MEMBER_ONBOARDING.md`](MEMBER_ONBOARDING.md) §6. **본 문서는 아래의 "단일 OS 계정을 여럿이 공유" 하는 예외 상황 fallback 으로만** 유지.

---

> **문제 (단일 OS 계정 공유 시에만 해당)**: 여러 lab 멤버가 **같은 OS 계정**(예: `snu_wnql`)으로 공유 컨테이너 접속 시, Claude Code 기본 config `~/.claude` 가 공유되어 **한 명이 로그인하면 다른 사람 credential을 덮어씀**.   
> **해결**: `CLAUDE_CONFIG_DIR` 환경변수로 사용자별 config/credential 분리 + headless `setup-token` 로그인 + wrapper 강제.   
> **근거**: Claude Code 공식 문서 (authentication / claude-directory / env-vars).   
> **연계**: [`folder_structure_notice.md`](folder_structure_notice.md) (connectome/<username> 작업공간)

---

## 0. 핵심 원리 (먼저 이해)

- Claude Code는 **config + credential + 세션 history**를 전부 `~/.claude/`(+ `~/.claude.json`)에 저장.
- `CLAUDE_CONFIG_DIR`를 설정하면 **그 경로로 전부 이동** — Linux headless에서 **credential(`.credentials.json`, 0600)도 그 디렉터리로 이동 보장**.
- → 사용자마다 `CLAUDE_CONFIG_DIR=$ROOT/connectome/<username>/.claude` 로 지정하면 **서로 절대 안 겹침**.
- **바이너리는 1개만 설치(공유), config만 분리** = 공식 권장 패턴. 사용자별 설치 불필요.

> ⚠️ 사용자가 "폴더에 claude 설치" 원했으나 — native installer는 `~/.local` 고정이라 폴더 지정 불가. **격리에 필요한 건 바이너리 분리가 아니라 config(`CLAUDE_CONFIG_DIR`) 분리**. 이게 실질적·공식적 답.

---

## 1. 🔴 가장 중요 — OS 계정 분리 여부 먼저 확인

| 상황 | 격리 수준 |
|---|---|
| **NHN이 사용자별 OS 계정 발급** (snu_wnql, snu_hdy, ...) | ✅ **완전 격리** — 각자 home의 `~/.claude` 자연 분리. 본 문서 불필요 (그냥 각자 로그인) |
| **단일 OS 계정(snu_wnql) 공유** | ⚠️ **CLAUDE_CONFIG_DIR로 "실수 방지" 격리** — 같은 UID라 파일권한(0600)이 서로 못 막음 (악의적 접근은 차단 못 함, 실수 덮어쓰기는 방지) |

🔴 **먼저 NHN(1551-3281)에 "워크스페이스 구성원별 OS 계정(가사용자) 발급 가능?" 문의.**
- 가능 → OS 계정 분리가 정석 (보안상 최선). 본 문서 §2~ 불필요.
- 불가 (단일 계정 공유) → 본 문서 CLAUDE_CONFIG_DIR 방식.

> 매뉴얼 §6.1 = 사용자 정보(user01/snu_wnql) 개별 존재 암시하나, 워크스페이스 공유 컨테이너에서 동일 OS 계정으로 묶일 수 있음 → 확인 필수.

---

## 2. 바이너리 설치 (관리자 1회, 공유)

공유 서버는 **고정 버전 + 자동 업데이트 OFF** 권장 (버전 흔들림 방지).

```bash
# 컨테이너에서 (gcsudo 필요할 수 있음)
curl -fsSL https://claude.ai/install.sh | bash       # ~/.local/bin/claude 설치
# 또는 npm: npm i -g @anthropic-ai/claude-code (sudo 비권장)

# 공용 경로로 심링크 (모든 사용자 PATH에서 접근)
gcsudo ln -sf ~/.local/bin/claude /usr/local/bin/claude   # 또는 /opt/claude/bin

claude --version   # 버전 확인 (고정 대상)
```

> 💡 컨테이너는 1.5개월 단기 + 재생성될 수 있음 → 가능하면 **custom 이미지(§7 NHN_deep_learning_guide)에 claude 포함**시키면 매번 설치 불필요. 또는 `$ROOT/shared/`에 설치본 두고 PATH 공유.

---

## 3. 사용자별 1회 셋업

각 멤버가 **본인 작업공간**에서 1회 실행 (아래 `claude_user_init.sh` 또는 수동):

### 수동 절차
```bash
export ME=snu_wnql                                   # 본인 계정명 (또는 식별자)
export CC_DIR="$ROOT/connectome/$ME/.claude"
mkdir -p "$CC_DIR"
chmod 700 "$ROOT/connectome/$ME"                     # 본인 폴더 잠금

# headless 로그인 토큰 발급 (구독 Pro/Max 기반, 1년 유효)
export CLAUDE_CONFIG_DIR="$CC_DIR"
claude setup-token
#   → 브라우저 없는 서버: 출력된 URL 을 로컬 브라우저로 인증
#     → 표시된 code 를 터미널에 paste → 토큰 출력됨
#   → 토큰을 본인 폴더에 저장 (어디에도 자동 저장 안 됨)
```

저장 (wrapper가 읽을 위치):
```bash
echo '<발급된_토큰>' > "$ROOT/connectome/$ME/.cc_token"
chmod 600 "$ROOT/connectome/$ME/.cc_token"
```

### 로그인 방식 3가지 (택1)
| 방식 | 설명 | 적합 |
|---|---|---|
| **`claude setup-token`** (권장) | 구독(Pro/Max/Team) 기반 1년 토큰 → `CLAUDE_CODE_OAUTH_TOKEN` | headless 서버 + 본인 구독 |
| OAuth `/login` paste | 첫 실행 시 URL 출력 → 로컬 브라우저 인증 → code paste | 대화형, 매번 |
| `ANTHROPIC_API_KEY` | Console API 종량 과금 (구독 아님) | API 키 보유자 |

---

## 4. Wrapper — 격리 강제 (맨손 claude 금지)

사용자별 wrapper를 본인 폴더에 두고 **wrapper만 실행**. CLAUDE_CONFIG_DIR/토큰을 자동 export → 실수로 남의 config 덮어쓰기 방지.

```bash
# $ROOT/connectome/<username>/claude-me  (chmod 700)
#!/usr/bin/env bash
ME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CLAUDE_CONFIG_DIR="$ME_DIR/.claude"
export CLAUDE_CODE_OAUTH_TOKEN="$(cat "$ME_DIR/.cc_token" 2>/dev/null)"
export DISABLE_AUTOUPDATER=1                          # 공유 서버 버전 고정
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1     # telemetry/autoupdate 일괄 off
exec claude "$@"
```

사용:
```bash
$ROOT/connectome/snu_wnql/claude-me        # 본인 wrapper로만 실행
# 편의 alias (본인 .bashrc):
alias cc="$ROOT/connectome/snu_wnql/claude-me"
```

> 🔴 규칙: **맨손 `claude` 직접 실행 금지** (CLAUDE_CONFIG_DIR 안 잡혀 ~/.claude 공유 = 충돌). 항상 본인 wrapper(`claude-me`/`cc`).

---

## 5. 검증

```bash
# 본인 wrapper 실행 후 config 위치 확인
$ROOT/connectome/$ME/claude-me --version
ls -la "$ROOT/connectome/$ME/.claude/"
#   .credentials.json (0600) + projects/ + settings 등이 여기 생성됐는지 확인
cat "$ROOT/connectome/$ME/.claude/.credentials.json" | head -c 50   # 토큰 격리 확인 (본인 것만)

# 다른 사용자 폴더와 분리됐는지
ls -la "$ROOT/connectome/"   # 각 username/.claude 독립
```

> ⚠️ 최상위 `.claude.json`(앱 state)이 `CLAUDE_CONFIG_DIR` 하위로 이동하는지는 공식 문서가 단언 안 함 → 첫 셋업 후 `ls -la $CLAUDE_CONFIG_DIR`로 토큰/state가 실제 그 폴더에 생겼는지 1회 확인 (credential은 이동 보장됨).

---

## 6. 한계 (정직)

- **같은 OS UID 공유의 본질적 한계**: 단일 OS 계정(snu_wnql)이면 파일 권한(0600)이 **동일 UID끼리는 서로 막지 못함** → CLAUDE_CONFIG_DIR 분리는 **"실수 덮어쓰기 방지" 수준**. 악의적 사용자가 남의 `.cc_token`을 읽는 것은 못 막음.
- **진짜 강한 격리 = OS 계정 분리** (§1). 이건 Claude Code 기능이 아니라 NHN OS 정책 영역.
- 토큰은 본인 구독 사용량을 소모 → 공유 금지 (각자 본인 토큰).
- ⚠️ 2026-06-15부터 구독 플랜의 `claude -p`/Agent SDK는 별도 Agent SDK credit 차감 (대화형 한도와 분리) — 비대화형 자동화 시 유의.

---

## 7. 사용자별 init 스크립트

`claude_user_init.sh` (각 멤버가 본인 계정명으로 1회 실행):
```bash
bash claude_user_init.sh snu_wnql
# → connectome/snu_wnql/.claude 생성 + wrapper(claude-me) 배치 + setup-token 안내
```

---

## 8. 요약 (한 줄)

**바이너리 시스템 1개(자동업데이트 off) + 사용자마다 `CLAUDE_CONFIG_DIR=$ROOT/connectome/<나>/.claude` + `claude setup-token`으로 본인 토큰 발급 → wrapper(`claude-me`)에서 export. 맨손 claude 금지.** 단, 같은 OS 계정이면 "실수 방지" 수준 — 강한 격리는 NHN에 OS 계정 분리 문의.
