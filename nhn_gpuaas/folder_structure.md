# NIPA B200 — 공유 폴더 구조 + 사용자 공지

> **ROOT**: `/NHNHOME/WORKSPACE/<WORKSPACE>` (컨테이너 생성 시 기본 연결되는 공유 워크스페이스)   
> **대상**: 본 워크스페이스 사용자 전원 (Cha lab + 협력)   
> **할당**: 80 TB 공유 / 서비스 2026-06-05 ~ 07-20   
> **공지 작성**: 서버관리자 (최주빈)

---

## 1. 폴더 구조

```
$ROOT = /NHNHOME/WORKSPACE/<WORKSPACE>
├── README.md                  # 본 규칙 요약 (컨테이너에 배치)
│
├── data/                      # 🔵 공유 데이터셋 (읽기 위주, 수정 금지)
│   ├── gard/                  #   GARD 광주치매코호트 (한국인·치매)
│   ├── ukb/                   #   UK Biobank fMRI
│   ├── hcp/                   #   HCP
│   ├── abcd/                  #   ABCD (80TB 한도 내)
│   └── INVENTORY.md           #   데이터셋별 용량/피험자/라벨
│
├── connectome/                # 🟢 개인 작업공간 (username별)
│   └── <username>/            #   예: snu_wnql, ... (계정명)
│       ├── .claude/           #     Claude Code 격리 config/credential (CLAUDE_CONFIG_DIR)
│       ├── claude-me          #     본인 Claude wrapper (claude_per_user_setup.md)
│       ├── code/              #     개인 코드/repo
│       ├── bench/             #     실험 metric (server 관리 §실험세팅)
│       └── checkpoints/       #     개인 체크포인트
│
├── envs/                      # 🟡 공유 환경 (conda/venv) — 사용자 지정 $ROOT/<env_name> 묶음
│   └── <env_name>/           #   예: pytorch210, diver, swift_v2
│
├── checkpoints/               # 🟣 공유 체크포인트 (협업 모델, 대용량)
│   └── <project>/
│
└── shared/                    # ⚪ 공유 코드/스크립트/문서
```

> 💡 사용자 요청 3대 축 = `data/<project>` + `connectome/<username>` + `<env_name>`.   
> 환경(`<env_name>`)은 ROOT 직하 난립 방지를 위해 **`envs/<env_name>` 로 묶는 것을 권장**(원하면 ROOT 직하도 가능 — 합의).

---

## 2. 폴더별 규칙

| 폴더 | 권한 | 규칙 |
|---|---|---|
| `data/` | 공유, **읽기 위주** | 데이터셋 추가는 서버관리자 통해. 개인이 raw 수정/삭제 금지. 전처리 결과는 `connectome/<나>/` 또는 `data/<project>/derivatives/` |
| `connectome/<username>/` | **개인 전용** | 본인 폴더만 사용. 타인 폴더 수정 금지. 개인 코드/실험/체크포인트 |
| `envs/<env_name>/` | 공유 | 공유 conda/venv. 새 환경 생성 시 팀 공지 (중복 방지) |
| `checkpoints/<project>/` | 공유 | 협업 모델 체크포인트. 프로젝트명 하위 |
| `shared/` | 공유 | 공통 스크립트/유틸/문서 |

---

## 3. 🔴 80 TB 공유 — 용량 규칙

- **전체 80 TB를 사용자 전원이 공유**. 개인이 독점 금지.
- 큰 데이터/체크포인트는 정리 주기적으로. 불필요 파일 삭제.
- 용량 확인: `df -h /NHNHOME/WORKSPACE/<WORKSPACE>`
- 개인 용량 확인: `du -sh $ROOT/connectome/$USER`
- 🔴 80TB 임박 시 서버관리자 공지 → 정리 협조
- **종료(7/20) 전 각자 결과 백업** (lab 서버/NERSC). 종료 후 접근 불가.

---

## 4. 사용 예

```bash
# 환경변수 등록 (편의)
export ROOT=/NHNHOME/WORKSPACE/<WORKSPACE>
echo 'export ROOT=/NHNHOME/WORKSPACE/<WORKSPACE>' >> ~/.bashrc

# 개인 작업공간으로 이동
cd $ROOT/connectome/$USER     # $USER = 본인 계정 (예: snu_wnql)

# 공유 데이터 읽기
ls $ROOT/data/gard/

# 공유 환경 활성화 (예: conda)
source $ROOT/envs/pytorch210/bin/activate   # 또는 conda activate

# 개인 체크포인트 저장
python train.py --output_dir $ROOT/connectome/$USER/checkpoints/exp1/

# Claude Code (본인 격리 wrapper — claude_per_user_setup.md 참조)
$ROOT/connectome/$USER/claude-me
```

---

## 5. 셋업 스크립트

서버관리자가 1회 실행 (공유 골격 생성):

```bash
bash setup_folders.sh         # 본 디렉터리의 스크립트
```

각 사용자는 본인 작업공간만 생성:
```bash
mkdir -p $ROOT/connectome/$USER/{code,bench,checkpoints}
```

---

## 6. 공지문 (lab 멤버에 그대로 전달)

> 📢 **NIPA B200 서버 공유 폴더 안내**
>
> 안녕하세요. NIPA 첨단 GPU(B200) 서버 공유 폴더 구조를 안내드립니다.
>
> **기본 ROOT**: `/NHNHOME/WORKSPACE/<WORKSPACE>` (컨테이너 생성 시 자동 연결)
>
> **폴더 규칙**:
> - `$ROOT/data/<프로젝트>` — 공유 데이터셋 (gard/ukb/hcp/abcd). **읽기만**, 수정/삭제 금지
> - `$ROOT/connectome/<본인계정>` — **개인 작업공간**. 본인 폴더만 사용 (code/bench/checkpoints)
> - `$ROOT/envs/<환경명>` — 공유 conda/venv 환경
> - `$ROOT/checkpoints/<프로젝트>` — 공유 모델 체크포인트
> - `$ROOT/shared` — 공유 코드/스크립트
>
> **주의**:
> - 80TB를 전원이 공유합니다. 개인 독점 금지, 불필요 파일 정리 부탁드립니다.
> - 타인 `connectome/` 폴더 수정 금지.
> - **7/20 서비스 종료 전 각자 결과를 lab 서버 등에 백업**하세요 (종료 후 접근 불가).
> - 데이터셋 추가/환경 생성 시 서버관리자(최주빈)에게 알려주세요.
>
> 접속/학습 방법: 서버 관리 repo `servers/external/nipa/NHN_deep_learning_guide.md` 참고.

---

## 7. 변경 이력

| 날짜 | 내용 |
|---|---|
| 2026-06-05 | ROOT 폴더 구조 확정 (data/connectome/envs/checkpoints/shared) + 공지문 |
