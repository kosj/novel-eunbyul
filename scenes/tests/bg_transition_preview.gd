extends Node
## Location changes between dialogue scenes (background transition) for renders:
##   godot --path . --write-movie /tmp/fx/f.png --fixed-fps 20 res://scenes/tests/bg_transition_preview.tscn
## Also usable headless as a crash test; quits when done.

const SCRIPT := """
[background arg="res://assets/bg/bg_lobby_reality.webp" fade="0.0"]
join char_manager (lazy) center
char_manager (lazy): 자, 그럼 위층부터 돌아볼까.
leave char_manager [animation="fade out" length="0.4"]
[background arg="res://assets/bg/bg_staff_corridor.webp" fade="1.4" wait="true"]
카트 바퀴가 낡은 카펫 위에서 삐걱였다.
[background arg="res://assets/bg/bg_royal_suite.webp" fade="1.4" wait="true"]
join char_rabbit (sweet) center [animation="fade in" length="0.4"]
char_rabbit (sweet): 어서 와요, 스위티.
"""


func _ready() -> void:
	for pair in [["dch", "res://dialogic/characters"], ["dtl", "res://dialogic/timelines"]]:
		var found := {}
		for file in DirAccess.get_files_at(pair[1]):
			var f := file.trim_suffix(".remap")
			if f.get_extension() == pair[0]:
				found[f.get_basename()] = pair[1].path_join(f)
		DialogicResourceUtil.set_directory(pair[0], found)
	Locale.set_locale("ko")
	GameState.reset_night()
	Dialogic.Inputs.auto_advance.enabled_forced = true
	Dialogic.Inputs.auto_advance.fixed_delay = 1.0
	Dialogic.Inputs.auto_advance.per_character_delay = 0.03
	var tl := DialogicTimeline.new()
	tl.from_text(SCRIPT)
	Dialogic.timeline_ended.connect(func() -> void:
		print("[test] bg_transition_preview OK")
		get_tree().quit())
	Dialogic.start(tl)
