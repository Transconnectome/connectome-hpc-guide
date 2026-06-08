#!/usr/bin/env bash
# setup_folders.sh — NIPA B200 공유 워크스페이스 폴더 골격 생성 (서버관리자 1회 실행)
# 실행 위치: NHN Cloud 컨테이너 내 (ROOT 접근 가능한 곳)
#
# 사용: bash setup_folders.sh

set -euo pipefail

ROOT="${ROOT:-/NHNHOME/WORKSPACE/<WORKSPACE>}"

if [ ! -d "$ROOT" ]; then
    echo "ERROR: ROOT not found: $ROOT" >&2
    echo "  컨테이너 내에서 실행하세요 (ROOT가 마운트된 환경)." >&2
    exit 1
fi

echo "=== NIPA B200 공유 폴더 골격 생성: $ROOT ==="

# 공유 데이터셋
mkdir -p "$ROOT/data/gard" "$ROOT/data/ukb" "$ROOT/data/hcp" "$ROOT/data/abcd"

# 개인 작업공간 부모 (각 사용자는 본인 것 생성)
mkdir -p "$ROOT/connectome"

# 공유 환경 / 체크포인트 / 공유
mkdir -p "$ROOT/envs" "$ROOT/checkpoints" "$ROOT/shared"

# 데이터 인벤토리 placeholder
if [ ! -f "$ROOT/data/INVENTORY.md" ]; then
    cat > "$ROOT/data/INVENTORY.md" << 'INV'
# 공유 데이터셋 인벤토리

| 데이터셋 | 용량 | 피험자 | modality | 라벨 | 비고 |
|---|---|---|---|---|---|
| gard | TODO | TODO | fMRI+임상 | 치매/MCI | 한국인 특화 |
| ukb  | TODO | TODO | fMRI | - | backbone |
| hcp  | TODO | TODO | fMRI | - | 고해상도 |
| abcd | TODO | TODO | fMRI | - | 발달 (80TB 한도 내) |

> du -sh 로 실측 후 갱신. 80TB 한도 모니터링: df -h <ROOT>
INV
fi

# ROOT README (폴더 규칙 요약)
if [ ! -f "$ROOT/README.md" ]; then
    cat > "$ROOT/README.md" << 'RM'
# NIPA B200 공유 워크스페이스

- data/<project>     공유 데이터셋 (읽기만, 수정금지)
- connectome/<user>  개인 작업공간 (본인만)
- envs/<env>         공유 conda/venv 환경
- checkpoints/<proj> 공유 모델 체크포인트
- shared/            공유 코드/스크립트

🔴 80TB 전원 공유. 개인 독점/타인폴더 수정 금지. 7/20 종료 전 백업 필수.
상세: 서버관리 repo servers/external/nipa/folder_structure_notice.md
RM
fi

echo ""
echo "✅ 생성 완료:"
find "$ROOT" -maxdepth 2 -type d | sort | sed "s|$ROOT|\$ROOT|"
echo ""
echo "다음: 각 사용자는 본인 작업공간 생성"
echo "  mkdir -p \$ROOT/connectome/\$USER/{code,bench,checkpoints}"
