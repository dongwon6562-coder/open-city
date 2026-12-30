class_name Meter
extends Node
## 아이폰에서 속도, 끊긴 곳, 꺼진 곳을 스스로 적어 둔다. 조작 설정의 "속도 기록"에서 한 화면으로 본다.
## 기기 안의 파일(user://meter.json)에만 남고 어디로도 보내지 않는다

const VER := "1.4.1"; const PATH := "user://meter.json"; const HITCH := .12; const KEEP := 24
var game; var d := {} ## {v, sec, zone {이름: [초, 화면 수, 느린 화면 수]}, hitch [[ms, 곳, 시각, 비, x, z, 하던 일]], hn 끊긴 횟수, crash [[곳, 시각, 비, 분, MB]], open, now}
var _up := false ## 이번에 켜는 데 걸린 시간을 적었나
var _last := 0; var _save := 0.0; var _moved := 0.0; var _px := Vector2.ZERO

func setup(g) -> void:
	game = g; process_mode = Node.PROCESS_MODE_ALWAYS; var f := FileAccess.open(PATH, FileAccess.READ); var o = JSON.parse_string(f.get_as_text()) if f else null
	if o is Dictionary and o.has("zone"): d = o
	var died: bool = d.get("open", false) and d.get("now") is Array; var crash: Array = d.get("crash", []) # 켜진 채로 끝났으면 꺼진 것이다
	if died: crash.append(d.now); crash = crash.slice(-4)
	if d.get("v", "") != VER: d = fresh()
	d.crash = crash; d.open = false; store()
static func fresh() -> Dictionary: return {v = VER, sec = 0.0, zone = {}, hitch = [], hn = 0, crash = [], open = false}
func clear() -> void:
	var b: Array = d.get("boot", []); d = fresh(); if b: d.boot = b
	store()
func store() -> void: var f := FileAccess.open(PATH, FileAccess.WRITE); if f: f.store_string(JSON.stringify(d))

func on() -> bool: return game.state == "play" and game.ready_k >= 1 and not get_tree().paused
func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec(); var dt := (t - _last) / 1e6; _last = t
	if not _up and game.ready_k >= 1: _up = true; var s := snappedf(Time.get_ticks_msec() / 1000.0, .1); d.boot = [d.boot[0] if d.has("boot") else s, s]; store() # [이 버전을 처음 켰을 때, 이번]
	if not on(): _moved = 1.5; return # 메뉴에서 돌아온 직후의 한 화면은 세지 않는다
	var p := Vector2(game.px, game.pz); if p.distance_to(_px) > 40: _moved = 3.0
	_px = p; _moved -= dt; if dt > 5: return # 앱이 잠들었다 깨어난 것
	step(dt)
func step(dt: float) -> void:
	var z := zone(); if not d.zone.has(z): d.zone[z] = [0.0, 0, 0]
	var e: Array = d.zone[z]; e[0] += dt; e[1] += 1; e[2] += 1 if dt > .034 else 0; d.sec += dt
	if dt > HITCH and _moved < 1.45:
		d.hn += 1; d.hitch.append([roundi(dt * 1000), place(), snappedf(game.hour, .1), wet(), roundi(game.px), roundi(game.pz), "이동 직후" if _moved > 0 else "거리 만드는 중" if City.live.values().any(func(c): return c.job >= 0) else "잠수" if game.moves.eye else "운전" if game.car else "버스" if game.street.transit.ride else "걷기"])
		if d.hitch.size() > KEEP: d.hitch.sort_custom(func(a, b): return a[0] > b[0]); d.hitch.pop_back()
	_save -= dt
	if _save <= 0: _save = 5.0; d.open = true; d.now = [place(), snappedf(game.hour, .1), wet(), roundi(d.sec / 60), roundi((OS.get_static_memory_usage() + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0)]; store()
func wet() -> bool: return game.weather.rain > .25
func place() -> String: return "실내" if game.me.inside else World.district_name(game.px, game.pz)
func zone() -> String: return "물속" if game.moves.eye else ("실내" if game.me.inside else ("도심" if not World.out(game.px, game.pz) else "교외") + (" 밤" if game.hour < 6 or game.hour > 19 else " 낮") + (" 비" if wet() else ""))
func _notification(w: int) -> void:
	if not game or d.is_empty(): return
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]: d.open = false; _save = 0; store()

## 화면에 보일 줄들 [글, 색 이름]
func lines() -> Array:
	var n := 0; var slow := 0; for k in d.zone: n += int(d.zone[k][1]); slow += int(d.zone[k][2])
	var o := [["%s  ·  %s  ·  화질 %s  ·  %d분 플레이" % [VER, OS.get_model_name(), ["낮음", "보통", "높음"][game.quality], roundi(d.sec / 60)], "dim"], ["평균 %d fps  ·  느린 화면 %.1f%%  ·  끊김 %d번" % [roundi(n / maxf(.01, d.sec)), slow * 100.0 / maxi(1, n), int(d.hn)], "sun"]]
	var zs: Array = d.zone.keys(); zs.sort_custom(func(a, b): return d.zone[a][0] > d.zone[b][0])
	for i in range(0, mini(8, zs.size()), 2): o.append(["     ".join(zs.slice(i, i + 2).map(func(k): return "%s %d fps (%d분)" % [k, roundi(d.zone[k][1] / maxf(.01, d.zone[k][0])), roundi(d.zone[k][0] / 60)])), ""])
	if d.has("boot"): o.append(["켜는 데 걸린 시간: 업데이트 뒤 처음 %.0f초  ·  이번 %.0f초" % d.boot, ""])
	o.append(["갑자기 꺼진 곳: " + ("없음" if d.crash.is_empty() else "  /  ".join(d.crash.slice(-2).map(func(c): return "%s %d시%s, %d분째, %dMB" % [c[0], int(c[1]), " 비" if c[2] else "", int(c[3]), int(c[4])]))), "red" if d.crash.size() else ""])
	o.append(["가장 길게 끊긴 곳", "sun"]); var h: Array = d.hitch.duplicate(); h.sort_custom(func(a, b): return a[0] > b[0])
	for q in h.slice(0, 6): o.append(["%.2f초  %s (%d, %d)  %d시%s  %s" % [q[0] / 1000.0, q[1], int(q[4]), int(q[5]), int(q[2]), " 비" if q[3] else "", q[6]], ""])
	if h.is_empty(): o.append(["아직 없어요", ""])
	return o
