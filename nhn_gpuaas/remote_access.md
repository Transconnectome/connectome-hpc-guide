# NIPA NHN Cloud — 원격 접속 가이드 (랩서버 경유 / 랩 밖 작업)

> **대상**: 서버관리자 + 사용자 (특히 랩 밖에서 일하는 경우)   
> **질문 배경**: "랩서버 Chrome 우회 = 랩서버 터미널에서 바로 NIPA로 접속해서 Jupyter/웹터미널/VSCode 쓰는 것?"   
> **연계**: [`access.md`](access.md) §1b (요약) · [`NHN_deep_learning_guide.md`](NHN_deep_learning_guide.md) §4 (컨테이너 접속)

---

## 0. 먼저 — "크롬 우회"의 정확한 의미 (오해 정정)

"랩서버 Chrome 우회"는 **랩서버 터미널에서 바로 접속**하는 게 아닙니다. 정확히는:

> **내 로컬 PC의 브라우저(Chrome)가 랩서버(node1)를 SOCKS5 프록시로 거쳐서** NIPA 포털·컨테이너 web에 접속하는 것.

```
[내 로컬 PC]            [랩서버 node1]          [NIPA NHN Cloud]
 Chrome 브라우저  ──SSH터널(SOCKS5)──►  node1 IP ──출구──►  aiinfrahub.kr
                                       (방화벽 인가 IP)      Jupyter/VSCode/웹터미널
```

### 왜 우회가 필요한가
- NIPA 포털(`aiinfrahub.kr`) + 컨테이너 web 접속은 **방화벽에 등록된 공인 IP만** 허용.
- **랩서버(node1)의 공인 IP가 방화벽에 인가**되어 있음.
- → 로컬 브라우저가 node1을 프록시로 쓰면, 출구 IP가 node1이 되어 **인가됨**.
- 🔴 **랩 밖(집/카페)에서도** node1에 SSH만 되면 동일하게 접속 가능 — 이게 핵심 장점.

### 접속 방식 2가지 (혼동 정리)
| 대상 | 방식 | 브라우저 필요? |
|---|---|---|
| **포털 web console** (컨테이너 생성/관리) | 로컬 브라우저 + node1 SOCKS 프록시 | ✅ 필요 |
| **Jupyter / VSCode / 웹터미널** (web) | 로컬 브라우저 + node1 SOCKS 프록시 (또는 외부 URL) | ✅ 필요 |
| **컨테이너 SSH / VSCode Remote-SSH** | 터미널 ssh (로컬 또는 node1에서) | ❌ CLI |

→ 정훈샘 질문 답: **"Jupyter/웹터미널/VSCode web 접속" = 맞습니다. 단 "랩서버 터미널에서 바로"가 아니라 "로컬 브라우저가 node1을 프록시로 거쳐서"입니다.** 컨테이너 SSH만 터미널에서 직접 가능.

---

## 1. 시나리오별 접속

### A. 랩 안 (랩 네트워크에서 작업)
- 랩 네트워크 자체가 인가 IP면 → 로컬 브라우저로 `aiinfrahub.kr` 직접 (프록시 불필요)
- 아니면 → 아래 B와 동일 (node1 프록시)
- 랩서버에 GUI 데스크탑(NoMachine/VNC)이 있으면 → 랩서버 데스크탑의 브라우저로 직접 (node1이 인가 IP)

### B. 랩 밖 (집 / 카페 / 외부) — 🔴 핵심
node1에 SSH만 되면 어디서든 NIPA 접속:

#### Step 1. 로컬 PC → node1 SOCKS5 터널
```bash
# macOS / Linux 터미널
ssh -D 1080 -N -C <user>@<node1_host>
#   -D 1080  : 로컬 1080 포트에 SOCKS5 프록시 오픈
#   -N       : 원격 명령 없이 터널만
#   -C       : 압축 (web 느릴 때)
#   백그라운드: 끝에 & 또는 -f 추가
```
```powershell
# Windows (PowerShell, OpenSSH 내장)
ssh -D 1080 -N -C <user>@<node1_host>
```

> 💡 node1 SSH 포트가 22가 아니면 `-p <port>` 추가. 키 인증이면 `-i <key>`.

##### 🟢 권장 — 토글 스크립트 + alias (매번 ssh 명령 외울 필요 없이)
[`nipa_proxy.sh`](nipa_proxy.sh) 를 개인 PC에 받아두고 alias로 `on/off/status/ip` 토글:
```bash
# 1) 스크립트 배치 (예: ~/bin)
mkdir -p ~/bin && cp nipa_proxy.sh ~/bin/ && chmod +x ~/bin/nipa_proxy.sh

# 2) ~/.ssh/config 에 경유 서버 등록 (alias 기본값 node1-server)
#    Host node1-server
#        HostName <랩서버 공인 IP>   # 관리자 문의
#        IdentityFile ~/.ssh/<key>
#        User <id>

# 3) alias 등록 (~/.zshrc 또는 ~/.bashrc)
echo "alias nipaproxy='bash ~/bin/nipa_proxy.sh'" >> ~/.zshrc && source ~/.zshrc
```
이후 어디서든:
```bash
nipaproxy on       # SOCKS5 터널 ON (localhost:1080)
nipaproxy ip       # 출구 IP 확인 (랩서버 IP 나와야 정상)
nipaproxy status   # 상태
nipaproxy off      # 종료
```
- 경유 서버/포트 바꾸려면: `NIPA_PROXY_HOST=<host> NIPA_PROXY_PORT=<port> nipaproxy on`
- keepalive·자동종료 옵션이 내장되어 끊김에 강함.

#### Step 2. 브라우저 프록시 설정 (Chrome)
**옵션 (가) 확장 SwitchyOmega / ZeroOmega — 도메인 자동전환** (🟢 권장):

> 핵심: **주소창 도메인에 따라 브라우저가 자동으로 node1 프록시 ↔ 직접연결을 전환.** NIPA 도메인만 node1 경유, 구글·깃헙 등 나머지는 평소대로 직접 → 한 브라우저에서 NIPA와 일반 작업 동시 가능.

1. Chrome 확장 **Proxy SwitchyOmega 3 (ZeroOmega)** 설치
2. **FixedProfile** 생성 (이름 예: `node1`): Scheme `SOCKS5`, Server `127.0.0.1`, Port `1080`, Bypass `127.0.0.1 / [::1] / localhost`
3. **Auto Switch** 프로필의 규칙(rule) 설정 — 아래 도메인은 위 프로필로, 나머지는 `direct`:

   | 도메인 패턴 | 프로필 | 용도 |
   |---|---|---|
   | `*.aiinfrahub.kr` | node1 | NIPA 포털 (컨테이너 생성/관리) |
   | `*.gpuhub.nhncloud.com` | node1 | 컨테이너 web (Jupyter/VSCode/웹터미널) |
   | (그 외 전부) | direct | 일반 인터넷 (영향 없음) |

4. Chrome 툴바 ZeroOmega 아이콘 → **Auto Switch** 선택 → 끝. 이후 NIPA 도메인 접속 시 자동 node1 경유.

**옵션 (나) 별도 Chrome 인스턴스** (전체 프록시):
```bash
# macOS — NIPA 전용 Chrome 창 (기존 Chrome과 분리)
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --proxy-server="socks5://localhost:1080" \
  --user-data-dir="/tmp/nipa-chrome" &
```
```powershell
# Windows
"C:\Program Files\Google\Chrome\Application\chrome.exe" ^
  --proxy-server="socks5://localhost:1080" ^
  --user-data-dir="%TEMP%\nipa-chrome"
```

#### Step 3. 포털 접속
- 프록시 적용된 브라우저로 `https://www.aiinfrahub.kr/` → 로그인 (NHN Auth ID + OTP) → GPU 콘솔
- 컨테이너 web S/W (Jupyter 8889 / VSCode 8081 / 웹터미널) → 포털에서 "연결" 클릭 → 브라우저로 열림 (프록시 경유)

---

## 2. 컨테이너 SSH / VSCode Remote-SSH (터미널, web 아님)

web이 아니라 코드 편집·CLI는 SSH 직접 (브라우저 불필요):

### node1 경유 점프 (랩 밖에서)
컨테이너 SSH도 인가 IP 필요할 수 있음 → node1을 **점프 호스트**로:
```bash
# 로컬 → node1 점프 → 컨테이너
ssh -J <user>@<node1_host> -i ./user01_key -p <컨테이너PORT> user01@<컨테이너HOST>
```
VSCode Remote-SSH config (점프):
```
Host nipa-b200
  HostName <컨테이너HOST>
  Port <컨테이너PORT>
  User user01
  IdentityFile ~/.ssh/user01_key
  ProxyJump <user>@<node1_host>      # node1 점프
  StrictHostKeyChecking no
  UserKnownHostsFile /dev/null
```

> 💡 컨테이너 SSH가 node1 없이 직접 되는지(컨테이너 host:port가 공개 Bastion인지)는 NHN 확인. 인가 IP 필요하면 ProxyJump node1.

---

## 3. 빠른 시작 (랩 밖, 1분)

```bash
# 1. 터널 (백그라운드)
ssh -fND 1080 -C <user>@<node1_host>

# 2. NIPA 전용 Chrome
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --proxy-server="socks5://localhost:1080" --user-data-dir="/tmp/nipa-chrome" &

# 3. 브라우저에서 https://www.aiinfrahub.kr/ 접속 → 로그인 → GPU 콘솔
```

종료:
```bash
pkill -f "ssh -fND 1080"        # 터널 종료
```

---

## 4. 검증 / 트러블슈팅

| 증상 | 확인 |
|---|---|
| 포털 접속 안 됨 ("인가된 사용자만") | 프록시 적용 확인. `curl --socks5 localhost:1080 https://ifconfig.me` → node1 공인 IP 나오는지 |
| 터널 연결 안 됨 | node1 SSH 되는지 (`ssh <user>@<node1>`), 포트/키 확인 |
| web 느림 | `-C` 압축 추가, 또는 외부 URL(포트 고정) 방식 |
| Jupyter 연결 끊김 | tmux로 학습 유지, 브라우저는 재접속 |

```bash
# 프록시 출구 IP 확인 (node1 IP여야 함)
curl --socks5-hostname localhost:1080 https://ifconfig.me
```

---

## 5. 대안 — 외부 URL (포트 고정, 프록시 없이)

컨테이너 생성 시 포트 고정 → Bastion 랜덤 매핑 외부 URL (예: `https://cl2.gpuhub.nhncloud.com:50173/...`). 단 이것도 방화벽 인가 IP 적용될 수 있음 → 확인. TensorBoard 등 학습 보조용 ([`NHN_deep_learning_guide.md`](NHN_deep_learning_guide.md) §8).

---

## 6. 요약 (정훈샘 답변용)

- **"크롬 우회" = 내 로컬 브라우저가 랩서버(node1, 인가 IP)를 SOCKS5 프록시로 거쳐 NIPA 접속.** ("랩서버 터미널에서 바로"가 아님)
- **랩 밖에서도 동일** — node1에 SSH만 되면 집/카페에서 포털·Jupyter·VSCode·웹터미널 다 됨.
- **3줄**: ① `ssh -fND 1080 -C <user>@<node1>` ② 프록시 Chrome ③ `aiinfrahub.kr` 접속.
- 컨테이너 **SSH/Remote-SSH는 터미널 직접** (필요시 `ProxyJump node1`), 나머지 web은 브라우저+프록시.

---

## 7. 변경 이력
| 날짜 | 내용 |
|---|---|
| 2026-06-05 | 랩서버 경유 SOCKS5 원격 접속 가이드 (정훈샘 질문 답 — 크롬 우회 정의 + 랩 밖 작업) |
