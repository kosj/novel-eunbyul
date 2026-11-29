extends Node
## Entry scene. Picks the language, then starts the first timeline.
##
## Command-line options (after `--`):
##   --locale=ko|en|ja   force a language
##   --timeline=NAME     start another timeline (default: prologue)
##   --label=NAME        start at a label inside the timeline
##   --autoplay          auto-advance text and pick the first choice (CI smoke test)
##   --choice=N          with --autoplay, pick choice N (0-based) instead
##   --demo              like --autoplay but at human reading pace (preview videos)

const SUPPORTED_LOCALES := ["ko", "en", "ja"]
const DEFAULT_TIMELINE := "prologue"

var _autoplay := false
var _demo := false
var _choice_index := 0


func _ready() -> void:
	_register_dialogic_resources()
	var args := _parse_args()
	_set_locale(args.get("locale", ""))
	_demo = args.has("demo")
	_autoplay = args.has("autoplay") or _demo
	_choice_index = int(args.get("choice", 0))

	if _autoplay:
		Dialogic.Inputs.auto_advance.enabled_forced = true
		if _demo:
			Dialogic.Inputs.auto_advance.fixed_delay = 1.1
			Dialogic.Inputs.auto_advance.per_character_delay = 0.035
			Dialogic.Inputs.auto_advance.per_word_delay = 0.0
		else:
			Dialogic.Inputs.auto_advance.fixed_delay = 0.05
			Dialogic.Inputs.auto_advance.per_character_delay = 0.0
			Dialogic.Inputs.auto_advance.per_word_delay = 0.0
			Dialogic.Settings.set(&"text_speed", 0.0)
		Dialogic.Choices.question_shown.connect(_on_question_shown)
		Dialogic.timeline_ended.connect(_on_timeline_ended)
		Dialogic.Text.text_started.connect(_log_text)

	Dialogic.start(args.get("timeline", DEFAULT_TIMELINE), args.get("label", ""))


## Register every character/timeline by file name. Dialogic normally keeps this
## index in project settings, but its editor plugin can wipe it during headless
## imports, so the game rebuilds it from the folders at startup.
func _register_dialogic_resources() -> void:
	for pair in [["dch", "res://dialogic/characters"], ["dtl", "res://dialogic/timelines"]]:
		var found := {}
		for file in DirAccess.get_files_at(pair[1]):
			var f := file.trim_suffix(".remap")
			if f.get_extension() == pair[0]:
				found[f.get_basename()] = pair[1].path_join(f)
		DialogicResourceUtil.set_directory(pair[0], found)


func _set_locale(forced: String) -> void:
	var locale := forced
	if locale.is_empty():
		locale = OS.get_locale_language()
	Locale.set_locale(locale)


func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else true
	return out


func _on_question_shown(info: Dictionary) -> void:
	var choices: Array = info.get("choices", [])
	var idx := clampi(_choice_index, 0, maxi(choices.size() - 1, 0))
	# choices ignore input for a short moment after appearing
	await get_tree().create_timer(0.6).timeout
	if _demo:
		# glance over every card, then settle on the chosen one
		for i in choices.size():
			Dialogic.Choices.focus_choice(i + 1)
			await get_tree().create_timer(0.7).timeout
		Dialogic.Choices.focus_choice(idx + 1)
		await get_tree().create_timer(0.9).timeout
	print("[autoplay] choose #%d of %d" % [idx, choices.size()])
	Dialogic.Choices._on_choice_selected(choices[idx] if not choices.is_empty() else {})


func _log_text(info: Dictionary) -> void:
	var who := ""
	if info.get("character") != null:
		who = info.character.get_display_name_translated() + ": "
	print("[%s] %s%s" % [GameState.clock_text(), who, info.get("text", "")])


func _on_timeline_ended() -> void:
	print("[autoplay] END state=", GameState.snapshot())
	get_tree().quit()
