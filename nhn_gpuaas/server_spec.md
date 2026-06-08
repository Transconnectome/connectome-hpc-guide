# NIPA B200 — 서버 스펙 (실측 기반)

> **출처**: 실제 컨테이너 `jubin-8node-test-2` (ID 16765) 상세 정보 + 생성 스크립트 (2026-06-05)   
> **사업**: NIPA 첨단 GPU 수시모집 5차 / NHN Cloud GPUaaS   
> **워크스페이스**: `<WORKSPACE>` (account `<WORKSPACE>`)   
> **서비스 기간**: 2026-06-05 ~ 07-20   
> **학습 가이드**: [`NHN_deep_learning_guide.md`](NHN_deep_learning_guide.md)

---

## 1. 컴퓨팅 노드 (B200)

| 항목 | 사양 |
|---|---|
| **GPU** | NVIDIA **B200** (Blackwell) × 8 / 노드 |
| GPU 메모리 | **180 GB / GPU** (실측 183,359 MiB) → 8-GPU 합 **1,440 GB** |
| GPU 통신 | **다중 GPU 통신 (Non-MIG)** — 8-GPU 시 **IB(InfiniBand) 연결** |
| 드라이버 / CUDA | Driver 580.95.05 / **CUDA 13.0** (런타임) |
| CPU | AMD **68 cores** (8-GPU 컨테이너 기준) |
| RAM | **2.0 TB** (8-GPU 컨테이너 기준) |
| OS | Ubuntu 24.04 |
| 노드 예시 | `<node>` (자원그룹 `<WORKSPACE>_dev`) |
| 배정 규모 | **B200 서버 8대** (사업 전체) |

---

## 2. GPU 할당 단위 (1~8 GPU 선택)

개별 컨테이너에서 **1~8 GPU 선택 가능**. 8-GPU 선택 시에만 **IB 연결** (노드 내 NVLink + 노드 간 InfiniBand).

| GPU 수 | CPU (cores) | App Mem | Shared Mem | GPU MEM | IB |
|---|---|---|---|---|---|
| 1 | 8 | 100 GB | 100 GB | 180 GB | — |
| 2 | 16 | 300 GB | 100 GB | 360 GB | — |
| 3 | 24 | 450 GB | 150 GB | 540 GB | — |
| 4 | 32 | 600 GB | 200 GB | 720 GB | — |
| 5 | 40 | 750 GB | 250 GB | 900 GB | — |
| 6 | 48 | 900 GB | 300 GB | 1080 GB | — |
| 7 | 56 | 1050 GB | 350 GB | 1260 GB | — |
| **8** | **68** | (합 **2.0 TB**) | | **1440 GB** | ✅ **IB** |

> 💡 분산학습(multi-node)·대용량 통신 필요 = **8-GPU + IB** 선택. 단일 노드 실험·downstream = 1~7 GPU로 자원 절약.   
> ⚠️ "총 컨테이너 생성 개수 ≥2" = 분산 컨테이너 (네트워크 연결된 컨테이너 집합).

---

## 3. 스케줄러 (Slurm)

컨테이너는 내부적으로 **Slurm job**으로 생성됨 (생성 스크립트 기준):

```bash
#SBATCH --job-name=<컨테이너명>
#SBATCH --nodes=1
#SBATCH --ntasks=68                          # CPU cores
#SBATCH --partition=<WORKSPACE>_dev         # 개발(dev) 파티션
#SBATCH --account=<WORKSPACE>
#SBATCH --gres=gpu:NVIDIA_B200:8             # GPU 타입:개수
#SBATCH --licenses=u_cpu_<user>@slurmdb:68,u_gpumem_<user>@slurmdb:1440,p_gpumem_<workspace>@slurmdb:1440
#SBATCH --nice=500
# 실행: /engrid/ensh/gpubin/run_ctnjob
```

| 항목 | 값 |
|---|---|
| 파티션 (dev) | `<WORKSPACE>_dev` |
| account | `<WORKSPACE>` |
| GPU gres | `gpu:NVIDIA_B200:8` |
| 라이선스 (8-GPU) | CPU 68, u_gpumem 1440, p_gpumem 1440 |

> 💡 라이선스 = 워크스페이스 전체 자원 풀. 여러 컨테이너 동시 생성 시 풀 내에서 분배 (예: 8-GPU 1개 = 풀 전부 / 1-GPU 8개 = 풀 분산).

---

## 4. 컨테이너 이미지 / S/W

### 최신 Base 이미지
| 항목 | 값 |
|---|---|
| 이미지명 | `rntier4-ngc-ubuntu2404-pytorch2512-vnc:v7` (Local, NGC 기반) |
| Python | **3.12.3** |
| PyTorch | **2.10** |
| CUDA | **13.1** (이미지) |
| VNC 포트 | 33000 |

### 설치 S/W (WEB 실행)
| S/W | 버전 | 서비스 포트 |
|---|---|---|
| JupyterLab | 4.5.1 | 8889 |
| VScode | 4.106.3 | 8081 |
| Tmux | 3 | — (터미널) |

> ⚠️ 이미지(CUDA 13.1) vs 런타임(`nvidia-smi` CUDA 13.0) 약간 차이 — 정상 (driver 호환 범위). PyTorch 2.10 = CUDA 13.x 빌드.

---

## 5. 저장공간

| 종류 | 컨테이너 내 경로 | 용도 | 비고 |
|---|---|---|---|
| 개인 | `/engrid/ensh_user` | 계정별 개인 작업 | 계정 전용 |
| **공유 (ROOT)** | `/NHNHOME/WORKSPACE/<WORKSPACE>` | 워크스페이스 구성원 공유 | **본 사업 기본 폴더** |
| (백엔드 실경로) | `/data<N>/repo/<uuid>/default/WORKSPACE/<WORKSPACE>/BASE` | Slurm chdir | 직접 접근 불필요 |
| 작업 스크립트 | `/내 워크스페이스/BASE/.gc/<job>_<ts>` | 컨테이너 생성 로그/스크립트 | `.gc/` |

- **할당 스토리지: 80 TB** (사업 배정 — 100TB 신청 대비 축소)
- ROOT 폴더 구조 + 사용자 공지: [`folder_structure_notice.md`](folder_structure_notice.md)

---

## 6. 접속 경로 (인가 IP 우회)

🔴 국가AI컴퓨팅자원 지원포털(aiinfrahub.kr)은 **인가된 공인 IP만 접근** 가능 (방화벽 등록 IP). 미등록 환경에서는:

- **랩서버(node1, 인가 IP 등록됨) 경유 SOCKS5 프록시** → 로컬 브라우저 → node1 IP로 출구 → NIPA web console 접속
  ```bash
  # 로컬 PC에서 랩서버 경유 SOCKS5 터널 (예)
  ssh -D 1080 -N <user>@<node1>
  # 브라우저(크롬) SOCKS5 프록시 = localhost:1080 설정 → aiinfrahub.kr 접속
  ```
- 또는 방화벽에 본인 출발지 공인 IP 직접 등록 요청 (`dl_aiinfra@aiinfra.dooray.com`, [`access.md`](access.md) §3) — CIDR /24 불가
- 컨테이너 내부 접속 (SSH/VScode): [`NHN_deep_learning_guide.md`](NHN_deep_learning_guide.md) §4

> 💡 node1 경유 프록시 = 신규 사용자 추가 시 방화벽 등록 없이도 즉시 포털 접근 가능 (단, node1 SSH 권한 필요).

---

## 7. 빠른 검증 명령 (컨테이너 접속 후)

```bash
nvidia-smi                          # B200 8장 + CUDA 13.0 확인
nvidia-smi --query-gpu=name,memory.total,memory.used --format=csv
nproc                               # CPU cores (68)
free -h                             # RAM (2.0TB)
df -ha | grep -E "engrid|NHNHOME"   # 저장공간
python -c "import torch; print(torch.__version__, torch.version.cuda, torch.cuda.device_count())"
# IB 확인 (8-GPU 컨테이너)
ibstat 2>/dev/null || ibv_devices 2>/dev/null || echo "IB tools 확인 (gcsudo 필요할 수 있음)"
nvidia-smi topo -m                  # GPU 간 연결 토폴로지 (NVLink/IB)
```

---

## 8. 변경 이력

| 날짜 | 내용 |
|---|---|
| 2026-06-05 | 실측 스펙 정리 (jubin-8node-test-2 컨테이너 기반) — B200×8/CPU68/2TB/IB, PyTorch2.10/CUDA13.1, Slurm |

*UI/스펙 변경 시 실제 컨테이너 상세 정보 재확인 + NHN 1551-3281.*
