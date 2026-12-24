extends RefCounted
## 플레이 기록: 한 판(시작 → 승리/기체 손실/재시작/종료)마다 JSON 한 개를 user://telemetry/ 에 남긴다.
## 텔레메트리 빌드(내보내기 기능 "telemetry", dev 빌드)는 실행 파일 옆 logs/<exe 이름>_log.md 에도 판마다 요약을 덧붙인다.
## 직접 플레이할 수 없는 개발 과정에서, 사용자가 이 파일을 보내 주면 수치·난이도를 데이터로 판단하기 위한 것.
## 헤드리스(테스트)에서는 기록하지 않는다.

const DIR := "user://telemetry"

var dir := DIR                       # 테스트에서는 다른 폴더로 바꾼다

var enabled := true
var md_path := ""                    # 텔레메트리 빌드: 판마다 요약을 덧붙일 md 파일 (실행 파일 옆). "" = 쓰지 않음
var started_ms := 0
var finished := false
var counts := {}                     # 이름 → 횟수
var damage := {}                     # 공격 종류 → 누적 피해
var hurt := {}                       # 피격 원인 → 횟수
var marks: Array[Dictionary] = []    # [{"name": 이벤트, "t": 게임 시간}]
var seq: Array[Dictionary] = []      # 보스 패턴 순서 [{"name": 패턴, "t": 게임 시간, + 시작할 때 플레이어 x·y·zone·sit, 고른 박자 note}]
var hits: Array[Dictionary] = []     # 맞은 순간 [{"name": 원인, "t": 게임 시간, "x", "y"}]
var last_path := ""


func begin() -> void:
	started_ms = Time.get_ticks_msec()
	finished = false
	counts = {}
	damage = {}
	hurt = {}
	marks = []
	seq = []
	hits = []


func add(name: String, n := 1) -> void:
	counts[name] = int(counts.get(name, 0)) + n


func hit(kind: String, dmg: int) -> void:
	add("hit_" + kind)
	damage[kind] = int(damage.get(kind, 0)) + dmg


func hurt_by(cause: String, game_t := -1.0, pos := Vector2.ZERO) -> void:
	hurt[cause] = int(hurt.get(cause, 0)) + 1
	if game_t >= 0.0:
		hits.append({"name": cause, "t": snappedf(game_t, 0.01), "x": roundi(pos.x), "y": roundi(pos.y)})


func mark(name: String, game_t: float) -> void:
	marks.append({"name": name, "t": snappedf(game_t, 0.01)})


## 보스 패턴이 시작됨 (횟수 + 순서 + 그때의 자리·상황)
func pattern(name: String, game_t: float, ctx := {}) -> void:
	add("atk_" + name)
	var e := {"name": name, "t": snappedf(game_t, 0.01)}
	e.merge(ctx)
	seq.append(e)


## 한 판을 마치고 파일로 남긴다. 아무 일도 없던 판(1초 미만, 행동 없음)은 남기지 않는다
func finish(result: String, game_t: float, lives: int, extra := {}) -> void:
	if finished:
		return
	finished = true
	if not enabled or (game_t < 1.0 and counts.is_empty()):
		return
	var data := {
		"version": ProjectSettings.get_setting("application/config/version", ""),
		"date": Time.get_datetime_string_from_system(),
		"result": result,
		"game_time": snappedf(game_t, 0.01),
		"real_time": snappedf((Time.get_ticks_msec() - started_ms) / 1000.0, 0.01),
		"lives_left": lives,
		"counts": counts,
		"damage": damage,
		"hurt": hurt,
		"marks": marks,
		"patterns": seq,
		"hits": hits,
	}
	data.merge(extra)
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	last_path = "%s/run_%s_%s.json" % [dir, stamp, result]
	var f := FileAccess.open(last_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))
	if md_path != "":
		_append_md(data)


## 텔레메트리 빌드: 판마다 사람이 바로 읽을 수 있는 요약을 실행 파일 옆 md 파일에 덧붙인다
func _append_md(d: Dictionary) -> void:
	var gt := float(d["game_time"])
	var lines := PackedStringArray()
	lines.append("## %s · %s · %s · %d분 %02d초" % [str(d["date"]).replace("T", " "), str(d.get("stage", "?")), str(d["result"]), int(gt) / 60, int(gt) % 60])
	lines.append("")
	var build := md_path.get_file().trim_suffix("_log.md")       # 실행 파일 이름 (예: ParryPierce0.50-dev08)
	lines.append("- 빌드 %s · 남은 실드 %d · 끝난 페이즈 %s · 코어 %s · 외부 시스템 %s" % [build, int(d["lives_left"]), str(d.get("phase", "?")), str(d.get("armor_hp", "?")), str(d.get("part_hp", "?"))])
	lines.append("- 피격: %s" % _fmt(d["hurt"]))
	lines.append("- 준 피해: %s" % _fmt(d["damage"]))
	lines.append("- 콤보: 최대 %d · 끊김 시간 초과 %d번, 피격 %d번" % [int(d.get("combo_best", 0)), int(d["counts"].get("combo_timeout", 0)), int(d["counts"].get("combo_hurt", 0))])
	lines.append("- 점수: 전투 %d · 합계 %d" % [int(d.get("score", 0)), int(d.get("score_total", 0))])
	if d.has("core_dealt"):
		lines.append("- 딜 측정: %s" % deal_line(int(d["core_dealt"]), int(d["core_max"]), gt, float(d["deal_time"])))
	var squads: Array = d.get("squads", [])                          # 모함: 편대마다 어느 길로 몇 초 만에 결판났는지
	if not squads.is_empty():
		lines.append("- 편대 결판: %s" % " · ".join(squads.map(func(q): return "%s %s %.0f초" % [
				{"gun": "탄막", "rush": "돌격", "veil": "결계", "final": "결승"}[q["squad"]],
				{"crash": "대장기 먼저", "flee": "부하기 먼저", "win": "승리"}[q["how"]], float(q["sec"])])))
	var pats := {}
	var acts := {}
	for k in d["counts"]:
		if str(k).begins_with("atk_"):
			pats[str(k).trim_prefix("atk_")] = d["counts"][k]
		else:
			acts[k] = d["counts"][k]
	lines.append("- 보스 패턴: %s" % _fmt(pats))
	lines.append("- 행동: %s" % _fmt(acts))
	lines.append("- 흐름: %s" % _timeline(d["marks"]))
	lines.append("- 패턴 순서: %s" % _timeline(d.get("patterns", [])))
	lines.append("- 맞은 순간: %s" % _timeline(d.get("hits", [])))
	lines.append("")
	var exists := FileAccess.file_exists(md_path)
	var f := FileAccess.open(md_path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		return
	if exists:
		f.seek_end()
	else:
		f.store_string("# Parry Pierce 플레이 기록\n\n판마다 아래에 하나씩 쌓입니다. 이 파일을 그대로 보내 주세요.\n\n")
	f.store_string("\n".join(lines) + "\n")


## 체력 조정용 한 줄: 코어 피해 ÷ 싸운 시간 = 초당 피해, 딜 가능 시간(코어를 때릴 수 있던 시간)과 비율,
## 그 속도로 1:30 · 2:00 에 깨지는 체력 (지금 체력과 비교)
static func deal_line(dealt: int, hp_max: int, fight_t: float, deal_t: float) -> String:
	if fight_t < 1.0:
		return "-"
	var dps := dealt / fight_t
	return "코어 피해 %d / %d초 = 초당 %.2f · 딜 가능 시간 %d초 (%d%%) · 이 속도면 1:30 → 체력 %d, 2:00 → 체력 %d (지금 %d)" % [
		dealt, int(fight_t), dps, int(deal_t), int(round(100.0 * deal_t / fight_t)), int(round(dps * 90.0)), int(round(dps * 120.0)), hp_max]


const ZONE_KO := {"corner": "구석", "near": "가까움", "far": "멂"}
const SIT_KO := {"crowd": "탄 많음", "hurt": "방금 맞음", "sync": "동조", "dry": "딜 끊김", "camp": "제자리"}


## [{name, t}, ...] → "0:07 이름, ..." (자리·상황이 있으면 "0:07 이름[멂·동조]", 좌표만 있으면 "0:07 이름[-320,-900]")
static func _timeline(list: Array) -> String:
	var out := PackedStringArray()
	for m in list:
		var mt := float(m["t"])
		var at := ""
		if m.has("zone"):
			at = str(ZONE_KO.get(m["zone"], m["zone"]))
			if str(m.get("sit", "")) != "":
				at += "·" + str(SIT_KO.get(m["sit"], m["sit"]))
			at = "[%s]" % at
		elif m.has("x"):
			at = "[%d,%d]" % [int(m["x"]), int(m["y"])]
		out.append("%d:%02d %s%s" % [int(mt) / 60, int(mt) % 60, str(m["name"]), at])
	return ", ".join(out) if not out.is_empty() else "-"


## {이름: 횟수} → "이름 ×횟수, ..." (많은 순)
static func _fmt(m: Dictionary) -> String:
	if m.is_empty():
		return "-"
	var keys := m.keys()
	keys.sort_custom(func(a, b): return int(m[a]) > int(m[b]))
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s ×%d" % [str(k), int(m[k])])
	return ", ".join(parts)


static func folder_path() -> String:
	return ProjectSettings.globalize_path(DIR)
