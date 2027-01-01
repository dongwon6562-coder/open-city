#!/bin/bash
# 정식판 방식 검사 꾸러미: tools/release_pack.sh 정식판실행파일 결과폴더 (GODOT=편집기 경로)
# 정식판 실행 파일은 Godot export templates의 linux_release.x86_64. 폰에 올라가는 것처럼 오류를 넘기지 않고 꺼진다. 검사의 소리도 켠다
# 돌리기: cd 결과폴더; TEST=metro ./rel --headless --fixed-fps 60 -- 6 2 1   (끝낼 때 나는 "at exit" 뒤의 139는 괜찮다)
set -e; W=$(mktemp -d)/w; git worktree add -q --detach "$W" HEAD; git diff HEAD | (cd "$W" && git apply --allow-empty); cp -r .godot "$W/"; cp tests/*.gd "$W/tests/"; mkdir -p "$2"; O=$(realpath "$2"); cp "$1" "$O/rel"; cd "$W"
sed -i -E 's/root\.get_node\("Sfx"\)\.enabled = false/pass_()/g' tests/*.gd; for f in $(grep -l 'pass_()' tests/*.gd); do printf '\nfunc pass_() -> void: pass\n' >> "$f"; done
cat > tests/runner.gd <<'G'
class_name RelRunner
extends SceneTree
func _initialize() -> void:
	var s: Script = load("res://tests/%s.gd" % OS.get_environment("TEST")); set_script(s); call("_initialize")
G
sed -i 's/^\[application\]$/[application]\nrun\/main_loop_type="RelRunner"\nrun\/flush_stdout_on_print=true\nrun\/flush_stdout_on_print.release=true/' project.godot
# 첫 장면을 비운다: 그대로 두면 검사가 켠 게임과 본래 게임이 함께 돌아 느리고 결과가 섞인다
printf '[gd_scene format=3]\n[node name="Empty" type="Node"]\n' > tests/empty.tscn; sed -i 's#^run/main_scene=.*#run/main_scene="res://tests/empty.tscn"#' project.godot; grep -q 'tests/empty' project.godot
printf '[preset.0]\nname="L"\nplatform="Linux"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter="*.bin,*.json"\nexclude_filter="tools/*, build/*"\nexport_path=""\nscript_export_mode=2\n[preset.0.options]\nbinary_format/architecture="x86_64"\n' > export_presets.cfg
"${GODOT:-godot}" --headless --import >/dev/null 2>&1 || true; "${GODOT:-godot}" --headless --export-pack L "$O/rel.pck" 2>&1 | grep -E "^ERROR|SCRIPT ERROR" || true; git -C "$W" rev-parse HEAD; echo "$W"
