#!/usr/bin/env bash
# 헤드리스 테스트 전부 실행. 창이 뜨지 않는다.
# 사용: GODOT=<Godot 콘솔 실행 파일 경로> tests/run.sh [--update-trace]
#   예) GODOT="/c/Users/me/Godot/Godot_v4.7.2-stable_win64_console.exe" tests/run.sh
# 테스트 폴더에는 .gdignore 가 있어 Godot 가 가져오기·내보내기에 포함하지 않는다 (-s 로 절대 경로 실행).
# ONLY=rules|units|smoke1|smoke2|trace 를 주면 그 묶음만 돈다. 묶음 전부를 한꺼번에 돌리려면 tests/run_parallel.sh.
set -u
G="${GODOT:-godot}"
cd "$(dirname "$0")/.."
ROOT="$(pwd -W 2>/dev/null || pwd)"
fail=0
script_error='SCRIPT ERROR|Parse Error|Compile Error'

want() { [[ -z "${ONLY:-}" || "$ONLY" == "$1" ]]; }
case "${ONLY:-}" in ''|rules|units|smoke1|smoke2|trace) ;; *) echo "ONLY 값이 잘못됨: $ONLY"; exit 1 ;; esac
if [[ -n "${ONLY:-}" && "${1:-}" == --update-trace ]]; then
	echo '골든 갱신은 전체 검사로만 한다 (ONLY 와 함께 쓸 수 없음)'
	exit 1
fi

report_error() {
	local label="$1" status="$2" out="$3"
	printf '[ERROR] %s (exit=%s)\n' "$label" "$status"
	if [[ -n "$out" ]]; then printf '%s\n' "$out" | tail -12; fi
}

run() {
	local name="$1"; shift
	local out status=0 marker summary
	case "$name" in
		smoke.gd) marker='^smoke ok( |$)' ;;
		smoke_stages.gd) marker='^stages ok( |$)' ;;
		*) marker='(^|[[:space:]])FAILS [0-9]+[[:space:]]*$' ;;
	esac
	out="$(timeout 180 "$G" --headless --path "$ROOT" -s "$ROOT/tests/$name" "$@" 2>&1)" || status=$?
	summary="$(grep -E "$marker" <<< "$out" | tail -1)"
	if [[ "$status" -ne 0 || -z "$summary" ]] ||
		grep -qE "$script_error|^FAIL  |(^|[[:space:]])FAILS [1-9][0-9]*([[:space:]]|$)" <<< "$out"; then
		report_error "$name${*:+ $*}" "$status" "$out"
		fail=1
		return
	fi
	printf '[%s%s] %s\n' "$name" "${*:+ $*}" "$summary"
}

# 먼저 게임이 뜨는지 확인한다: 스크립트 오류로 메인 씬이 못 뜨면 테스트들이 끝나지 않고 시간 제한까지 매달리므로 바로 멈춘다
pre_status=0
pre="$(timeout 60 "$G" --headless --path "$ROOT" --quit-after 5 2>&1)" || pre_status=$?
if [[ "$pre_status" -ne 0 ]] || grep -qE "$script_error" <<< "$pre"; then
	report_error '게임이 로드되지 않음' "$pre_status" "$pre"
	exit 1
fi

if want rules; then
run test_rules.gd
run test_danger_cue.gd
run test_bird.gd
fi
if want units; then
run test_desktop_scope.gd
run test_profile_save.gd
run test_player_art.gd
run test_combat_art.gd
run test_observer_motion.gd
run test_title_motion.gd
run test_boss_hp_bar.gd
run test_ui.gd
run test_ui_input.gd
run test_audio.gd
fi
if want smoke1; then
run smoke.gd
run smoke_stages.gd
run smoke.gd -- --stage=1
run smoke_stages.gd -- --stage=1
run smoke.gd -- --stage=2
run smoke_stages.gd -- --stage=2
fi
if want smoke2; then
run smoke.gd -- --stage=3
run smoke_stages.gd -- --stage=3
run smoke.gd -- --stage=4
run smoke_stages.gd -- --stage=4
run smoke.gd -- --stage=5
run smoke_stages.gd -- --stage=5
run smoke.gd -- --stage=6
run smoke_stages.gd -- --stage=6
fi
if ! want trace; then exit "$fail"; fi

# 동작 궤적: 시드·입력을 고정해 4200 프레임 상태를 기록하고 tests/golden/trace.txt 와 비교한다.
# 수치·규칙을 의도적으로 바꿨다면 나머지 검사를 모두 통과한 뒤 --update-trace 로 갱신한다.
tmp="$(mktemp -d)" || exit 1
golden_stage=
cleanup() {
	if [[ -n "$golden_stage" ]]; then rm -f -- "$golden_stage"; fi
	rm -rf -- "$tmp"
}
trap cleanup EXIT
trace_dir="$(cd "$tmp" && (pwd -W 2>/dev/null || pwd))" || exit 1
trace_status=0
trace_out="$(timeout 300 "$G" --headless --path "$ROOT" -s "$ROOT/tests/trace.gd" -- --out="$trace_dir/trace.txt" 2>&1)" || trace_status=$?
trace="$tmp/trace.txt"
golden=tests/golden/trace.txt
if [[ "$trace_status" -ne 0 || ! -s "$trace" ]] || grep -qE "$script_error" <<< "$trace_out"; then
	report_error 'trace 실행 실패 또는 결과 파일 누락/비어 있음' "$trace_status" "$trace_out"
	exit 1
fi
if [[ "${1:-}" == --update-trace ]]; then
	if [[ "$fail" -ne 0 ]]; then
		echo '[trace] 검사 실패로 기준 갱신 중단'
		exit 1
	fi
	# 기존 골든을 비우기 전에 같은 디렉터리의 임시 파일에 복사를 끝낸다.
	golden_stage="$(mktemp "$golden.tmp.XXXXXX")" || exit 1
	cp -- "$trace" "$golden_stage" && mv -f -- "$golden_stage" "$golden" || exit 1
	golden_stage=
	echo "[trace] 기준 갱신"
elif cmp -s "$trace" "$golden"; then
	echo "[trace] 같음 (동작 변화 없음)"
else
	if [[ "$?" -eq 1 ]]; then
		echo "[trace] 달라짐: 첫 차이 $(diff "$trace" "$golden" | head -1) — 의도한 변경이면 --update-trace"
	else
		echo '[trace] 기준 파일을 비교할 수 없음'
	fi
	fail=1
fi
exit $fail
