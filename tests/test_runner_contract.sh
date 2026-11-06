#!/usr/bin/env bash
# 실제 골든과 Godot 실행 파일을 건드리지 않고 러너의 종료 계약을 검증한다.
set -eu
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
root="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$tmp/tests/golden" "$tmp/bin"
cp "$root/run.sh" "$tmp/tests/run.sh"

cat >"$tmp/bin/godot-stub" <<'EOF'
#!/usr/bin/env bash
set -eu
script= output=
while (( $# )); do
	case "$1" in
		-s) script="${2##*/}"; shift ;;
		--out=*) output="${1#--out=}" ;;
	esac
	shift
done
case "$script" in
	'') [[ "$SCENARIO" != preflight_nonzero ]] ;;
	trace.gd)
		case "$SCENARIO" in
			trace_nonzero) exit 7 ;;
			trace_missing) exit 0 ;;
		esac
		if command -v cygpath >/dev/null; then output="$(cygpath -u "$output")"; fi
		case "$SCENARIO" in
			trace_empty) : > "$output" ;;
			trace_diff|update|update_copy_partial|case_nonzero_with_success) printf 'new trace\n' > "$output" ;;
			*) printf 'golden trace\n' > "$output" ;;
		esac ;;
	test_desktop_scope.gd)
		case "$SCENARIO" in
			case_nonzero_with_success) echo 'FAILS 0'; exit 7 ;;
			case_missing_summary) exit 0 ;;
			case_failure_summary) echo 'FAILS 1'; exit 0 ;;
			*) echo 'FAILS 0' ;;
		esac ;;
	smoke.gd) echo 'smoke ok' ;;
	smoke_stages.gd) echo 'stages ok' ;;
	*) echo 'FAILS 0' ;;
esac
EOF

export REAL_TIMEOUT="$(command -v timeout)"
cat >"$tmp/bin/timeout" <<'EOF'
#!/usr/bin/env bash
if [[ "$SCENARIO" == case_timeout && "$*" == *test_desktop_scope.gd* ]]; then
	exit 124
fi
exec "$REAL_TIMEOUT" "$@"
EOF
export REAL_CP="$(command -v cp)"
cat >"$tmp/bin/cp" <<'EOF'
#!/usr/bin/env bash
if [[ "$SCENARIO" == update_copy_partial ]]; then
	if [[ "$1" == -- ]]; then shift; fi
	head -c 3 "$1" > "$2"
	exit 1
fi
exec "$REAL_CP" "$@"
EOF
chmod +x "$tmp/bin/godot-stub" "$tmp/bin/timeout" "$tmp/bin/cp"

golden="$tmp/tests/golden/trace.txt"
fails=0
run_case() {
	local scenario="$1" expected="$2" expected_trace="$3" status=0
	shift 3
	printf 'golden trace\n' > "$golden"
	SCENARIO="$scenario" GODOT="$tmp/bin/godot-stub" PATH="$tmp/bin:$PATH" \
		bash "$tmp/tests/run.sh" "$@" > "$tmp/result.log" 2>&1 || status=$?
	if [[ "$status" -ne "$expected" ]] || ! printf '%s\n' "$expected_trace" | cmp -s - "$golden"; then
		printf 'FAIL %s %s: expected exit %s and %s, got exit %s\n' "$scenario" "$*" "$expected" "$expected_trace" "$status"
		fails=$((fails + 1))
	else
		printf 'PASS %s %s\n' "$scenario" "$*"
	fi
}

run_case update_copy_partial 1 'golden trace' --update-trace
run_case ok 0 'golden trace'
for scenario in preflight_nonzero case_nonzero_with_success case_timeout case_missing_summary case_failure_summary trace_nonzero trace_missing trace_empty trace_diff; do
	run_case "$scenario" 1 'golden trace'
done
run_case update 0 'new trace' --update-trace
run_case case_nonzero_with_success 1 'golden trace' --update-trace
run_case trace_missing 1 'golden trace' --update-trace
run_case trace_empty 1 'golden trace' --update-trace
printf 'Runner contract: %d failed\n' "$fails"
exit "$((fails != 0))"
