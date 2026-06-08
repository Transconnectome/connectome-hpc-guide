# NHN Cloud GPUaaS — 딥러닝 학습 실전 가이드

> **출처**: `[NHN Cloud] GPUaaS 사용자 메뉴얼_v2.9(공공).pdf` (90쪽) 전체 정독 매뉴얼화   
> **대상**: NIPA 첨단 GPU B200 자원 사용자 (서버관리자 + 연구원)   
> **자원**: B200 서버 8대 / 2026-06-05 ~ 07-20 (1.5개월 단기)   
> **포털**: <https://www.aiinfrahub.kr/>   
> **사용자 매뉴얼 원본**: [`files/NHN_Cloud_GPUaaS_사용자매뉴얼_v2.9.pdf`](files/NHN_Cloud_GPUaaS_사용자매뉴얼_v2.9.pdf)   
> **접속 비밀번호/방화벽**: [`access.md`](access.md) (실제 값 = `secrets/nipa.enc.yaml` SOPS)

---

## 0. 한눈에 — 딥러닝 학습 전체 흐름

```
로그인(aiinfrahub.kr + OTP)
  → 프로젝트/워크스페이스 선택
  → 개발 컨테이너 생성 (이미지 → 자원[B200×N, IB] → 데이터 → 옵션)
  → 컨테이너 접속 (webTERM / SSH / VScode / JupyterLab)
  → 환경 확인 (nvidia-smi, df -ha, gcsudo su-)
  → 데이터 업로드 (개인 /engrid/ensh_user, 공유 /NHNHOME/WORKSPACE)
  → 학습 실행 (DDP/DeepSpeed 분산학습, FP8/BF16)
  → 모니터링 (GPU 모니터링 + TensorBoard 외부접근)
  → checkpoint 저장 + 7/20 종료 전 백업
```

> 🔴 **딥러닝 학습 = "개발 컨테이너 (Docker 기반)"** 사용. 서비스 컨테이너(K8s)는 추론/배포 운영용 (§9 참고만).

---

## 1. 로그인 (§2.1, §2.2)

1. <https://www.aiinfrahub.kr/> 접속 → 우측 상단 **로그인**
2. **로그인 인증 구분 = `NHN 클라우드`** 선택 → **Auth ID에 접수번호 입력** (예: `99-99-99-1234`)
   - ⚠️ 인가된 사용자만 접근 → **사전 방화벽 정책 요청 필요** (출발지 공인 IP 등록). 미등록 시 포털 접근 불가. 요청: `dl_aiinfra@aiinfra.dooray.com` ([`access.md`](access.md) §3)
3. **사용자 ID + 비밀번호** 입력 (NHN CLOUD 로그인 창)
4. **OTP (일회용 인증번호)** 입력
   - OTP 미등록 시: `사용자 지원 → OTP 설정 → QR코드` 를 authenticator app(예: Google Authenticator)으로 스캔 → 6자리 인증코드 등록
5. 상단 **`GPU 콘솔`** 메뉴 클릭 → GPU 자원 관리 화면

### 비밀번호 변경 (§6.2)
`사용자 지원 → 비밀번호 변경`. ⚠️ **영문 + 특수문자 각 1개 이상 포함** 필수. (운영기관 초기 PW는 첫 로그인 후 변경 권장)

---

## 2. 프로젝트 / 워크스페이스 선택 (§2.1, §2.3)

- Home 화면 **최상단 Select box**에서 **프로젝트** + **워크스페이스** 선택 (컨테이너를 수행할 단위)
- 좌측 메뉴: Home / 워크스페이스 목록 / 개발 컨테이너 시스템 / 서비스 컨테이너 시스템 / 컨테이너 이미지 / 정보 / 모니터링 / 사용자 지원
- 워크스페이스 목록 → 선택 → 상태/기간/구성원/디스크 사용량 확인

---

## 3. 개발 컨테이너 생성 (§3.1) — 4단계

`개발 컨테이너 시스템 → 새 컨테이너 생성`. 단계: **이미지 → 자원 → 데이터 → 옵션**.

### Step 1 — 이미지 선택
| 항목 | 설명 |
|---|---|
| 워크스페이스명 / 컨테이너명 | 식별자 |
| **컨테이너 복구 정책** | **수동복구**(장애 시 Recovery 버튼) / **자동복구**(장애 30분 후 자동, 복구될 때까지 시도) |
| 생성타입 | DockerImage |
| Base 이미지 저장소 | Local (검색 기능은 Local에서만 제공) |
| **Base 이미지** | 예: `rmtier4-ngc-ubuntu2204-tensorflow` / `rmtier4-ngc-ubuntu2404-pytorch2512-vnc` 등. Python 3.10.12, TensorFlow 2.16 / PyTorch 25.12, CUDA 12.6, 사용가능 S/W: JupyterLab 4.2.5, VScode 4.106.3, Tmux 3 |

> 💡 VNC 포함 이미지(`-vnc`)는 데스크탑(GUI) 접속 가능 (기본 VNC 포트 33000). PyTorch 학습은 `pytorch` 이미지 선택.

### Step 2 — 자원 선택 (B200)
컨테이너에 할당할 **CPU 개수 + GPU 개수 + IB 사용 여부**:

| CPU | App Mem | Shared Mem | GPU (B200) | GPU MEM |
|---|---|---|---|---|
| AMD 8 | 100GB | 100GB | 1개 | 180GB |
| AMD 16 | 300GB | 100GB | 2개 | 360GB |
| AMD 24 | 450GB | 150GB | 3개 | 540GB |
| AMD 32 | 600GB | 200GB | 4개 | 720GB |
| AMD 40 | 750GB | 250GB | 5개 | 900GB |
| AMD 48 | 900GB | 300GB | 6개 | 1080GB |
| AMD 56 | 1050GB | 350GB | 7개 | 1260GB |
| AMD 68 | 1200GB | 400GB | 8개 + **IB** | 1440GB |

- **총 컨테이너 생성 개수**:
  - **`1개` = 단일 컨테이너** (한 노드 내 GPU)
  - **`2개 이상` = 분산 컨테이너** (네트워크로 연결된 컨테이너 집합 = multi-node)
- **IB (InfiniBand)** = 노드 간 고속/저지연 네트워크. **분산 학습·대용량 전송 성능 향상**. multi-node 분산학습 시 IB 사용 권장.

> 💡 **B200 8대를 multi-node 분산학습으로 쓰려면**: 자원 spec에서 GPU 8개 + IB 사용 선택 + 총 컨테이너 개수 ≥2 (분산). 단일 노드 8-GPU면 1개.

### Step 3 — 데이터 선택 (작업 폴더 + 🔴 전송포트)
- **작업 폴더 (스토리지)**: 저장소 폴더 경로(Source) → 컨테이너 경로(Target) 매핑
  - 예: `/내워크스페이스/.../BASE` → `/NHNHOME/WORKSPACE/...`
- 🔴 **`접속&데이터 전송포트` (예: 30001) 체크 필수** — 체크 안 하면 **SSH 접근 불가능**
  - GPU 작업 서버로 Direct 전송 + 관리 서버(Bastion) 경유

### Step 4 — 옵션 입력
| 항목 | 설명 |
|---|---|
| 컨테이너 시작 명령 | 컨테이너 수행 시 시작될 명령 (선택) |
| 컨테이너 포트 (고정) | 호스트 포트 자동 + 컨테이너 포트 포워딩. **고정 시 start/rerun에도 유지** (범위 49002~55000) |
| 컨테이너 환경변수 | `[Env Name]=[Env Val]` 형식 |

→ 마지막 **상세정보 확인 → 생성** 버튼.

---

## 4. 컨테이너 접속 (§2.4) — 4가지 방법

생성 후 컨테이너가 **수행중** 상태가 되면 접속. 컨테이너 타일의 아이콘:
`ℹ️ 정보` / `⏹️ 중지` / `▶️ 데스크탑(VNC)` / `>_ 터미널`

### (A) 웹 터미널 (webTERM) — 가장 간단
컨테이너 타일 `>_` 클릭 → 브라우저 터미널 (Clunix Container Terminal). 별도 설정 불필요.

### (B) 데스크탑 (VNC) — GUI 필요 시
컨테이너 타일 `▶️` 클릭 → VNC 데스크탑. ⚠️ **VNC 이미지(`-vnc`)에서만** 가능.

### (C) Local SSH 접속
1. 컨테이너 정보 → **접속&데이터 전송 정보** → OS 선택 (Windows/Linux/Mac) → **키 다운로드** (패스워드 = 로그인 비밀번호)
   - ⚠️ Step 3에서 전송포트 체크해야 활성화됨
2. **키파일 권한 = 소유자만** 으로 변경:
   - macOS/Linux: `chmod 400 user01_key`
   - Windows: 속성 → 보안 → 고급 → 상속 해제 → 소유자만 추가
3. 키파일 경로로 이동 후 포털 제공 SSH 명령 실행:
   ```bash
   ssh -i ./user01_key -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no -p <PORT> user01@<HOST>
   ```

### (D) VScode Remote-SSH (개발 편의 — 권장)
1. VScode Extensions: **Remote-SSH** + **Dev Containers** 설치
2. `Ctrl+Shift+P` → `Remote-SSH: Open SSH Configuration File` → config 작성:
   ```
   Host nhn-b200
     HostName <서버 IP>
     IdentityFile "C:\key\user01_key"      # (Mac/Linux는 ~/.ssh/user01_key)
     UserKnownHostsFile nul                # (Mac/Linux: /dev/null)
     StrictHostKeyChecking no
     Port 55110                            # 포털에서 받은 포트
     User user01
   ```
3. Remote-SSH 옵션 (settings.json): `"remote.SSH.useExecServer": false`, `"remote.SSH.useLocalServer": true`
4. `Ctrl+Shift+P` → `Remote-SSH: Connect to Host` → 등록한 Host 선택

---

## 5. 환경 확인 + 관리자 권한 (§2.4, §3.2)

접속 후 webTERM/SSH에서:

```bash
# B200 GPU 확인 (8장, CUDA 13.0, Driver 580.95.05, 각 ~180GB)
nvidia-smi

# 저장공간 확인
df -ha
#   /engrid/ensh_user            ← 계정별 개인 저장공간
#   /NHNHOME/WORKSPACE/{워크스페이스명}  ← 사용자 간 공유 워크스페이스 저장공간

# 관리자(root) 권한 — sudo 비밀번호 미제공, gcsudo 사용
alias                  # gcsudo 사용 가능 여부 확인 (alias gcsudo='/engrid/ensh/gpubin/ctn_gcsudo')
gcsudo su -            # root 전환
#   ⚠️ ufw 등 OS 네트워크 설정 변경 명령은 제한됨
```

> 💡 컨테이너 내 alias: `dt`(데스크탑), `gctools`(SW Tool Info), `nvidia-smi`(GPU 프로세스 체크), `gcsudo`(root).

---

## 6. 데이터 업로드 / 저장 전략

| 저장공간 | 경로 | 용도 |
|---|---|---|
| **개인** | `/engrid/ensh_user` | 계정별 제공. 개인 코드/실험 |
| **공유** | `/NHNHOME/WORKSPACE/{워크스페이스명}` | 워크스페이스 구성원 공유. 데이터셋/체크포인트 공유 |

업로드 방법:
- **SFTP/RSYNC**: 컨테이너 정보 → 접속&데이터 전송 정보 → SFTP 또는 RSYNC 탭 (대용량 데이터)
  ```bash
  # 로컬 → 컨테이너 (rsync 예)
  rsync -avz -e "ssh -i ./user01_key -p <PORT>" ./dataset/ user01@<HOST>:/NHNHOME/WORKSPACE/<ws>/dataset/
  ```
- **JupyterLab 업로드**: 소용량 파일 (웹 UI)
- ⚠️ **1.5개월 단기** — 6/5 자원 받는 즉시 데이터 업로드 + 학습 시작. 데이터 전송에 시간 들 수 있으니 우선 처리.

---

## 7. 학습 실행

### S/W 실행 (§2.4) — 2가지
1. **웹에서**: 컨테이너 타일 클릭 → 실행 가능 S/W 목록 (JupyterLab/VScode/Tmux/TensorBoard) → ▶ 실행 → "연결" → 브라우저로 JupyterLab/VScode 연결
2. **터미널에서**: SSH/webTERM 접속 후 직접 명령어

### 분산학습 (multi-GPU / multi-node)
- lab 표준 = **PyTorch + DeepSpeed** (SwiFT/DIVER 경험)
- **B200 = FP8 native** (Blackwell) → FP8/BF16 mixed precision 활용 (H100 대비 throughput↑)
- 단일 노드 8-GPU:
  ```bash
  torchrun --nproc_per_node=8 train.py ...
  # 또는 deepspeed --num_gpus=8 train.py --deepspeed ds_config.json
  ```
- Multi-node 분산 (컨테이너 2개+, IB 사용):
  ```bash
  # DeepSpeed hostfile / torchrun --nnodes=N --node_rank=R --master_addr=... 구성
  # IB 활성 시 NCCL이 InfiniBand 자동 사용 (NCCL_IB_DISABLE=0)
  ```
- 장시간 학습은 **Tmux**로 세션 유지 (SSH 끊겨도 지속)

### Tmux 사용 (장시간 학습 권장)
```bash
tmux new -s train      # 세션 생성
# ... 학습 실행 ...
# Ctrl+b, d 로 detach (학습 계속됨)
tmux attach -t train   # 재접속
```

---

## 8. 모니터링 (§3.2)

### 웹 모니터링
컨테이너 정보 [ℹ️] → 탭:
- **CPU/MEM 모니터링**: CPU Usage / Memory Usage 그래프
- **GPU 모니터링** (GPU 컨테이너만): 노드별 GPU ID, Card(NVIDIA_B200), Util%, Memory Usage, Power Usage + 그래프
- **로그 / 스크립트 / 작업 목록**: 생성 로그, 작업 스크립트, 실행 S/W 목록 (다운로드 가능)

### TensorBoard (외부 접근, §2.4)
1. 컨테이너 생성 Step 4에서 컨테이너 포트 고정 할당 (TensorBoard 포트)
2. 포트 할당 시 Bastion 서버에서 랜덤 포트 매핑 → 복사 아이콘으로 외부 URL 획득
   - 예: `https://cl2.gpuhub.nhncloud.com:50173/...`
3. 컨테이너 내 TensorBoard 실행 → 외부 URL로 브라우저 접근
   ```bash
   tensorboard --logdir=./runs --host=0.0.0.0 --port=<컨테이너포트>
   ```
- ⚠️ 도메인/웹서버 설정 임의 변경 불가. **학습 보조 도구(TensorBoard 등) 목적만** 허용.

### 🔴 GPU 유휴 자동 해제 (중요 운영 주의)
> 컨테이너에 GPU 할당 후 **일정 시간 미사용 시 컨테이너가 중지 상태로 변경 + 자원 해제**됨.   
> 이 기능은 **기본 비활성화**되어 있으나, **사용을 원하면(=유휴 해제 끄려면) 관리자에게 문의**.   
> → 장시간 학습 중 GPU util 0이 지속되지 않도록 주의. 데이터 로딩 병목 등으로 GPU 놀면 자원 회수 위험.

---

## 9. 장애 복구 (§3.1)

| 방식 | 동작 |
|---|---|
| **수동 복구** | 장애 시 `Recovery Commit`(변경사항 유지) + `Recovery Start`(commit 이미지로 복구) 버튼 활성 |
| **자동 복구** | 장애 30분 후 자동. 노드 정상 복구 시 commit+즉시 / 안되면 마지막 commit 이미지를 **다른 노드로 재스케줄링** |

- 컨테이너 목록(§3.3)에서 개별 제어: `Remove`(중지+삭제), `Recovery Commit`, `Recovery Start`
- ⚠️ **개발 컨테이너는 그룹 단위 제어** (컨테이너 그룹 탭). 개별 제어는 [컨테이너 목록]에서.

---

## 10. 종료 (7/20) 전 백업 — 🔴 필수

서비스 종료 후 자원 회수 → **접근 불가**. 7/20 전 반드시:
- [ ] 모든 checkpoint + 모델 weight → lab 서버 / 외부 스토리지(NERSC 등) 백업
- [ ] 학습 로그 / wandb / TensorBoard event 보존
- [ ] 결과 정리 (논문/모델/metric) — 성과보고 대비 ([`README.md`](README.md) §6)
- [ ] (필요시) 개인 이미지 Export (§7.2)

---

## 11. Custom Docker 이미지 (§7) — 자체 환경 필요 시

기본 Base 이미지로 부족하면 custom 이미지:

| 방법 | 절차 |
|---|---|
| **방법 1: .tar 업로드** | 컨테이너 이미지 → BASE 하위 경로에 `.tar` 이미지 업로드. 🔴 **반드시 x86_64 아키텍처** (ARM 이미지는 B200 환경과 호환 안됨). 업로드 후 `dl_aiinfra@aiinfra.dooray.com`에 이미지 적용 요청 |
| **방법 2: Docker Hub URL** | Docker Hub 저장소 URL을 `dl_aiinfra@aiinfra.dooray.com`로 메일. Private Repo는 인증 정보도 함께 |

- **개인 이미지 등록 관리 (§7.2)**: 실행 환경 전체(파일+설정)를 Export → 다양한 시스템에서 재사용
- 💡 lab 기존 SwiFT/DIVER Docker 이미지가 x86_64면 .tar로 export 후 업로드 가능

---

## 12. API 활용 (§6.1)

`사용자 지원 → 사용자 정보`:
- **API Secret Key (생성)** + API Refresh Token + API Url 제공 → **프로그래밍 방식 컨테이너 제어 가능**
- 자동화(컨테이너 생성/학습 제출 스크립트) 시 활용. 상세 API: 좌측 메뉴 `API Guide v2` / `API Documentation`

---

## 13. 문의처

| 구분 | 연락처 | 영역 |
|---|---|---|
| 공급사 (NHN클라우드) | `dl_aiinfra@aiinfra.dooray.com` / **1551-3281** | GPU 할당, 클라우드 이용, 기술지원, 방화벽, 이미지 |
| 기술지원 시간 | 09:00~18:00 (장애는 상시) | — |
| 운영기관 (KAIT) | `gpu@kait.or.kr` / 02-580-0232 | 운영정책, 협약 |

---

## 부록 A — 빠른 체크리스트 (6/5 자원 할당 직후)

- [ ] 방화벽 허용 요청 완료 확인 (포털 접속 가능)
- [ ] aiinfrahub.kr 로그인 + OTP 등록
- [ ] 프로젝트/워크스페이스 선택
- [ ] 개발 컨테이너 생성 (PyTorch 이미지 + B200 8개 + IB + 전송포트 체크)
- [ ] SSH/VScode 접속 (키 chmod 400)
- [ ] `nvidia-smi` B200 8장 확인 + `df -ha` 저장공간 확인
- [ ] 데이터 업로드 (rsync → /NHNHOME/WORKSPACE)
- [ ] 분산학습 smoke run (1 step) → main run (Tmux)
- [ ] TensorBoard 포트 고정 + 외부 접근 설정
- [ ] GPU util 모니터링 (유휴 자동해제 주의 — 필요시 관리자 문의)

## 부록 B — 운영 주의 (한국어 깨짐 없는 사실 요약)

| 주의 | 내용 |
|---|---|
| 🔴 GPU 유휴 자동해제 | 미사용 시 컨테이너 중지+자원해제. 관리자 문의로 조정 |
| 🔴 1.5개월 단기 | 6/5~7/20. 즉시 시작 + 종료 전 백업 |
| 🔴 전송포트 체크 | Step 3에서 체크 안하면 SSH 불가 |
| 🔴 키파일 권한 | chmod 400 (소유자만) 안하면 SSH 거부 |
| 🔴 ARM 이미지 불가 | custom 이미지는 x86_64만 (B200 호스트) |
| 🔴 비밀번호 규칙 | 영문 + 특수문자 각 1개 이상 |
| 🟡 개발 컨테이너 그룹 제어 | 개별 제어는 컨테이너 목록에서 |
| 🟡 외부 접근 학습용만 | TensorBoard 등. 웹서버/도메인 임의 변경 불가 |

---

*본 가이드는 NHN Cloud GPUaaS 사용자 매뉴얼 v2.9 (90쪽) 전체 정독 기반. UI 변경 시 원본 PDF + 1551-3281 확인.*
