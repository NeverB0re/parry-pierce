#!/usr/bin/env bash
# tests/run.sh 의 다섯 묶음을 동시에 돌린다. 검사 내용은 같고 시간만 짧다.
# 묶음마다 APPDATA 를 임시 폴더로 나눠 서로의 저장 파일과 사용자의 저장·설정을 건드리지 않는다.
# 사용: GODOT=<Godot 콘솔 실행 파일 경로> bash tests/run_parallel.sh
set -u
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)" || exit 1
trap 'rm -rf -- "$tmp"' EXIT
groups=(rules units smoke1 smoke2 trace)
pids=()
for g in "${groups[@]}"; do
	mkdir -p "$tmp/$g"
	data="$(cd "$tmp/$g" && (pwd -W 2>/dev/null || pwd))"
	ONLY="$g" APPDATA="$data" bash tests/run.sh > "$tmp/$g.log" 2>&1 &
	pids+=($!)
done
fail=0
for i in "${!groups[@]}"; do
	wait "${pids[$i]}" || { fail=1; echo "[FAIL] ${groups[$i]}"; }
	cat "$tmp/${groups[$i]}.log"
done
[[ "$fail" -eq 0 ]] && echo '전체 통과' || echo '실패 있음'
exit "$fail"
