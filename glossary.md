# Glossary — 사업·기관·자원 용어

> Cha lab (Transconnectome) HPC / AI 컴퓨팅 분야 용어 사전. 새 멤버 / AI agent 진입 시 first stop.

---

## 사업 / 프로그램

| 약어 | 풀이 | 비고 |
|---|---|---|
| **AICA** | AI 데이터센터 (인공지능산업융합사업단, 광주) | 분기별 정기모집 (상/하반기), HPC 트랙 1~3 |
| **NIPA** | 정보통신산업진흥원 (한국) | 고성능 컴퓨팅 지원 사업 |
| **INCITE** | Innovative and Novel Computational Impact on Theory and Experiment (US DOE) | 연 1회 (6월 마감), OLCF/ALCF leadership-class systems |
| **ALCC** | ASCR Leadership Computing Challenge (US DOE) | 연 1회 (1월 마감), INCITE 보완 |
| **APEX** | (AICA 관련) | 우리 lab은 2026에 reject |
| **NERSC** | National Energy Research Scientific Computing Center (US DOE) | LBNL 운영, 별도 allocation |

---

## 기관

| 약어 | 풀이 |
|---|---|
| **OLCF** | Oak Ridge Leadership Computing Facility (DOE) |
| **ALCF** | Argonne Leadership Computing Facility (DOE) |
| **NERSC** | (위) National Energy Research Scientific Computing Center (DOE LBNL) |
| **BNL** | Brookhaven National Laboratory (DOE) |
| **LBNL** | Lawrence Berkeley National Laboratory (DOE) |
| **ORNL** | Oak Ridge National Laboratory (DOE) |
| **ANL** | Argonne National Laboratory (DOE) |
| **NIPA** | (위) 정보통신산업진흥원 (한국) |
| **AICA** | (위) 인공지능산업융합사업단 (광주) |

---

## 시스템 / 하드웨어

| 이름 | 사양 / 위치 |
|---|---|
| **Frontier** | OLCF (ORNL) — exascale, AMD MI250X |
| **Aurora** | ALCF (ANL) — exascale, Intel GPU (Ponte Vecchio / Max series) |
| **Polaris** | ALCF (ANL) — pre-exascale, NVIDIA A100 |
| **Perlmutter** | NERSC (LBNL) — NVIDIA A100 |
| **Crusher** | OLCF (ORNL) — Frontier 전 단계 testbed |
| **node1 ~ node4** (lab) | Cha lab 서버 (96 CPU, 514GB RAM, RTX/GeForce GPU) — `servers/lab/` 참조 |
| **H100** | NVIDIA Hopper GPU (AICA 2/3트랙 또는 클라우드) |
| **A100** | NVIDIA Ampere GPU |
| **T4** | NVIDIA Turing GPU (저사양) |
| **BOW** | Bow IPU (Graphcore) |

---

## 단위 / 측정

| 단위 | 풀이 |
|---|---|
| **PF / PFLOPS** | PetaFLOPS = 10^15 FLOPS |
| **TF / TFLOPS** | TeraFLOPS = 10^12 FLOPS |
| **node-hr** | 노드 × 시간 (한 노드를 1시간 사용 = 1 node-hr) |
| **GPU-hr** | GPU × 시간 |
| **MFU** | Model FLOPs Utilization (achieved compute / peak compute) |
| **TB / TiB** | TeraByte (10^12) vs TebiByte (2^40, 약 10% 큼) |

### node-hour 산출 (INCITE proposal §3.1.3)

```
node-hours = total_FLOPs / (nodes × GPUs_per_node × FLOPS_per_GPU × MFU × 3600)
```

---

## 트랙 / 자원 구분

### AICA (2026 하반기)

| 트랙 | 자원 | 비고 |
|---|---|---|
| 1트랙 | T4*8 / A100*4 / A100*8 / H100*1/4/8 / BOW*8 | **2026 하반기 제외** (상반기 완료) |
| 2트랙 | HPC (1~6PF) | 발표평가 별도, 1PF 기준 640만원/월 |
| 3트랙 | H100*2 (134TF) | 서류만, 80만원/월 |

### INCITE

| 구분 | 자원 |
|---|---|
| Large award | 수십만 ~ 백만 node-hr |
| Renewal | 보통 1년 단위, 최대 3년 |

---

## Lab 약어 / 사람

| 약어 | 풀이 |
|---|---|
| **Cha lab** | 차지욱 교수 연구실 (서울대, Transconnectome) |
| **SNU** | Seoul National University |
| **PI** | Principal Investigator |
| **Co-PI** | Co-Principal Investigator |
| **TA** | Technical Assessment (INCITE 평가) |

---

## 기술 / 모델

| 약어 | 풀이 |
|---|---|
| **DIVER** | (Cha lab) channel-equivariant EEG foundation model (Han et al. 2025, arXiv:2507.14141) |
| **DIVER-CLIP** | DIVER + CLIP-style multimodal alignment |
| **SwiFT** | Swin 4D fMRI Transformer (Kim et al. NIPS 2023) |
| **SwiFT V2** | SwiFT 후속 (Cha lab 진행 중) |
| **BEACON-T** | (Cha lab) 별도 project — `Transconnectome/BEACON-T` repo |
| **EEG FM** | EEG Foundation Model (총칭) |
| **DiT** | Diffusion Transformer |
| **fMRI** | functional Magnetic Resonance Imaging |
| **EEG** | Electroencephalography |
| **iEEG** | intracranial EEG |
| **ECoG** | Electrocorticography |
| **MEG** | Magnetoencephalography |

---

## 운영 / 도구

| 약어 | 풀이 |
|---|---|
| **AIMS** | AI 사업관리 시스템 (AICA portal — aidc.atops.or.kr) |
| **SOPS** | Secrets OPerationS (Mozilla, secret 암호화 도구) |
| **age** | actually a great encryption (SOPS의 키 시스템 — public/private) |
| **Slurm** | 클러스터 job scheduler |
| **PBS** | 클러스터 job scheduler (Polaris 등) |
| **AIMS portal** | https://aidc.atops.or.kr/ |
| **OLCF portal** | https://my.olcf.ornl.gov/ |
| **ALCF portal** | https://accounts.alcf.anl.gov/ |

---

## 약어 사용 규칙

- 신규 약어 사용 시 본 glossary에 추가 (PR `[docs] glossary: add <abbr>`)
- 약어를 처음 본 멤버는 본 glossary 우선 확인 → 누락 시 PR
- AI agent는 사용자 prompt에 약어 등장 시 glossary 자동 조회 → 불명확 시 사용자에 확인
