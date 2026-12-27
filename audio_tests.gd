extends SceneTree

const Preferences = preload("res://preferences.gd")
const Sound = preload("res://sound.gd")
const AudioManager = preload("res://audio_manager.gd")
const Registry = preload("res://organ_registry.gd")

var failures := 0
var passed := 0

func ok(cond: bool, label: String):
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("FAIL: ", label)

func _init():
	run.call_deferred()

func _test_buses_and_prefs():
	var tag := str(Time.get_ticks_usec())
	var cfg_path := "user://audio_test_prefs_" + tag + ".cfg"
	Preferences.ensure_buses()
	var bgm_idx := AudioServer.get_bus_index("BGM")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	ok(bgm_idx >= 0, "BGM bus exists")
	ok(sfx_idx >= 0, "SFX bus exists")
	ok(AudioServer.get_bus_send(bgm_idx) == &"Master", "BGM sends to Master")
	ok(AudioServer.get_bus_send(sfx_idx) == &"Master", "SFX sends to Master")
	ok(AudioServer.get_bus_effect_count(sfx_idx) >= 1, "SFX bus has limiter effect")
	var before_count := AudioServer.bus_count
	Preferences.ensure_buses()
	ok(AudioServer.bus_count == before_count, "ensure_buses is idempotent")

	var p := Preferences.new(cfg_path)
	ok(p.volume == 80 and p.bgm_volume == 75 and p.sfx_volume == 90 and not p.muted, "preferences default audio values")
	p.volume = 60
	p.bgm_volume = 40
	p.sfx_volume = 50
	p.muted = true
	ok(p.save() == OK, "preferences saves audio settings")
	var p2 := Preferences.new(cfg_path)
	ok(p2.volume == 60 and p2.bgm_volume == 40 and p2.sfx_volume == 50 and p2.muted, "preferences reloads audio settings")
	p2.apply_audio()
	ok(AudioServer.is_bus_mute(0), "Master muted when prefs.muted=true")
	p2.muted = false
	p2.bgm_volume = 0
	p2.apply_audio()
	ok(not AudioServer.is_bus_mute(0), "Master unmuted when prefs.muted=false")
	ok(AudioServer.is_bus_mute(bgm_idx), "BGM muted when bgm_volume=0")
	ok(not AudioServer.is_bus_mute(sfx_idx), "SFX unmuted when sfx_volume=50")
	# Restore clean audio bus state
	p2.volume = 80
	p2.bgm_volume = 75
	p2.sfx_volume = 90
	p2.apply_audio()

	var dir := DirAccess.open("user://")
	if dir and dir.file_exists(cfg_path.get_file()):
		dir.remove(cfg_path.get_file())

func _test_sound_engine_and_organs():
	var s := Sound.new()
	root.add_child(s)
	ok(s.voices.size() == 20, "Sound creates 20 voices")
	ok(s.voices[0].bus == &"SFX" and s.motor.bus == &"SFX", "Voices and motor route to SFX bus")
	var required_keys := [
		"claw", "break", "attach", "pierce", "reverse", "block", "wound", "click",
		"death", "pin", "motor", "loot_pop", "loot_bag", "loot_rare", "loot_epic",
		"link", "spore", "bell", "limb_break", "shield_break", "interrupt",
		"boss_phase", "hijack", "reclaim", "heal", "frost", "arc", "gunshot",
		"whip", "sonic", "pool_pulse", "tide_pulse", "swarm_burst", "ward_up",
		"buff_chime", "victory", "defeat", "ui_hover", "ui_back", "ui_deny",
		"lab_equip", "lab_unequip", "lab_upgrade", "lab_craft", "lab_culture",
		"lab_collect", "footstep", "dive_descend",
		"limb_break_flesh", "limb_break_chitin", "limb_break_mech",
		"limb_break_fungi", "limb_break_sacred", "limb_break_corrupted",
		"limb_break_abyss", "steam_vent", "beast_bite",
	]
	var all_samples_ok := true
	for k in required_keys:
		if not s.samples.has(k) or s.samples[k] == null or s.samples[k].data.is_empty():
			all_samples_ok = false
			printerr("  missing/empty sample: ", k)
	ok(all_samples_ok, "All %d built-in SFX samples exist with non-empty PCM data" % required_keys.size())

	# 72 件器官全覆盖校验
	var missing_organs := 0
	for id in Registry.ENABLED_IDS:
		var cue: Dictionary = Sound.organ_cast_cue(int(id))
		var ck := str(cue.get("key", ""))
		if ck == "" or not s.samples.has(ck):
			missing_organs += 1
			printerr("  invalid organ cue for id=%d: %s" % [int(id), str(cue)])
	ok(missing_organs == 0 and Registry.ENABLED_IDS.size() == 72, "All 72 organs map to valid SFX keys")

	# 声像定位测试
	ok(s.play_at("bell", 200.0, -6.0, 1.0, 1), "play_at left plays")
	var left_x: float = s.voices[0].global_position.x
	ok(left_x < 800.0, "play_at(200) pans left (x=%.1f)" % left_x)
	ok(s.play_at("heal", 1400.0, -6.0, 1.0, 1), "play_at right plays")
	var right_x: float = s.voices[1].global_position.x
	ok(right_x > 800.0, "play_at(1400) pans right (x=%.1f)" % right_x)

	# 冷却限流测试（同一毫秒连续触发 claw，第二次被限流）
	var first_claw := s.play("claw", -8.0, 1.0, 0.0, 1)
	var second_claw := s.play("claw", -8.0, 1.0, 0.0, 1)
	ok(first_claw and not second_claw, "Per-key cooldown throttles immediate duplicate claw")

	# 优先级保护测试：20 声道全占高优先级时，低优先级不能抢占
	s.stop_all()
	for i in s.voices.size():
		s.voices[i].stream = s.samples["death"]
		s.voices[i].play()
		s.voice_meta[i] = {"key": "death", "priority": 2, "started_ms": 1000 + i, "base_vol": -6.0}
	var stolen_low := s.play("ui_hover", -12.0, 1.0, 0.0, 0)
	ok(not stolen_low, "Low priority (0) cannot steal high priority (2) voices")

	# 静音抑制测试
	s.stop_all()
	s.muted = true
	ok(not s.play("victory", -4.0, 1.0, 0.0, 2), "muted=true suppresses playback")
	s.muted = false

	# 共享缓存命中测试
	var s2 := Sound.new()
	root.add_child(s2)
	ok(s2.samples["limb_break"] == s.samples["limb_break"], "Second Sound instance reuses static sample cache")

	s.queue_free()
	s2.queue_free()

func _test_audio_manager():
	var hub := AudioManager.new()
	root.add_child(hub)
	ok(hub.bgm_a != null and hub.bgm_a.bus == &"BGM", "AudioHub creates BGM player A on BGM bus")
	ok(hub.bgm_b != null and hub.bgm_b.bus == &"BGM", "AudioHub creates BGM player B on BGM bus")
	var m1 := hub.toggle_mute(false)
	ok(m1 == true and AudioServer.is_bus_mute(0), "AudioHub.toggle_mute mutes Master bus")
	var m2 := hub.toggle_mute(false)
	ok(m2 == false and not AudioServer.is_bus_mute(0), "AudioHub.toggle_mute unmutes Master bus")

	# 10 首 BGM 资源直读与无缝循环校验
	var tracks := ["menu", "lab", "reef", "bell", "furnace", "spire", "chamber", "endless", "boss", "ending"]
	for tid in tracks:
		var st = hub.load_bgm_stream(tid)
		ok(st != null and st is AudioStreamWAV, "BGM '%s' loads as AudioStreamWAV" % tid)
		if st is AudioStreamWAV:
			var w: AudioStreamWAV = st
			ok(w.stereo and w.mix_rate == 24000 and w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_end > 24000 * 20, "BGM '%s' is 24kHz stereo >20s seamless loop" % tid)
	var cached = hub.load_bgm_stream("menu")
	ok(cached == hub._bgm_cache.get("menu", null), "BGM stream cache hits on repeat load")

	# 切曲与暂停压低
	ok(hub.play_bgm_track("reef", 0.0, -7.0) and hub.current_track == "reef", "AudioHub plays reef track")
	ok(hub.play_bgm_track("boss", 0.0, -6.5) and hub.current_track == "boss", "AudioHub switches to boss track")
	hub.set_paused_duck(true)
	ok(hub.paused_duck == true, "AudioHub enables pause duck")
	hub.set_paused_duck(false)
	ok(hub.paused_duck == false, "AudioHub disables pause duck")
	hub.stop_bgm(0.0)
	ok(hub.current_track == "", "AudioHub stop_bgm clears current_track")
	hub.queue_free()

func _test_seven_material_breaks():
	var s := Sound.new()
	root.add_child(s)
	var valid_mats := ["flesh", "chitin", "mech", "fungi", "sacred", "corrupted", "abyss"]
	var all_mapped := true
	for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		for sp in 5:
			var m: Dictionary = Sound.enemy_limb_material(z, sp, "", "wild")
			if not (str(m.primary) in valid_mats) or not (str(m.secondary) in valid_mats):
				all_mapped = false
				printerr("  invalid material for %s sp=%d: %s" % [z, sp, str(m)])
	ok(all_mapped, "All 30 zone x species combinations map to valid 7-material pairs")

	# 验证混合材质：司闸官（机械+血肉）
	var gate_mat: Dictionary = Sound.enemy_limb_material("reef", 4, "", "wild")
	ok(gate_mat.primary == "mech" and gate_mat.secondary == "flesh", "Gatekeeper limb material is mech + flesh")
	s.play_history.clear()
	s._last_play_ms.clear()
	ok(s.play_limb_break(1150.0, "mech", "flesh"), "play_limb_break plays mixed mech+flesh")
	ok("limb_break_mech" in s.play_history and "limb_break_flesh" in s.play_history, "Mixed limb break triggers both primary and secondary layers")

	# 验证阵营变异副材质覆盖
	var rot_mat: Dictionary = Sound.enemy_limb_material("bell", 0, "", "rot_garden")
	ok(rot_mat.primary == "mech" and rot_mat.secondary == "fungi", "rot_garden variant overrides secondary material to fungi")

	# 验证双部位哨兵肩颚特判
	var jaw_mat: Dictionary = Sound.enemy_limb_material("furnace", 1, "shoulder_jaw", "wild")
	ok(jaw_mat.primary == "flesh" and jaw_mat.secondary == "corrupted", "Sentinel shoulder_jaw maps to flesh + corrupted")

	s.queue_free()

func _test_reef_missing_sounds():
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.sound.muted = false
	reef.fight()

	var events_to_check := [
		["limb_break", -1, 0, 4, ""],
		["creator_shed", -1, 0, 4, ""],
		["shield_break", 0, 0, 0, ""],
		["ward_break", -1, 0, 1, ""],
		["interrupt", -1, 0, 0, ""],
		["synergy_broken", -1, 0, 0, ""],
		["creator_swap", -1, 0, 1, ""],
		["reverse_graft", -1, 0, 55, ""],
		["reclaim", 0, 0, 220, ""],
		["repair", 0, 0, 12, ""],
		["pool", -1, 0, 5, ""],
		["tide", -1, 0, 10, ""],
		["frost", 0, 0, 12, ""],
		["arc", 0, 0, 12, ""],
		["swarm_release", -1, 0, 1, ""],
	]
	for ev in events_to_check:
		reef.sound._last_play_ms.clear()
		var before: int = reef.sound.play_history.size()
		reef.sound.last_key = ""
		reef.receive(ev[0], ev[1], ev[2], ev[3], ev[4])
		ok(reef.sound.last_key != "" and reef.sound.play_history.size() >= before, "reef.receive('%s') plays SFX (got: %s)" % [ev[0], reef.sound.last_key])

	# 暂停静音切换
	reef.act("mute")
	ok(reef.sound.muted == true, "reef.act('mute') toggles sound.muted to true")
	reef.act("mute")
	ok(reef.sound.muted == false, "reef.act('mute') toggles sound.muted back to false")

	reef.queue_free()

func _test_lab_semantic_sfx():
	var lab_sc = load("res://lab.tscn").instantiate()
	root.add_child(lab_sc)
	lab_sc.sound.muted = false
	lab_sc.lab.data.boss_wins = 0
	lab_sc.sound._last_play_ms.clear()
	lab_sc.run_action("circuit")
	ok(lab_sc.sound.last_key == "ui_deny", "lab locked circuit plays ui_deny (got: %s)" % lab_sc.sound.last_key)

	lab_sc.sound._last_play_ms.clear()
	lab_sc.run_action("unequip0")
	ok(lab_sc.sound.last_key == "lab_unequip", "lab unequip plays lab_unequip (got: %s)" % lab_sc.sound.last_key)

	if not lab_sc.lab.data.organs.is_empty():
		lab_sc.pick = int(lab_sc.lab.data.organs[0].uid)
		lab_sc.sound._last_play_ms.clear()
		lab_sc.run_action("equip")
		ok(lab_sc.sound.last_key == "lab_equip", "lab equip plays lab_equip (got: %s)" % lab_sc.sound.last_key)

	lab_sc.sound._last_play_ms.clear()
	lab_sc.run_action("savework0")
	ok(lab_sc.sound.last_key == "lab_collect" or lab_sc.sound.last_key == "click", "lab savework plays lab_collect or confirm click (got: %s)" % lab_sc.sound.last_key)

	lab_sc.queue_free()

func _test_menu_audio_settings():
	var tag := str(Time.get_ticks_usec())
	var save_path := "user://audio_menu_" + tag + ".json"
	var cfg_path := "user://audio_menu_" + tag + ".cfg"
	var m = load("res://menu.tscn").instantiate()
	m.path = save_path
	m.prefs = Preferences.new(cfg_path)
	root.add_child(m)
	m.sound.muted = false
	m.selected = 4
	m.activate()
	m.sound._last_play_ms.clear()
	m.selected = 5
	m.change_setting(-1)
	ok(m.prefs.bgm_volume == 65 and m.sound.last_key == "bell", "menu bgm_volume change updates pref and plays preview (got: %s)" % m.sound.last_key)
	m.sound._last_play_ms.clear()
	m.selected = 6
	m.change_setting(-1)
	ok(m.prefs.sfx_volume == 80 and m.sound.last_key == "click", "menu sfx_volume change updates pref and plays preview (got: %s)" % m.sound.last_key)
	m.queue_free()
	var dir := DirAccess.open("user://")
	if dir:
		if dir.file_exists(save_path.get_file()): dir.remove(save_path.get_file())
		if dir.file_exists(cfg_path.get_file()): dir.remove(cfg_path.get_file())

func run():
	_test_buses_and_prefs()
	_test_sound_engine_and_organs()
	_test_audio_manager()
	_test_seven_material_breaks()
	_test_reef_missing_sounds()
	_test_lab_semantic_sfx()
	_test_menu_audio_settings()
	print("audio_tests: %d passed, %d failed" % [passed, failures])
	quit(failures)
