extends "res://ink.gd"
# 2.5D 角色试装与检视测试台（开发菜单 F9 入口）
# 实时驱动游戏本体渲染器：主角 11 层 V3 素体 / 72 器官 / 36 武器 / 3 骨架 / 12 基因种子 / 畸变 Shader，
# 6 大 2.5D 分层首领（司闸官 / 骨钟监工 / 熔炉母机 / 灵视教士 / 造物主 / 无尽主宰），
# 20 种章节常规敌怪，以及 7 种 2.5D 景深背景 + 暗棚网格。

const Diver = preload("res://diver.gd")
const AberrationRig = preload("res://aberration_rig.gd")
const AberrationDraw = preload("res://aberration_draw.gd")
const EnemyDraw = preload("res://enemy_draw.gd")
const DepthStage = preload("res://depth_stage.gd")
const LabData = preload("res://lab_data.gd")
const Registry = preload("res://organ_registry.gd")
const ArmWeapons = preload("res://arm_weapons.gd")
const PartVfx = preload("res://part_vfx.gd")
const Sound = preload("res://sound.gd")
const BG_SHADER = preload("res://shaders/bg_grade.gdshader")

const WARDEN_BODY := Rect2(784, 0, 752, 511)
const WARDEN_DRILL := Rect2(0, 600, 766, 302)
const WARDEN_SHIELD := Rect2(898, 515, 510, 494)
const OVERSEER_BODY := Rect2(103, 30, 593, 706)
const OVERSEER_HAMMER := Rect2(717, 65, 548, 281)
const OVERSEER_PLATE := Rect2(857, 378, 282, 334)

const BG_LIST := [
	{"key": "bell", "name": "骨钟工坊 (2.5D)"},
	{"key": "reef", "name": "泄压肉渠 (2.5D)"},
	{"key": "furnace", "name": "炼血熔炉 (2.5D)"},
	{"key": "spire", "name": "灵视菌塔 (2.5D)"},
	{"key": "chamber", "name": "造物主心室 (2.5D)"},
	{"key": "endless", "name": "无尽深渊"},
	{"key": "menu", "name": "菜单山谷 (2.5D)"},
	{"key": "studio", "name": "暗棚标尺网格"},
]

const ZONE_BG_GRADES := {
	"reef": {"exposure": 0.68, "shadow_lift": 0.04, "contrast": 1.04, "saturation": 0.82, "haze_color": Vector3(0.09, 0.19, 0.20), "haze_strength": 0.16, "vignette": 0.24, "top_hud_dim": 0.16},
	"bell": {"exposure": 1.16, "shadow_lift": 0.16, "contrast": 1.02, "saturation": 1.10, "haze_color": Vector3(0.13, 0.16, 0.17), "haze_strength": 0.12, "vignette": 0.20, "top_hud_dim": 0.14},
	"furnace": {"exposure": 1.24, "shadow_lift": 0.22, "contrast": 0.95, "saturation": 0.78, "haze_color": Vector3(0.20, 0.11, 0.12), "haze_strength": 0.15, "vignette": 0.20, "top_hud_dim": 0.14},
	"spire": {"exposure": 1.06, "shadow_lift": 0.10, "contrast": 1.02, "saturation": 0.96, "haze_color": Vector3(0.08, 0.18, 0.20), "haze_strength": 0.14, "vignette": 0.22, "top_hud_dim": 0.14},
	"chamber": {"exposure": 1.08, "shadow_lift": 0.12, "contrast": 1.04, "saturation": 1.02, "haze_color": Vector3(0.18, 0.12, 0.14), "haze_strength": 0.12, "vignette": 0.22, "top_hud_dim": 0.14},
	"endless": {"exposure": 0.88, "shadow_lift": 0.06, "contrast": 1.05, "saturation": 0.92, "haze_color": Vector3(0.08, 0.11, 0.18), "haze_strength": 0.16, "vignette": 0.26, "top_hud_dim": 0.14},
}

const BOSS_CATALOG := [
	{"id": "warden", "name": "铆骨司闸官", "bg": "reef", "p4": "肉钻", "p5": "锯盾"},
	{"id": "overseer", "name": "骨钟监工", "bg": "bell", "p4": "钟槌", "p5": "胸甲"},
	{"id": "matron", "name": "熔炉母机", "bg": "furnace", "p4": "血泵", "p5": "炉心"},
	{"id": "priest", "name": "灵视教士", "bg": "spire", "p4": "冠冕", "p5": "菌肺"},
	{"id": "creator", "name": "造物主", "bg": "chamber", "p4": "换装臂", "p5": "圣心"},
	{"id": "sovereign", "name": "无尽主宰", "bg": "endless", "p4": "巨臂", "p5": "胸核"},
]

const ENEMY_CATALOG := [
	{"zone": "reef", "sp": 0, "name": "血镰螳螂", "chapter": "肉渠", "scale": 1.05},
	{"zone": "reef", "sp": 1, "name": "清理蟹", "chapter": "肉渠", "scale": 1.15},
	{"zone": "reef", "sp": 2, "name": "毒蟾", "chapter": "肉渠", "scale": 1.05},
	{"zone": "reef", "sp": 3, "name": "修复母虫", "chapter": "肉渠", "scale": 1.05},
	{"zone": "bell", "sp": 0, "name": "齿轮卫", "chapter": "骨钟", "scale": 1.08},
	{"zone": "bell", "sp": 1, "name": "撞锤傀儡", "chapter": "骨钟", "scale": 1.08},
	{"zone": "bell", "sp": 2, "name": "秃鹫机", "chapter": "骨钟", "scale": 1.08},
	{"zone": "bell", "sp": 3, "name": "调律者", "chapter": "骨钟", "scale": 1.08},
	{"zone": "furnace", "sp": 0, "name": "深渊猎犬", "chapter": "熔炉", "scale": 1.08},
	{"zone": "furnace", "sp": 1, "name": "血电哨兵", "chapter": "熔炉", "scale": 1.05},
	{"zone": "furnace", "sp": 2, "name": "蛛皇母机", "chapter": "熔炉", "scale": 0.92},
	{"zone": "furnace", "sp": 3, "name": "血泵教士", "chapter": "熔炉", "scale": 1.02},
	{"zone": "spire", "sp": 0, "name": "盲视菌卫", "chapter": "菌塔", "scale": 1.08},
	{"zone": "spire", "sp": 1, "name": "深海电母", "chapter": "菌塔", "scale": 1.08},
	{"zone": "spire", "sp": 2, "name": "圣洁炽天使", "chapter": "菌塔", "scale": 1.05},
	{"zone": "spire", "sp": 3, "name": "菌丝母体", "chapter": "菌塔", "scale": 1.05},
	{"zone": "chamber", "sp": 0, "name": "裂变天使", "chapter": "心室", "scale": 1.05},
	{"zone": "chamber", "sp": 1, "name": "金齿卫", "chapter": "心室", "scale": 1.08},
	{"zone": "chamber", "sp": 2, "name": "圣骸拟态体", "chapter": "心室", "scale": 1.08},
	{"zone": "chamber", "sp": 3, "name": "律法执行者", "chapter": "心室", "scale": 1.08},
]

const FACTIONS := [
	{"id": "wild", "name": "野生 (默认)"},
	{"id": "bone_court", "name": "骸骨法庭"},
	{"id": "iron_choir", "name": "铁钟圣咏"},
	{"id": "flesh_forge", "name": "血肉锻炉"},
	{"id": "abyss_cult", "name": "深渊教团"},
]

class _ShowcaseSim extends RefCounted:
	var effects := {}
	var locked_slots := {}
	var clock := 0
	var flights := []
	func victim() -> int:
		return 0
	func active(_i: int) -> bool:
		return false

var diver = Diver.new()
var enemy_draw = EnemyDraw.new()
var landscape := DepthStage.new()
var sound = Sound.new()
var _sim := _ShowcaseSim.new()
var aberration_rig: Node2D = null

var bg_layer: Sprite2D
var bg_mat: ShaderMaterial
var _bg_tex_cache: Dictionary = {}

var ui_font: SystemFont
var ui_layer: CanvasLayer
var top_bar: PanelContainer
var right_drawer: PanelContainer
var bottom_bar: PanelContainer
var restore_btn: Button
var status_label: Label
var _syncing_ui := false

# 舞台模式与播放状态
var mode: String = "diver" # diver | boss | enemy
var sim_time: float = 0.8
var paused: bool = false
var time_scale: float = 1.0
var stage_zoom: float = 1.0
var stage_pan: Vector2 = Vector2.ZERO
var dragging: bool = false
var drag_start: Vector2 = Vector2.ZERO
var pan_start: Vector2 = Vector2.ZERO
var lock_parallax: bool = false
var locked_mouse: Vector2 = Vector2(880, 420)
var show_joints: bool = false
var ui_visible: bool = true

var bg_key: String = "bell"
var auto_bg_for_boss: bool = true

# 主角试装配置
var parts: Array = [0, 2, 4, 6, 7, 8]
var weapons: Dictionary = {0: "", 1: "", 4: ""}
var weapon_evo5: bool = true
var organ_crowns: Array = [false, false, false, false, false, false]
var branch_side: int = 0
var skeleton: String = "humanoid"
var gene_seeds: Dictionary = {"frame": "", "dermal": "", "gland": ""}
var aberration_tier: int = 0
var use_aberration_shader: bool = true
var seam_bridge: bool = false
var pressure: float = 0.35
var mild_gore: bool = false
var depth_25d: bool = true
var v3_groups: Dictionary = {"arm": true, "leg": true, "head": true, "torso": true}
var head_override: String = "helmet"
var lineage_override: String = ""

# 主角动作状态
var loop_action: String = "idle" # idle | walk | block | demo
var walk_phase: float = 0.0
var demo_clock: float = 0.0
var demo_step_idx: int = -1
var unarmed: bool = false
const Hunter = preload("res://showcase_hunter.gd")
var hunter:Hunter
var use_hunter := false

func hunter_active() -> bool:
	return use_hunter and skeleton == "humanoid" and gene_seeds.get("frame","") not in ["seed_fetal_coil","seed_chitin_limb"]

func select_model(enabled:bool):
	if enabled and hunter == null:
		hunter = Hunter.new()
	use_hunter = enabled and hunter.textures.size() == 21
	_sync_ui_from_state()
	queue_redraw()

func hunter_start():
	apply_bare()
	select_model(true)

const Grip = preload("res://showcase_grips.gd")
var grip_preview: Grip
var grip_cache := {}

func select_grip(index:int):
	if index < 0 or (grip_preview != null and grip_preview.kind == index):
		grip_preview = null
	elif index < Grip.NAMES.size():
		if not grip_cache.has(index):
			grip_cache[index] = Grip.new(index)
		grip_preview = grip_cache[index]
		unarmed = false
		arm_detached = false
		trigger_action("slot0")
	_sync_ui_from_state()
	queue_redraw()
var arm_detached: bool = false
var t_slot0: float = -10.0
var t_slot1: float = -10.0
var t_slot2: float = -10.0
var t_slot4: float = -10.0
var t_hurt: float = -10.0
var t_guard: float = -10.0
var t_rocket: float = -10.0
var events: Dictionary = {}
var _hero_feet_last: Vector2 = Vector2(560, 665)

# 首领状态
var boss_id: String = "warden"
var show_diver_beside: bool = true
var boss_wind: float = 0.0
var boss_hit_t: float = -10.0
var boss_lunge_t: float = -10.0
var boss_auto_wind: bool = false
var boss_break4: bool = false
var boss_break5: bool = false
var boss_side: int = -1
var matron_kind: String = "mother_pump"
var matron_fused: bool = false
var matron_grab: float = 0.0
var matron_shoulder_broken: bool = false
var boss_bud: float = 0.0
var boss_sealed: bool = false
var priest_kind: String = "priest_eyes"
var creator_phase: int = 1
var creator_kind: String = "mech"
var creator_opening: float = 0.0
var creator_injury: float = 0.0
var sovereign_echo: String = "bell"
var boss_debug_joints: Array = []

# 常规敌怪状态
var enemy_idx: int = 0
var enemy_broken: bool = false
var enemy_wind: float = 0.0
var enemy_hit_t: float = -10.0
var enemy_injury: float = 0.0
var enemy_faction: String = "wild"

# UI 控件引用（用于预设切换时同步显示）
var _ui := {}

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sound)
	var testing := "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args()
	if testing:
		sound.muted = true
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
	_setup_background()
	_build_ui()
	set_background(bg_key)
	_sync_ui_from_state()
	queue_redraw()

func _setup_background():
	bg_layer = Sprite2D.new()
	bg_layer.centered = false
	bg_layer.show_behind_parent = true
	bg_layer.z_index = -10
	bg_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = BG_SHADER
	bg_layer.material = bg_mat
	add_child(bg_layer)

func _load_raw_tex(path: String) -> Texture2D:
	if _bg_tex_cache.has(path):
		return _bg_tex_cache[path]
	if not FileAccess.file_exists(path):
		_bg_tex_cache[path] = null
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		_bg_tex_cache[path] = null
		return null
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_bg_tex_cache[path] = t
	return t

func set_background(key: String):
	bg_key = key
	_apply_background(0.0, _current_pointer())
	if not _syncing_ui and _ui.has("bg_opt"):
		_syncing_ui = true
		var opt: OptionButton = _ui["bg_opt"]
		for i in opt.item_count:
			if str(opt.get_item_metadata(i)) == bg_key:
				opt.select(i)
				break
		_syncing_ui = false
	queue_redraw()

func _apply_background(dt: float, pointer: Vector2):
	if bg_layer == null or bg_mat == null:
		return
	if bg_key == "studio":
		bg_layer.visible = false
		return
	if not lock_parallax:
		landscape.follow(pointer, maxf(dt, 0.016))
	var tex: Texture2D = null
	var stage_paths: Array = []
	var stage_mode: int = 0
	var use_grade := true
	match bg_key:
		"menu":
			tex = _load_raw_tex("res://art/menu/bg.png")
			stage_paths = DepthStage.MENU
			stage_mode = 1
			use_grade = false
		"reef":
			tex = _load_raw_tex("res://art/gate/canal.png")
			stage_paths = DepthStage.CANAL
			stage_mode = 2
		"bell":
			tex = _load_raw_tex("res://art/bell/workshop_bg.png")
			stage_paths = DepthStage.BELL
			stage_mode = 3
		"furnace":
			tex = _load_raw_tex("res://art/furnace/foundry.png")
			stage_paths = DepthStage.FURNACE
			stage_mode = 4
		"spire":
			tex = _load_raw_tex("res://art/spire/cathedral.png")
			stage_paths = DepthStage.SPIRE
			stage_mode = 3
		"chamber":
			tex = _load_raw_tex("res://art/chamber/ventricle.png")
		"endless":
			tex = _load_raw_tex(EnemyDraw.ENDLESS_BG)
	if tex == null:
		bg_layer.visible = false
		return
	bg_layer.visible = true
	bg_mat.set_shader_parameter("grade", use_grade)
	var depth_ok := false
	if not stage_paths.is_empty() and DisplayServer.get_name() != "headless" and landscape.load_planes(stage_paths):
		landscape.bind_planes(bg_mat, tex, stage_mode)
		landscape.animate(bg_mat, sim_time, false)
		tex = landscape.planes[0]
	else:
		bg_mat.set_shader_parameter("landscape", 0)
	if bg_key == "chamber" and DisplayServer.get_name() != "headless":
		var layers := EnemyDraw.CHAMBER_LAYERS
		var far_t: Texture2D = enemy_draw.tex(EnemyDraw.DEPTH_DIR + layers[0] + ".png")
		var mid_t: Texture2D = enemy_draw.tex(EnemyDraw.DEPTH_DIR + layers[1] + ".png")
		var front_t: Texture2D = enemy_draw.tex(EnemyDraw.DEPTH_DIR + layers[2] + ".png")
		if far_t and mid_t and front_t:
			tex = far_t
			depth_ok = true
			bg_mat.set_shader_parameter("middle", mid_t)
			bg_mat.set_shader_parameter("foreground", front_t)
			bg_mat.set_shader_parameter("parallax", landscape.view * 0.72 + Vector2(sin(sim_time * 0.61), cos(sim_time * 0.84)) * 0.22)
	bg_mat.set_shader_parameter("layered", depth_ok)
	bg_layer.texture = tex
	var tsz := tex.get_size()
	if bg_key == "endless":
		var pan_x := -22.0 + 18.0 * sin(sim_time * 0.7) - landscape.view.x * 20.0
		var pan_y := -14.0 - landscape.view.y * 12.0
		bg_layer.position = Vector2(pan_x, pan_y)
		bg_layer.scale = Vector2(1644.0 / maxf(1.0, tsz.x), 928.0 / maxf(1.0, tsz.y))
	else:
		bg_layer.position = Vector2.ZERO
		bg_layer.scale = Vector2(1600.0 / maxf(1.0, tsz.x), 900.0 / maxf(1.0, tsz.y))
	if use_grade:
		var g: Dictionary = ZONE_BG_GRADES.get(bg_key, ZONE_BG_GRADES["bell"])
		bg_mat.set_shader_parameter("exposure", float(g["exposure"]))
		bg_mat.set_shader_parameter("shadow_lift", float(g["shadow_lift"]))
		bg_mat.set_shader_parameter("contrast", float(g["contrast"]))
		bg_mat.set_shader_parameter("saturation", float(g["saturation"]))
		bg_mat.set_shader_parameter("haze_color", g["haze_color"])
		bg_mat.set_shader_parameter("haze_strength", float(g["haze_strength"]))
		bg_mat.set_shader_parameter("vignette", float(g["vignette"]))
		bg_mat.set_shader_parameter("top_hud_dim", float(g["top_hud_dim"]))

func _current_pointer() -> Vector2:
	if lock_parallax:
		return locked_mouse
	if get_viewport() != null:
		return get_local_mouse_position()
	return locked_mouse

func _process(delta: float):
	var dt := 0.0 if paused else delta * time_scale
	_advance_sim(dt)
	_apply_background(delta, _current_pointer())
	_update_status_text()
	queue_redraw()

func _advance_sim(dt: float):
	sim_time += dt
	if loop_action == "walk":
		walk_phase += dt * 6.5
	elif loop_action == "demo":
		demo_clock += dt
		var phase_t := fposmod(demo_clock, 7.5)
		var step_id := 0
		if phase_t < 1.2:
			step_id = 0
		elif phase_t < 2.5:
			step_id = 1
		elif phase_t < 3.8:
			step_id = 2
		elif phase_t < 5.0:
			step_id = 3
		elif phase_t < 6.1:
			step_id = 4
		else:
			step_id = 5
			walk_phase += dt * 6.5
		if step_id != demo_step_idx:
			demo_step_idx = step_id
			match step_id:
				1: trigger_action("slot0")
				2: trigger_action("slot1")
				3: trigger_action("slot4")
				4: trigger_action("hurt")
	if boss_auto_wind and mode == "boss":
		var cycle := fposmod(sim_time * 0.55, 1.0)
		if cycle < 0.65:
			boss_wind = smoothstep(0.08, 0.62, cycle)
		elif cycle < 0.78:
			boss_wind = 1.0 - smoothstep(0.65, 0.78, cycle)
			if sim_time - boss_lunge_t > 0.6:
				boss_lunge_t = sim_time
		else:
			boss_wind = 0.0
		if _ui.has("sl_boss_wind"):
			_syncing_ui = true
			_ui["sl_boss_wind"]["slider"].value = boss_wind
			_ui["sl_boss_wind"]["label"].text = "%.2f" % boss_wind
			_syncing_ui = false

func step_frame(frames: int = 1):
	paused = true
	_advance_sim(float(frames) / 30.0)
	_apply_background(1.0 / 30.0, _current_pointer())
	_sync_play_button()
	_update_status_text()
	queue_redraw()

# ==================== 公共配置 API ====================

func set_mode(m: String):
	if m not in ["diver", "boss", "enemy"]:
		return
	mode = m
	if mode == "boss" and auto_bg_for_boss:
		for b in BOSS_CATALOG:
			if b.id == boss_id:
				set_background(b.bg)
				break
	_sync_ui_from_state()
	queue_redraw()

func apply_bare():
	grip_preview = null
	parts = [-1, -1, -1, -1, -1, -1]
	weapons = {0: "", 1: "", 4: ""}
	organ_crowns = [false, false, false, false, false, false]
	gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	skeleton = "humanoid"
	aberration_tier = 0
	seam_bridge = false
	head_override = "helmet"
	lineage_override = ""
	unarmed = false
	arm_detached = false
	_sync_ui_from_state()
	queue_redraw()

func apply_starter():
	grip_preview = null
	parts = [0, 2, 4, 6, 7, 8]
	weapons = {0: "", 1: "", 4: ""}
	organ_crowns = [false, false, false, false, false, false]
	gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	skeleton = "humanoid"
	aberration_tier = 0
	seam_bridge = false
	head_override = "helmet"
	lineage_override = ""
	unarmed = false
	arm_detached = false
	_sync_ui_from_state()
	queue_redraw()

func apply_preset(idx: int):
	grip_preview = null
	if idx < 0 or idx >= LabData.DEV_PRESETS.size():
		return
	var spec: Dictionary = LabData.DEV_PRESETS[idx]
	var raw_p: Array = spec.get("parts", [])
	parts = [-1, -1, -1, -1, -1, -1]
	for s in mini(6, raw_p.size()):
		parts[s] = int(raw_p[s])
	weapons = {0: "", 1: "", 4: ""}
	var raw_w: Dictionary = spec.get("weapons", {})
	for k in raw_w:
		var si := int(str(k))
		if si in [0, 1, 4]:
			weapons[si] = str(raw_w[k])
	var raw_sd: Dictionary = spec.get("seeds", {})
	gene_seeds = {
		"frame": str(raw_sd.get("frame", "")),
		"dermal": str(raw_sd.get("dermal", "")),
		"gland": str(raw_sd.get("gland", "")),
	}
	skeleton = str(spec.get("skeleton", "humanoid"))
	aberration_tier = clampi(int(spec.get("aberration_tier", 0)), 0, 3)
	branch_side = int(spec.get("branch_idx", 0))
	head_override = "helmet"
	lineage_override = ""
	unarmed = false
	arm_detached = false
	_sync_ui_from_state()
	queue_redraw()

func apply_random():
	grip_preview = null
	for s in 6:
		var ids := Registry.slot_ids(s)
		parts[s] = int(ids[randi() % ids.size()]) if not ids.is_empty() else -1
	var wkeys: Array = ArmWeapons.LIST.keys()
	for s in [0, 1, 4]:
		weapons[s] = str(wkeys[randi() % wkeys.size()]) if randf() < 0.72 else ""
	skeleton = Registry.SKELETONS[randi() % Registry.SKELETONS.size()]
	var frames := [""]
	var dermals := [""]
	var glands := [""]
	for sid in LabData.GENE_SEEDS:
		match str(LabData.GENE_SEEDS[sid].slot):
			"frame": frames.append(sid)
			"dermal": dermals.append(sid)
			"gland": glands.append(sid)
	gene_seeds["frame"] = frames[randi() % frames.size()]
	gene_seeds["dermal"] = dermals[randi() % dermals.size()]
	gene_seeds["gland"] = glands[randi() % glands.size()]
	aberration_tier = randi() % 4
	_sync_ui_from_state()
	queue_redraw()

func set_organ(slot: int, organ_id: int):
	if slot < 0 or slot >= 6:
		return
	parts[slot] = organ_id
	if slot == 0: grip_preview = null
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func set_weapon(slot: int, weapon_id: String):
	if slot not in [0, 1, 4]:
		return
	weapons[slot] = weapon_id if (weapon_id == "" or ArmWeapons.LIST.has(weapon_id)) else ""
	if slot == 0: grip_preview = null
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func set_skeleton(skel: String):
	if skel not in Registry.SKELETONS:
		return
	skeleton = skel
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func set_seed(slot_key: String, seed_id: String):
	if slot_key not in ["frame", "dermal", "gland"]:
		return
	gene_seeds[slot_key] = seed_id
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func trigger_action(action: String):
	var clk := int(sim_time * 100.0)
	match action:
		"slot0":
			t_slot0 = sim_time
			events["weapon_start0"] = clk
		"slot1":
			t_slot1 = sim_time
			t_guard = sim_time
			events["weapon_start1"] = clk
		"slot2":
			t_slot2 = sim_time
		"slot4":
			t_slot4 = sim_time
			t_rocket = sim_time
			events["weapon_start4"] = clk
		"hurt":
			t_hurt = sim_time
		"toggle_arm_state":
			grip_preview = null
			if not unarmed and not arm_detached:
				unarmed = true
			elif unarmed:
				unarmed = false
				arm_detached = true
			else:
				unarmed = false
				arm_detached = false
			_sync_ui_from_state()
		"boss_hit":
			boss_hit_t = sim_time
		"boss_lunge":
			boss_lunge_t = sim_time
		"enemy_hit":
			enemy_hit_t = sim_time
	queue_redraw()

func set_boss(id: String):
	boss_id = id
	if auto_bg_for_boss:
		for b in BOSS_CATALOG:
			if b.id == id:
				set_background(b.bg)
				break
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func set_enemy(idx: int):
	enemy_idx = clampi(idx, 0, ENEMY_CATALOG.size() - 1)
	if not _syncing_ui:
		_sync_ui_from_state()
	queue_redraw()

func reset_view():
	stage_zoom = 1.0
	stage_pan = Vector2.ZERO
	queue_redraw()

func toggle_ui():
	ui_visible = not ui_visible
	if top_bar:
		top_bar.visible = ui_visible
	if right_drawer:
		right_drawer.visible = ui_visible
	if bottom_bar:
		bottom_bar.visible = ui_visible
	if restore_btn:
		restore_btn.visible = not ui_visible
	queue_redraw()

func return_to_menu():
	sound.play("ui_back", -12)
	if get_tree() != null:
		get_tree().change_scene_to_file("res://menu.tscn")

# ==================== 渲染核心 ====================

func point(_idx: int = 0) -> Vector2:
	return _hero_feet_last + Vector2(360.0 * stage_zoom, -135.0 * stage_zoom)

func _build_diver_effects() -> Dictionary:
	var fx_all := {}
	for s in 6:
		# Hide the main-arm attachments without discarding the selected loadout.
		if s == 0 and (unarmed or arm_detached or grip_preview != null):
			continue
		var fx := {}
		var pid: int = int(parts[s])
		if pid >= 0 and Registry.DEFINITIONS.has(pid):
			var def: Dictionary = Registry.DEFINITIONS[pid]
			var b3: Array = def.get("branch3", [])
			if not b3.is_empty():
				fx["branch"] = str(b3[mini(branch_side, b3.size() - 1)][0])
			var b8: Array = def.get("branch8", [])
			if organ_crowns[s] and not b8.is_empty():
				fx["tier"] = 8
				fx["branch8"] = str(b8[mini(branch_side, b8.size() - 1)][0])
		if s in [0, 1, 4]:
			var wid := str(weapons.get(s, ""))
			if wid != "" and ArmWeapons.LIST.has(wid):
				fx["weapon"] = wid
				fx["weapon_quality"] = "purple"
				fx["weapon_level"] = 5 if weapon_evo5 else 0
				fx["weapon_picks"] = LabData.dev_default_weapon_picks(wid) if weapon_evo5 else {}
		fx_all[s] = fx
	return fx_all

func _build_diver_pose() -> Dictionary:
	var a0 := sim_time - t_slot0
	var a1 := sim_time - t_slot1
	var a2 := sim_time - t_slot2
	var a4 := sim_time - t_slot4
	var slot0_age := a0 if (a0 >= 0.0 and a0 < 0.65) else -1.0
	var slot1_age := a1 if (a1 >= 0.0 and a1 < 0.65) else -1.0
	var slot2_age := a2 if (a2 >= 0.0 and a2 < 0.65) else -1.0
	var slot4_age := a4 if (a4 >= 0.0 and a4 < 0.65) else -1.0
	var hurt := clampf(1.0 - (sim_time - t_hurt) / 0.36, 0.0, 1.0) if (sim_time >= t_hurt and sim_time - t_hurt < 0.36) else 0.0
	var rocket := clampf(1.0 - (sim_time - t_rocket) / 0.55, 0.0, 1.0) if (sim_time >= t_rocket and sim_time - t_rocket < 0.55) else 0.0
	# Each organ already has its own slot-age curve. Only layer the matching combat event on top.
	var guard_f := clampf(1.0 - (sim_time - t_guard) / 0.35, 0.0, 1.0) if parts[1] == 2 and sim_time >= t_guard else 0.0
	var equipped := not unarmed and not arm_detached and grip_preview == null
	var thrust := smoothstep(0.05, 0.7, maxf(0.0, 1.0 - a0 / 0.53)) if equipped and parts[0] == 0 and a0 >= 0.0 else 0.0
	var slash := maxf(0.0, 1.0 - a0 / 0.47) if equipped and parts[0] in [-1, 1] and a0 >= 0.0 else 0.0
	var walking := loop_action == "walk" or (loop_action == "demo" and demo_step_idx == 5)
	return {
		"combat": true,
		"skeleton": skeleton,
		"depth_25d": depth_25d,
		"walk": 1.0 if walking else 0.0,
		"walk_phase": walk_phase,
		"stride": 0.45 if walking else 0.0,
		"block": 1.0 if loop_action == "block" else guard_f,
		"counter": guard_f,
		"hurt": hurt,
		"thrust": thrust,
		"slash": slash,
		"extension": 460.0,
		"rocket": rocket,
		"slot0_age": slot0_age,
		"slot1_age": slot1_age,
		"slot2_age": slot2_age,
		"slot4_age": slot4_age,
		"gene_seeds": gene_seeds,
		"aberration_tier": aberration_tier,
		"seam_bridge": seam_bridge,
		"pressure": pressure,
		"heat": pressure,
		"mild_gore": mild_gore,
		"unarmed": unarmed,
		"grip_preview": grip_preview,
		"hunter": hunter if hunter_active() else null,
		"human_legs": parts[5] < 0,
		"human_head": head_override not in ["servo","twin"] and (parts[3] in [-1,6] or not diver.has_piece(parts[3])),
		"hunter_knife": not arm_detached and not unarmed and (grip_preview.kind == 0 if grip_preview != null else (parts[0]<0 and weapons[0]=="")),
		"arm_detached": arm_detached,
		"head": head_override,
		"lineage": lineage_override,
		"pustules": 4,
		"eggs": 3,
	}

func _sync_v3_disabled(target_diver):
	target_diver.v3_disabled_groups.clear()
	if hunter_active():
		return
	for grp in v3_groups:
		if grp == "arm" and grip_preview != null:
			continue
		if not bool(v3_groups[grp]):
			target_diver.v3_disabled_groups[grp] = true

func _ensure_aberration_rig() -> Node2D:
	if aberration_rig == null:
		aberration_rig = AberrationRig.new(Vector2i(1024, 1024), Vector2(512, 780), true)
		add_child(aberration_rig)
	return aberration_rig

func _draw_studio_grid(ground_y: float):
	draw_rect(Rect2(0, 0, 1600, 900), Color("071519"))
	var grid_col := Color("123038")
	for gx in range(0, 1601, 64):
		ln(Vector2(gx, 0), Vector2(gx, 900), grid_col, 1.0)
	for gy in range(0, 901, 64):
		ln(Vector2(0, gy), Vector2(1600, gy), grid_col, 1.0)
	ln(Vector2(0, ground_y), Vector2(1600, ground_y), Color("d4a25e88"), 2.0)
	var cx := (560.0 if ui_visible else 800.0) + stage_pan.x
	ln(Vector2(cx, 60), Vector2(cx, ground_y + 24), Color("5df7eb33"), 1.2)

func _draw_diver_at(feet: Vector2, base_zoom: float, look_target: Vector2):
	_hero_feet_last = feet
	var effects := _build_diver_effects()
	var pose := _build_diver_pose()
	var draw_zoom := base_zoom * stage_zoom
	_sync_v3_disabled(diver)
	if use_aberration_shader and aberration_tier > 0 and DisplayServer.get_name() != "headless":
		var rig := _ensure_aberration_rig()
		_sync_v3_disabled(rig.inner_canvas.diver)
		var rig_zoom := clampf(draw_zoom, 0.35, 1.45)
		rig.configure(parts, rig_zoom, sim_time, look_target - feet, pose, effects, AberrationDraw.shader_params_for_tier(aberration_tier))
		draw_texture(rig.get_processed_texture(), feet - rig.feet_offset)
		rig.sync_joints_to(diver, feet)
	else:
		diver.draw(self, parts, feet, draw_zoom, sim_time, look_target, pose, effects)
	draw_set_transform(Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_sim.effects = effects
	_sim.clock = int(sim_time * 100.0)
	ArmWeapons.draw_combat(self, _sim, diver.joints, {"mild_gore": mild_gore})
	draw_set_transform(Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_boss_at(feet: Vector2):
	boss_debug_joints.clear()
	var hit := clampf(1.0 - (sim_time - boss_hit_t) / 0.36, 0.0, 1.0) if (sim_time >= boss_hit_t and sim_time - boss_hit_t < 0.36) else 0.0
	var lunge := clampf(1.0 - (sim_time - boss_lunge_t) / 0.41, 0.0, 1.0) if (sim_time >= boss_lunge_t and sim_time - boss_lunge_t < 0.41) else 0.0
	var wind := clampf(boss_wind, 0.0, 1.0)
	var tint := Color(1.0 + hit * 1.3, 1.0 + hit * 0.75 - wind * 0.1, 1.0 + hit * 0.55 - wind * 0.15, 1.0)
	match boss_id:
		"warden":
			var angle := hit * 0.09 + 0.015 * sin(sim_time * 2.6) - wind * 0.05
			var sc := 0.74 * stage_zoom
			var bosspos := feet + Vector2(wind * 24.0 - lunge * 110.0, 0.0) * stage_zoom
			var xf := Transform2D(angle, Vector2.ONE * sc, 0.0, bosspos)
			glow(bosspos + Vector2(0, -12 * stage_zoom), 280 * stage_zoom, Color(0, 0.05, 0.05, 0.85), 0.13)
			if wind > 0.05:
				PartVfx.draw_boss_pulse_wave(self, Transform2D.IDENTITY, "boss_aura_fire", bosspos + Vector2(-40, -170) * stage_zoom, (185.0 + wind * 55.0) * stage_zoom, sim_time, 0.12, clampf(2.4 - wind * 0.9, 1.2, 2.4), Color(1.0, 0.68, 0.34, 0.45 + wind * 0.42))
			else:
				PartVfx.draw_boss_seal(self, Transform2D.IDENTITY, "boss_aura_fire", bosspos + Vector2(0, -14 * stage_zoom), 175.0 * stage_zoom, sim_time * 0.35, Color(1.0, 0.52, 0.18, 0.28), 0.22)
			var boss_tex: Texture2D = enemy_draw.tex("res://art/gate/parts.png")
			if not enemy_draw.draw_warden_body_depth(self, xf, sim_time, tint, wind) and boss_tex:
				draw_set_transform(bosspos, angle, Vector2.ONE * sc)
				draw_texture_rect_region(boss_tex, Rect2(WARDEN_BODY.position - Vector2(1130, 500), WARDEN_BODY.size), WARDEN_BODY, tint)
				draw_set_transform(Vector2.ZERO)
			PartVfx.draw_steam_vent(self, Transform2D.IDENTITY, bosspos + Vector2(68, -228).rotated(angle) * stage_zoom, -PI * 0.36, sim_time, 0.14, 1.15 + wind * 0.75, 1.22 * stage_zoom)
			PartVfx.draw_steam_vent(self, Transform2D.IDENTITY, bosspos + Vector2(-42, -242).rotated(angle) * stage_zoom, -PI * 0.64, sim_time, 0.62, 1.15 + wind * 0.75, 1.18 * stage_zoom)
			PartVfx.draw_embers(self, Transform2D.IDENTITY, bosspos + Vector2(16, -190).rotated(angle) * stage_zoom, sim_time, 0.33, 0.95 + wind * 0.8, 1.1 * stage_zoom)
			var drill_p: Vector2 = xf * EnemyDraw.warden_port(4, sim_time, wind)
			var shield_p: Vector2 = xf * EnemyDraw.warden_port(5, sim_time, wind)
			boss_debug_joints.append({"label": "P4 肉钻", "pos": drill_p})
			boss_debug_joints.append({"label": "P5 锯盾", "pos": shield_p})
			if not boss_break4 and boss_tex:
				var d_rev := PartVfx.rev_pulse(sim_time, clampf(2.6 - wind * 1.1, 1.3, 2.6), 0.25)
				var eff_drev := clampf(maxf(0.24, maxf(float(d_rev.rev), wind)), 0.0, 1.0)
				var dj: Vector2 = d_rev.jitter * (4.5 * eff_drev * stage_zoom)
				var d_tint := tint * (1.15 if boss_side == 4 else 0.94)
				draw_set_transform(drill_p + dj, angle + 0.04 * sin(sim_time * 4.0), Vector2.ONE * (0.44 + wind * 0.06) * stage_zoom)
				draw_texture_rect_region(boss_tex, Rect2(WARDEN_DRILL.position - Vector2(707, 752), WARDEN_DRILL.size), WARDEN_DRILL, d_tint)
				PartVfx.draw_drill_rev(self, Transform2D.IDENTITY, drill_p + dj, angle + PI, (265.0 + wind * 65.0) * stage_zoom, eff_drev, sim_time, 0.25, 1.28 * stage_zoom, wind > 0.30)
				if boss_side == 4:
					draw_set_transform(Vector2.ZERO)
					arc(drill_p + Vector2(-145 * stage_zoom, 0).rotated(angle), 92 * stage_zoom, 2.1, 4.2, H, 3.5)
			else:
				draw_set_transform(Vector2.ZERO)
				glow(drill_p, 52 * stage_zoom, Color(R, 0.7))
				PartVfx.draw_broken_stump_fx(self, Transform2D.IDENTITY, drill_p, sim_time, 0.22, true, 1.25 * stage_zoom)
			if not boss_break5 and boss_tex:
				var s_rev := PartVfx.rev_pulse(sim_time, 2.9, 0.58)
				var s_spin := angle + sim_time * (0.45 + wind * 1.4) + float(s_rev.rev) * 1.35
				draw_set_transform(shield_p, s_spin, Vector2.ONE * 0.40 * stage_zoom)
				draw_texture_rect_region(boss_tex, Rect2(WARDEN_SHIELD.position - Vector2(1153, 757), WARDEN_SHIELD.size), WARDEN_SHIELD, tint)
				if boss_side == 5:
					draw_set_transform(Vector2.ZERO)
					arc(shield_p, 106 * stage_zoom, -0.8, 1.8, H, 3.5)
			else:
				draw_set_transform(Vector2.ZERO)
				glow(shield_p, 48 * stage_zoom, Color(R, 0.65))
				PartVfx.draw_broken_stump_fx(self, Transform2D.IDENTITY, shield_p, sim_time, 0.66, true, 1.22 * stage_zoom)
		"overseer":
			var angle := hit * 0.08 + 0.014 * sin(sim_time * 2.5) - wind * 0.045
			var sc := 0.66 * stage_zoom
			var bosspos := feet + Vector2(wind * 24.0 - lunge * 110.0, 0.0) * stage_zoom
			var body_pivot := Vector2(bosspos.x, bosspos.y - 218.0 * stage_zoom)
			var xf := Transform2D(angle, Vector2.ONE * sc, 0.0, body_pivot)
			glow(bosspos + Vector2(0, -10 * stage_zoom), 295 * stage_zoom, Color(0, 0.04, 0.06, 0.85), 0.13)
			PartVfx.draw_boss_seal(self, Transform2D.IDENTITY, "boss_bell_wave", bosspos + Vector2(0, -10 * stage_zoom), 182.0 * stage_zoom, sim_time * 0.28, Color(1.0, 0.86, 0.52, 0.34 + wind * 0.24), 0.22)
			PartVfx.draw_boss_pulse_wave(self, Transform2D.IDENTITY, "boss_bell_wave", body_pivot + Vector2(0, -18 * stage_zoom), (185.0 + wind * 58.0) * stage_zoom, sim_time, 0.18, clampf(2.6 - wind * 0.95, 1.25, 2.6), Color(1.0, 0.88, 0.58, 0.62 + wind * 0.32))
			var overseer_tex: Texture2D = enemy_draw.tex("res://art/bell/overseer.png")
			if not enemy_draw.draw_overseer_body_depth(self, xf, sim_time, tint, wind) and overseer_tex:
				draw_set_transform(body_pivot, angle, Vector2.ONE * sc)
				draw_texture_rect_region(overseer_tex, Rect2(-OVERSEER_BODY.size * 0.5, OVERSEER_BODY.size), OVERSEER_BODY, tint)
				draw_set_transform(Vector2.ZERO)
			PartVfx.draw_steam_vent(self, Transform2D.IDENTITY, body_pivot + Vector2(74, -112).rotated(angle) * stage_zoom, -PI * 0.35, sim_time, 0.12, 1.1 + wind * 0.7, 1.2 * stage_zoom)
			PartVfx.draw_steam_vent(self, Transform2D.IDENTITY, body_pivot + Vector2(-60, -118).rotated(angle) * stage_zoom, -PI * 0.65, sim_time, 0.60, 1.1 + wind * 0.7, 1.18 * stage_zoom)
			var hand_p: Vector2 = xf * (EnemyDraw.CLOCK_HAND - EnemyDraw.CLOCK_PIVOT + EnemyDraw.clock_offset(EnemyDraw.CLOCK_HAND / OVERSEER_BODY.size, sim_time, wind))
			var plate_p: Vector2 = xf * (EnemyDraw.CLOCK_CHEST - EnemyDraw.CLOCK_PIVOT)
			boss_debug_joints.append({"label": "P4 钟槌", "pos": hand_p})
			boss_debug_joints.append({"label": "P5 胸甲", "pos": plate_p})
			if not boss_break5 and overseer_tex:
				draw_set_transform(plate_p, angle, Vector2.ONE * 0.40 * stage_zoom)
				draw_texture_rect_region(overseer_tex, Rect2(Vector2(-141, -151), OVERSEER_PLATE.size), OVERSEER_PLATE, tint * (1.16 if boss_side == 5 else 0.94))
				if boss_side == 5:
					draw_set_transform(Vector2.ZERO)
					arc(plate_p, 66 * stage_zoom, -0.7, 2.1, H, 3.6)
			else:
				draw_set_transform(Vector2.ZERO)
				glow(plate_p, 66 * stage_zoom, Color("ff8038", 0.76))
				PartVfx.draw_broken_stump_fx(self, Transform2D.IDENTITY, plate_p, sim_time, 0.45, true, 1.25 * stage_zoom)
			if not boss_break4 and overseer_tex:
				var swing := angle + 0.05 + sin(sim_time * 2.6) * 0.12 + wind * 0.46 - lunge * 0.35
				var scale_h := (0.52 + wind * 0.04) * stage_zoom
				draw_set_transform(hand_p, swing, Vector2.ONE * scale_h)
				draw_texture_rect_region(overseer_tex, Rect2(Vector2(-433, -138), OVERSEER_HAMMER.size), OVERSEER_HAMMER, tint * (1.16 if boss_side == 4 else 0.94))
				var head_p := hand_p + Vector2(-337 * scale_h, 0).rotated(swing)
				PartVfx.draw_embers(self, Transform2D.IDENTITY, head_p, sim_time, 0.28, 0.95 + wind * 0.9, 1.1 * stage_zoom)
				if wind > 0.12:
					PartVfx.draw_electric_arcs(self, Transform2D.IDENTITY, hand_p, head_p, sim_time, 0.19, Color("ffd875"), 1.0 + wind * 1.1, 1.15 * stage_zoom)
				if boss_side == 4:
					draw_set_transform(Vector2.ZERO)
					arc(head_p, 88 * stage_zoom, 1.9, 4.3, H, 3.8)
			else:
				draw_set_transform(Vector2.ZERO)
				glow(hand_p, 54 * stage_zoom, Color(R, 0.74))
				PartVfx.draw_broken_stump_fx(self, Transform2D.IDENTITY, hand_p, sim_time, 0.72, true, 1.22 * stage_zoom)
		"matron":
			var m_opts := {
				"hit_f": hit,
				"wind": wind,
				"side": boss_side,
				"grab_prog": matron_grab,
				"fused": matron_fused,
				"shoulder_broken": matron_shoulder_broken,
				"pump_broken": boss_break4,
				"heart_broken": boss_break5,
				"shoulder_wind": wind if matron_kind == "matron_shoulder_bite" else 0.0,
				"pump_wind": wind if matron_kind == "mother_pump" else 0.0,
				"heart_wind": wind if matron_kind == "mother_furnace" else 0.0,
				"bud": boss_bud,
				"sealed": boss_sealed,
			}
			var m_sc := 0.82 * stage_zoom
			enemy_draw.draw_matron(self, {}, feet, m_sc, sim_time, m_opts)
			var mxf := EnemyDraw.matron_transform(feet, m_sc, sim_time, m_opts)
			boss_debug_joints.append({"label": "P4 血泵", "pos": mxf * EnemyDraw.matron_anchor(4, m_opts, false)})
			boss_debug_joints.append({"label": "P5 炉心", "pos": mxf * EnemyDraw.matron_anchor(5, m_opts, false)})
		"priest":
			var broken_v := 4 if boss_break4 else (5 if boss_break5 else -1)
			var p_sc := 1.0 * stage_zoom
			enemy_draw.draw_priest(self, feet, p_sc, sim_time, {
				"hit": hit,
				"wind": wind,
				"kind": priest_kind,
				"broken": broken_v,
				"side": boss_side,
				"bud": boss_bud,
				"sealed": boss_sealed,
			})
			var pxf := EnemyDraw.priest_transform(feet, p_sc, sim_time, hit, wind)
			var pjs := EnemyDraw.priest_joints(sim_time, wind)
			boss_debug_joints.append({"label": "P4 冠冕", "pos": pxf * pjs[0]})
			boss_debug_joints.append({"label": "P5 菌肺", "pos": pxf * pjs[1]})
		"creator":
			var c_sc := 0.34 * stage_zoom
			var c_pose := {
				"injury": creator_injury,
				"phase": creator_phase,
				"kind": creator_kind,
				"side": boss_side,
				"locked": false,
				"hit": hit,
				"arm_broken": boss_break4,
				"heart_broken": boss_break5,
				"arm_wind": wind,
				"heart_wind": wind * 0.85,
				"attach": 1.0,
				"opening": creator_opening,
			}
			enemy_draw.draw_creator(self, feet, c_sc, sim_time, c_pose)
			var cxf := EnemyDraw.creator_transform(feet, c_sc, sim_time, c_pose)
			boss_debug_joints.append({"label": "P4 换装臂", "pos": cxf * EnemyDraw.creator_anchor(4, sim_time, c_pose)})
			boss_debug_joints.append({"label": "P5 圣心", "pos": cxf * EnemyDraw.creator_anchor(5, sim_time, c_pose)})
		"sovereign":
			var s_sc := 0.94 * stage_zoom
			var s_feet := feet + Vector2(wind * 22.0 - lunge * 100.0, 0.0) * stage_zoom
			enemy_draw.draw_endless_sovereign(self, s_feet, s_sc, sim_time, {
				"hit": hit,
				"wind": wind,
				"side": boss_side,
				"arm_broken": boss_break4,
				"core_broken": boss_break5,
				"echo_mode": sovereign_echo,
			})
			boss_debug_joints.append({"label": "P4 巨臂", "pos": enemy_draw.sovereign_joint_world(4, s_feet, s_sc, sim_time, hit, wind, false)})
			boss_debug_joints.append({"label": "P5 胸核", "pos": enemy_draw.sovereign_joint_world(5, s_feet, s_sc, sim_time, hit, wind, false)})
	draw_set_transform(Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_enemy_at(pos: Vector2):
	var spec: Dictionary = ENEMY_CATALOG[clampi(enemy_idx, 0, ENEMY_CATALOG.size() - 1)]
	var hit := clampf(1.0 - (sim_time - enemy_hit_t) / 0.36, 0.0, 1.0) if (sim_time >= enemy_hit_t and sim_time - enemy_hit_t < 0.36) else 0.0
	var wind := clampf(enemy_wind, 0.0, 1.0)
	var sc := float(spec.scale) * stage_zoom
	var u := {
		"hp": int(100.0 * (1.0 - enemy_injury * 0.75)),
		"max_hp": 100,
		"shell": 0 if enemy_broken else 30,
		"faction_variant": enemy_faction,
		"limbs": [
			{"broken": enemy_broken, "socket_id": "arm_socket", "faction_variant": enemy_faction},
			{"broken": enemy_broken, "socket_id": "shoulder_socket", "faction_variant": enemy_faction},
		],
	}
	var z := str(spec.zone)
	var sp := int(spec.sp)
	match z:
		"reef":
			if sp == 1:
				enemy_draw.draw_crab(self, u, pos, sc, sim_time, hit, wind)
			else:
				enemy_draw.draw_split_reef(self, sp, u, pos, sc, sim_time, hit, wind)
		"bell":
			enemy_draw.draw_bell_chassis(self, sp, u, pos, sc, sim_time, hit, wind)
		"furnace":
			match sp:
				0: enemy_draw.draw_hound(self, u, pos, sc, sim_time, hit, wind)
				1: enemy_draw.draw_sentinel(self, u, pos, sc, sim_time, hit, wind)
				2: enemy_draw.draw_spider(self, u, pos, sc, sim_time, {"hit_f": hit, "wind": wind, "shaking": wind > 0.4})
				3: enemy_draw.draw_pump_priest(self, u, pos, sc, sim_time, hit, wind)
		"spire":
			enemy_draw.draw_spire(self, sp, u, pos, sc, sim_time, hit, wind)
		"chamber":
			if sp == 0:
				enemy_draw.draw_fission_angel(self, u, pos, sc, sim_time, hit, wind)
			else:
				enemy_draw.draw_chamber_court(self, sp, u, pos, sc, sim_time, hit, wind)
	draw_set_transform(Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_joint_markers():
	draw_set_transform(Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if mode == "diver" or (mode in ["boss", "enemy"] and show_diver_beside):
		for s in mini(6, diver.joints.size()):
			var jp: Vector2 = diver.joints[s]
			if not jp.is_finite():
				continue
			ring(jp, 9.0, Color("5df7eb"), 2.0)
			disk(jp, 3.2, Color("ffdf95"))
			var tag := "%d:%s" % [s, Registry.SLOTS[s]]
			draw_string_outline(ui_font, jp + Vector2(12, 4), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color("041318d8"))
			draw_string(ui_font, jp + Vector2(12, 4), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ef2ec"))
	if mode == "boss":
		for item in boss_debug_joints:
			var bp: Vector2 = item.pos
			if not bp.is_finite():
				continue
			ring(bp, 12.0, Color("ff8048"), 2.4)
			disk(bp, 4.0, Color("fff1cf"))
			draw_string_outline(ui_font, bp + Vector2(14, 5), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color("041318e0"))
			draw_string(ui_font, bp + Vector2(14, 5), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffbe7e"))

func _draw():
	var center_x := (560.0 if ui_visible else 800.0) + stage_pan.x
	var ground_y := 670.0 + stage_pan.y
	if bg_key == "studio":
		_draw_studio_grid(ground_y)
	var look_pt := _current_pointer()
	match mode:
		"diver":
			var z_base := 1.05 if skeleton == "crawler" else 0.96
			_draw_diver_at(Vector2(center_x, ground_y), z_base, look_pt)
		"boss":
			if show_diver_beside:
				var diver_x := center_x - 265.0 * stage_zoom
				var boss_x := center_x + 215.0 * stage_zoom
				var z_hero := 0.72 if skeleton == "crawler" else 0.64
				_draw_diver_at(Vector2(diver_x, ground_y), z_hero, Vector2(boss_x, ground_y - 180.0 * stage_zoom))
				_draw_boss_at(Vector2(boss_x, ground_y))
			else:
				_draw_boss_at(Vector2(center_x + 40.0 * stage_zoom, ground_y))
		"enemy":
			if show_diver_beside:
				var diver_x := center_x - 235.0 * stage_zoom
				var enemy_x := center_x + 175.0 * stage_zoom
				var z_hero := 0.74 if skeleton == "crawler" else 0.66
				_draw_diver_at(Vector2(diver_x, ground_y), z_hero, Vector2(enemy_x, ground_y - 130.0 * stage_zoom))
				_draw_enemy_at(Vector2(enemy_x, ground_y - 110.0 * stage_zoom))
			else:
				_draw_enemy_at(Vector2(center_x, ground_y - 120.0 * stage_zoom))
	if show_joints:
		_draw_joint_markers()

# ==================== 输入与快捷键 ====================

func _pointer_in_ui(p: Vector2) -> bool:
	if not ui_visible:
		return restore_btn != null and restore_btn.get_global_rect().has_point(p)
	return p.x >= 1124.0 or p.y <= 62.0 or p.y >= 852.0

func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				return_to_menu()
				get_viewport().set_input_as_handled()
				return
			KEY_SPACE:
				paused = not paused
				_sync_play_button()
				get_viewport().set_input_as_handled()
				return
			KEY_M:
				if mode == "diver":
					select_model(not use_hunter)
					get_viewport().set_input_as_handled()
				return
			KEY_H, KEY_TAB:
				toggle_ui()
				get_viewport().set_input_as_handled()
				return
			KEY_G:
				show_joints = not show_joints
				_sync_ui_from_state()
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
			KEY_R:
				reset_view()
				get_viewport().set_input_as_handled()
				return
			KEY_LEFT:
				if paused:
					step_frame(-1)
					get_viewport().set_input_as_handled()
					return
			KEY_RIGHT:
				if paused:
					step_frame(1)
					get_viewport().set_input_as_handled()
					return
			KEY_1:
				trigger_action("slot0" if mode == "diver" else ("boss_lunge" if mode == "boss" else "enemy_hit"))
				return
			KEY_2:
				trigger_action("slot1" if mode == "diver" else "boss_hit")
				return
			KEY_3:
				trigger_action("slot2")
				return
			KEY_4:
				if mode == "boss":
					boss_break4 = not boss_break4
					_sync_ui_from_state()
					queue_redraw()
				else:
					trigger_action("slot4")
				return
			KEY_5:
				if mode == "boss":
					boss_break5 = not boss_break5
					_sync_ui_from_state()
					queue_redraw()
				else:
					trigger_action("hurt")
				return
			KEY_6:
				if mode == "diver":
					trigger_action("toggle_arm_state")
				return
			KEY_7, KEY_8, KEY_9:
				if mode == "diver":
					select_grip(event.keycode - KEY_7)
					return
	if event is InputEventMouseButton:
		var p: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and not _pointer_in_ui(p):
			stage_zoom = clampf(stage_zoom * 1.1, 0.45, 2.2)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and not _pointer_in_ui(p):
			stage_zoom = clampf(stage_zoom / 1.1, 0.45, 2.2)
			queue_redraw()
		elif event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed and not _pointer_in_ui(p):
				dragging = true
				drag_start = p
				pan_start = stage_pan
			elif not event.pressed:
				dragging = false
	elif event is InputEventMouseMotion and dragging:
		stage_pan = pan_start + (event.position - drag_start)
		queue_redraw()

# ==================== UI 主题与构建 ====================

func _make_box(bg: Color, border: Color, border_w: int = 1, radius: int = 4, pad_h: int = 8, pad_v: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _build_theme() -> Theme:
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 13
	th.set_color("font_color", "Label", Color("f2e6cc"))
	th.set_color("font_color", "Button", Color("f2e6cc"))
	th.set_color("font_hover_color", "Button", Color("fff4d4"))
	th.set_color("font_pressed_color", "Button", Color("101b1e"))
	th.set_color("font_color", "CheckBox", Color("e8dcc2"))
	th.set_color("font_hover_color", "CheckBox", Color("fff4d4"))
	th.set_color("font_color", "OptionButton", Color("f2e6cc"))
	th.set_stylebox("panel", "PanelContainer", _make_box(Color("07191ee6"), Color("b98d4ecc"), 1, 5, 10, 8))
	th.set_stylebox("normal", "Button", _make_box(Color("0d282fdd"), Color("4a6e72"), 1, 4, 8, 4))
	th.set_stylebox("hover", "Button", _make_box(Color("163d46ee"), Color("d4a25e"), 1, 4, 8, 4))
	th.set_stylebox("pressed", "Button", _make_box(Color("e6c281"), Color("ffe5a8"), 1, 4, 8, 4))
	th.set_stylebox("focus", "Button", _make_box(Color("14363fee"), Color("7ef2ec"), 1, 4, 8, 4))
	th.set_stylebox("normal", "OptionButton", _make_box(Color("0b2329ee"), Color("5b7876"), 1, 4, 8, 4))
	th.set_stylebox("hover", "OptionButton", _make_box(Color("14363fee"), Color("d4a25e"), 1, 4, 8, 4))
	th.set_stylebox("pressed", "OptionButton", _make_box(Color("19414aee"), Color("ffe5a8"), 1, 4, 8, 4))
	th.set_stylebox("panel", "PopupMenu", _make_box(Color("081d23fa"), Color("b98d4e"), 1, 4, 6, 6))
	return th

func _add_section_header(parent: VBoxContainer, text: String):
	var sep := HSeparator.new()
	sep.modulate = Color("b98d4e66")
	parent.add_child(sep)
	var lb := Label.new()
	lb.text = text
	lb.add_theme_color_override("font_color", Color("efbf73"))
	lb.add_theme_font_size_override("font_size", 14)
	parent.add_child(lb)

func _add_slider_row(parent: VBoxContainer, title: String, min_v: float, max_v: float, step_v: float, init_v: float, on_change: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lb := Label.new()
	lb.text = title
	lb.custom_minimum_size = Vector2(98, 0)
	row.add_child(lb)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sl)
	var val_lb := Label.new()
	val_lb.text = "%.2f" % init_v
	val_lb.custom_minimum_size = Vector2(40, 0)
	val_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lb.add_theme_color_override("font_color", Color("7ef2ec"))
	row.add_child(val_lb)
	sl.value_changed.connect(func(v: float):
		val_lb.text = "%.2f" % v
		if not _syncing_ui:
			on_change.call(v)
			queue_redraw()
	)
	parent.add_child(row)
	return {"slider": sl, "label": val_lb}

func _build_ui():
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	var root_ctl := Control.new()
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.theme = _build_theme()
	ui_layer.add_child(root_ctl)

	# 顶部工具条
	top_bar = PanelContainer.new()
	top_bar.position = Vector2(14, 12)
	top_bar.size = Vector2(1102, 44)
	root_ctl.add_child(top_bar)
	var thbox := HBoxContainer.new()
	thbox.add_theme_constant_override("separation", 6)
	top_bar.add_child(thbox)

	var back_btn := Button.new()
	back_btn.text = "← 主菜单"
	back_btn.pressed.connect(return_to_menu)
	thbox.add_child(back_btn)

	var bg_opt := OptionButton.new()
	bg_opt.custom_minimum_size = Vector2(158, 0)
	for i in BG_LIST.size():
		bg_opt.add_item(BG_LIST[i].name)
		bg_opt.set_item_metadata(i, BG_LIST[i].key)
	bg_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			set_background(str(bg_opt.get_item_metadata(idx)))
	)
	thbox.add_child(bg_opt)
	_ui["bg_opt"] = bg_opt

	var play_btn := Button.new()
	play_btn.text = "暂停"
	play_btn.custom_minimum_size = Vector2(56, 0)
	play_btn.pressed.connect(func():
		paused = not paused
		_sync_play_button()
	)
	thbox.add_child(play_btn)
	_ui["play_btn"] = play_btn

	var speed_btns := {}
	for sp in [0.25, 0.5, 1.0, 1.5]:
		var sb := Button.new()
		sb.text = str(sp) + "x"
		sb.toggle_mode = true
		sb.button_pressed = is_equal_approx(time_scale, sp)
		sb.pressed.connect(func():
			time_scale = sp
			_sync_speed_buttons()
		)
		thbox.add_child(sb)
		speed_btns[sp] = sb
	_ui["speed_btns"] = speed_btns

	var prev_f := Button.new()
	prev_f.text = "−1帧"
	prev_f.pressed.connect(func(): step_frame(-1))
	thbox.add_child(prev_f)

	var next_f := Button.new()
	next_f.text = "+1帧"
	next_f.pressed.connect(func(): step_frame(1))
	thbox.add_child(next_f)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thbox.add_child(spacer)

	var joints_btn := Button.new()
	joints_btn.text = "锚点(G)"
	joints_btn.toggle_mode = true
	joints_btn.toggled.connect(func(on: bool):
		if not _syncing_ui:
			show_joints = on
			queue_redraw()
	)
	thbox.add_child(joints_btn)
	_ui["joints_btn"] = joints_btn

	var lock_btn := Button.new()
	lock_btn.text = "锁视差"
	lock_btn.toggle_mode = true
	lock_btn.toggled.connect(func(on: bool):
		if not _syncing_ui:
			lock_parallax = on
			if on:
				locked_mouse = get_local_mouse_position()
	)
	thbox.add_child(lock_btn)
	_ui["lock_btn"] = lock_btn

	var reset_btn := Button.new()
	reset_btn.text = "重置(R)"
	reset_btn.pressed.connect(reset_view)
	thbox.add_child(reset_btn)

	var hide_btn := Button.new()
	hide_btn.text = "隐藏(H)"
	hide_btn.pressed.connect(toggle_ui)
	thbox.add_child(hide_btn)

	# 隐藏 UI 时的悬浮恢复按钮
	restore_btn = Button.new()
	restore_btn.text = "显示面板 (H)"
	restore_btn.position = Vector2(1458, 14)
	restore_btn.size = Vector2(128, 34)
	restore_btn.visible = false
	restore_btn.pressed.connect(toggle_ui)
	root_ctl.add_child(restore_btn)

	# 底部状态条
	bottom_bar = PanelContainer.new()
	bottom_bar.position = Vector2(14, 856)
	bottom_bar.size = Vector2(1102, 34)
	root_ctl.add_child(bottom_bar)
	status_label = Label.new()
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("c8d8d4"))
	status_label.add_theme_font_size_override("font_size", 12)
	bottom_bar.add_child(status_label)

	# 右侧配置抽屉
	right_drawer = PanelContainer.new()
	right_drawer.position = Vector2(1130, 12)
	right_drawer.size = Vector2(458, 878)
	root_ctl.add_child(right_drawer)

	var drawer_vb := VBoxContainer.new()
	drawer_vb.add_theme_constant_override("separation", 8)
	right_drawer.add_child(drawer_vb)

	# 顶部 3 模式切换
	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 6)
	drawer_vb.add_child(mode_hb)
	var mode_btns := {}
	for spec in [["diver", "主角试装 (72器/36武)"], ["boss", "2.5D 首领 (6)"], ["enemy", "章节敌怪 (20)"]]:
		var mb := Button.new()
		mb.text = spec[1]
		mb.toggle_mode = true
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(func(): set_mode(spec[0]))
		mode_hb.add_child(mb)
		mode_btns[spec[0]] = mb
	_ui["mode_btns"] = mode_btns

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_vb.add_child(scroll)

	var pages_holder := VBoxContainer.new()
	pages_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_holder.add_theme_constant_override("separation", 6)
	scroll.add_child(pages_holder)

	var page_diver := VBoxContainer.new()
	page_diver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_diver.add_theme_constant_override("separation", 6)
	pages_holder.add_child(page_diver)
	_ui["page_diver"] = page_diver
	_build_diver_page(page_diver)

	var page_boss := VBoxContainer.new()
	page_boss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_boss.add_theme_constant_override("separation", 6)
	pages_holder.add_child(page_boss)
	_ui["page_boss"] = page_boss
	_build_boss_page(page_boss)

	var page_enemy := VBoxContainer.new()
	page_enemy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_enemy.add_theme_constant_override("separation", 6)
	pages_holder.add_child(page_enemy)
	_ui["page_enemy"] = page_enemy
	_build_enemy_page(page_enemy)

func _build_diver_page(parent: VBoxContainer):
	var models := HBoxContainer.new()
	parent.add_child(models)
	for item in [["旧潜水员",select_model.bind(false)],["新猎人",select_model.bind(true)],["猎人初始装",hunter_start]]:
		var button := Button.new()
		button.text = item[0]
		button.toggle_mode = item[0] != "猎人初始装"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(item[1])
		models.add_child(button)
	_ui.models = models
	_ui.model_note = Label.new()
	parent.add_child(_ui.model_note)
	_add_section_header(parent, "主臂握持样板　·　1 攻击　再选一次还原")
	var grip_row := HBoxContainer.new()
	parent.add_child(grip_row)
	_ui["grips"] = []
	for i in Grip.NAMES.size():
		var sample := Button.new()
		sample.text = "[%d] %s" % [7+i, Grip.NAMES[i]]
		sample.toggle_mode = true
		sample.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sample.pressed.connect(select_grip.bind(i))
		grip_row.add_child(sample)
		_ui.grips.append(sample)
	_add_section_header(parent, "快速预设")
	var quick_grid := GridContainer.new()
	quick_grid.columns = 4
	quick_grid.add_theme_constant_override("h_separation", 4)
	quick_grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(quick_grid)
	for row in [["素体裸装", apply_bare], ["初装标配", apply_starter], ["随机配装", apply_random], ["清空武器", func():
		grip_preview = null
		weapons = {0: "", 1: "", 4: ""}
		_sync_ui_from_state()
		queue_redraw()
	]]:
		var b := Button.new()
		b.text = row[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(row[1])
		quick_grid.add_child(b)

	var preset_grid := GridContainer.new()
	preset_grid.columns = 2
	preset_grid.add_theme_constant_override("h_separation", 4)
	preset_grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(preset_grid)
	for pi in LabData.DEV_PRESETS.size():
		var pb := Button.new()
		pb.text = "%d. %s" % [pi + 1, str(LabData.DEV_PRESETS[pi].name)]
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.pressed.connect(func(): apply_preset(pi))
		preset_grid.add_child(pb)

	_add_section_header(parent, "动作演武与触发（快捷键 1–6）")
	var loop_hb := HBoxContainer.new()
	loop_hb.add_theme_constant_override("separation", 4)
	parent.add_child(loop_hb)
	var loop_btns := {}
	for ls in [["idle", "待机"], ["walk", "行走"], ["block", "格挡"], ["demo", "自动连招"]]:
		var lb := Button.new()
		lb.text = ls[1]
		lb.toggle_mode = true
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.pressed.connect(func():
			loop_action = ls[0]
			demo_step_idx = -1
			_sync_ui_from_state()
			queue_redraw()
		)
		loop_hb.add_child(lb)
		loop_btns[ls[0]] = lb
	_ui["loop_btns"] = loop_btns

	var act_grid := GridContainer.new()
	act_grid.columns = 3
	act_grid.add_theme_constant_override("h_separation", 4)
	act_grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(act_grid)
	for act in [["[1]主臂攻", "slot0"], ["[2]副臂技", "slot1"], ["[3]躯干脉冲", "slot2"], ["[4]背部齐射", "slot4"], ["[5]受击", "hurt"], ["[6]裸手/断臂", "toggle_arm_state"]]:
		var ab := Button.new()
		ab.text = act[0]
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.pressed.connect(func(): trigger_action(act[1]))
		act_grid.add_child(ab)

	_add_section_header(parent, "骨架与 2.5D 分层开关")
	var skel_hb := HBoxContainer.new()
	skel_hb.add_theme_constant_override("separation", 4)
	parent.add_child(skel_hb)
	var skel_btns := {}
	for sk in Registry.SKELETONS:
		var sb := Button.new()
		sb.text = str(Registry.SKELETON_NAMES[sk])
		sb.toggle_mode = true
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func(): set_skeleton(sk))
		skel_hb.add_child(sb)
		skel_btns[sk] = sb
	_ui["skel_btns"] = skel_btns

	var chk_depth := CheckBox.new()
	chk_depth.text = "开启 2.5D 偏航/景深/布料变形 (depth_25d)"
	chk_depth.toggled.connect(func(on: bool):
		if not _syncing_ui:
			depth_25d = on
			queue_redraw()
	)
	parent.add_child(chk_depth)
	_ui["chk_depth"] = chk_depth

	var v3_hb := HBoxContainer.new()
	v3_hb.add_theme_constant_override("separation", 4)
	parent.add_child(v3_hb)
	var v3_lbl := Label.new()
	v3_lbl.text = "V3分层:"
	v3_hb.add_child(v3_lbl)
	var v3_chks := {}
	for grp in [["arm", "臂"], ["leg", "腿"], ["head", "头"], ["torso", "躯干"]]:
		var cb := CheckBox.new()
		cb.text = grp[1]
		cb.toggled.connect(func(on: bool):
			if not _syncing_ui:
				v3_groups[grp[0]] = on
				if grp[0] == "arm" and not on:
					select_grip(-1)
				queue_redraw()
		)
		v3_hb.add_child(cb)
		v3_chks[grp[0]] = cb
	_ui["v3_chks"] = v3_chks

	var ab_hb := HBoxContainer.new()
	ab_hb.add_theme_constant_override("separation", 4)
	parent.add_child(ab_hb)
	var ab_lbl := Label.new()
	ab_lbl.text = "畸变阶:"
	ab_hb.add_child(ab_lbl)
	var ab_btns := {}
	for tier in 4:
		var tb := Button.new()
		tb.text = "T%d" % tier
		tb.toggle_mode = true
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func():
			aberration_tier = tier
			_sync_ui_from_state()
			queue_redraw()
		)
		ab_hb.add_child(tb)
		ab_btns[tier] = tb
	_ui["ab_btns"] = ab_btns

	var fx_hb := HBoxContainer.new()
	fx_hb.add_theme_constant_override("separation", 6)
	parent.add_child(fx_hb)
	var chk_shader := CheckBox.new()
	chk_shader.text = "畸变Shader"
	chk_shader.toggled.connect(func(on: bool):
		if not _syncing_ui:
			use_aberration_shader = on
			queue_redraw()
	)
	fx_hb.add_child(chk_shader)
	_ui["chk_shader"] = chk_shader

	var chk_seam := CheckBox.new()
	chk_seam.text = "接缝肉桥"
	chk_seam.toggled.connect(func(on: bool):
		if not _syncing_ui:
			seam_bridge = on
			queue_redraw()
	)
	fx_hb.add_child(chk_seam)
	_ui["chk_seam"] = chk_seam

	var chk_mild := CheckBox.new()
	chk_mild.text = "低血腥"
	chk_mild.toggled.connect(func(on: bool):
		if not _syncing_ui:
			mild_gore = on
			queue_redraw()
	)
	fx_hb.add_child(chk_mild)
	_ui["chk_mild"] = chk_mild

	_ui["sl_pressure"] = _add_slider_row(parent, "压力 / 热能", 0.0, 1.0, 0.05, pressure, func(v: float): pressure = v)

	var hl_hb := HBoxContainer.new()
	hl_hb.add_theme_constant_override("separation", 6)
	parent.add_child(hl_hb)
	var head_opt := OptionButton.new()
	head_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for hs in [["helmet", "头饰: 默认"], ["servo", "头饰: 伺服颅"], ["twin", "头饰: 双生头"]]:
		var idx := head_opt.item_count
		head_opt.add_item(hs[1])
		head_opt.set_item_metadata(idx, hs[0])
	head_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			head_override = str(head_opt.get_item_metadata(idx))
			queue_redraw()
	)
	hl_hb.add_child(head_opt)
	_ui["head_opt"] = head_opt

	var lin_opt := OptionButton.new()
	lin_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ls in [["", "背饰: 无"], ["sacred", "背饰: 圣庭光环"], ["spine", "背饰: 脊骨背饰"]]:
		var idx := lin_opt.item_count
		lin_opt.add_item(ls[1])
		lin_opt.set_item_metadata(idx, ls[0])
	lin_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			lineage_override = str(lin_opt.get_item_metadata(idx))
			queue_redraw()
	)
	hl_hb.add_child(lin_opt)
	_ui["lin_opt"] = lin_opt

	_add_section_header(parent, "六槽器官配置（全部 72 件）")
	var branch_hb := HBoxContainer.new()
	branch_hb.add_theme_constant_override("separation", 6)
	parent.add_child(branch_hb)
	var b_lbl := Label.new()
	b_lbl.text = "+3/+8 分支:"
	branch_hb.add_child(b_lbl)
	var br_btns := {}
	for bi in 2:
		var bb := Button.new()
		bb.text = "左线分支" if bi == 0 else "右线分支"
		bb.toggle_mode = true
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.pressed.connect(func():
			branch_side = bi
			_sync_ui_from_state()
			queue_redraw()
		)
		branch_hb.add_child(bb)
		br_btns[bi] = bb
	_ui["br_btns"] = br_btns

	var organ_opts := []
	var crown_chks := []
	for s in 6:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var slb := Label.new()
		slb.text = Registry.SLOTS[s]
		slb.custom_minimum_size = Vector2(38, 0)
		row.add_child(slb)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.clip_text = true
		opt.add_item("[-1] 无 / 素体")
		opt.set_item_metadata(0, -1)
		for oid in Registry.slot_ids(s):
			var def: Dictionary = Registry.DEFINITIONS[oid]
			var idx := opt.item_count
			opt.add_item("%02d %s (%s)" % [oid, str(def.name), str(def.race)])
			opt.set_item_metadata(idx, oid)
		opt.item_selected.connect(func(idx: int):
			if not _syncing_ui:
				set_organ(s, int(opt.get_item_metadata(idx)))
		)
		row.add_child(opt)
		var cchk := CheckBox.new()
		cchk.text = "+8冠"
		cchk.toggled.connect(func(on: bool):
			if not _syncing_ui:
				organ_crowns[s] = on
				queue_redraw()
		)
		row.add_child(cchk)
		parent.add_child(row)
		organ_opts.append(opt)
		crown_chks.append(cchk)
	_ui["organ_opts"] = organ_opts
	_ui["crown_chks"] = crown_chks

	_add_section_header(parent, "武装配置（全部 36 把）")
	var chk_evo5 := CheckBox.new()
	chk_evo5.text = "启用紫+5 武器进化动效"
	chk_evo5.toggled.connect(func(on: bool):
		if not _syncing_ui:
			weapon_evo5 = on
			queue_redraw()
	)
	parent.add_child(chk_evo5)
	_ui["chk_evo5"] = chk_evo5

	var sorted_weapons: Array = []
	for fam in ArmWeapons.FAMILIES:
		for wid in ArmWeapons.LIST:
			if str(ArmWeapons.LIST[wid][0]) == fam:
				sorted_weapons.append(wid)

	var weapon_opts := {}
	for ws in [[0, "主臂武装"], [1, "副臂武装"], [4, "背部武装"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var lb := Label.new()
		lb.text = ws[1]
		lb.custom_minimum_size = Vector2(64, 0)
		row.add_child(lb)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.clip_text = true
		opt.add_item("无武装")
		opt.set_item_metadata(0, "")
		for wid in sorted_weapons:
			var info: Array = ArmWeapons.LIST[wid]
			var idx := opt.item_count
			opt.add_item("[%s] %s" % [str(info[0]), str(info[1])])
			opt.set_item_metadata(idx, wid)
		opt.item_selected.connect(func(idx: int):
			if not _syncing_ui:
				set_weapon(ws[0], str(opt.get_item_metadata(idx)))
		)
		row.add_child(opt)
		parent.add_child(row)
		weapon_opts[ws[0]] = opt
	_ui["weapon_opts"] = weapon_opts

	_add_section_header(parent, "基因种子（全部 12 枚）")
	var seed_opts := {}
	for ss in [["frame", "骨架种子"], ["dermal", "表皮种子"], ["gland", "腺体种子"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var lb := Label.new()
		lb.text = ss[1]
		lb.custom_minimum_size = Vector2(64, 0)
		row.add_child(lb)
		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.clip_text = true
		opt.add_item("无")
		opt.set_item_metadata(0, "")
		for sid in LabData.GENE_SEEDS:
			var sdef: Dictionary = LabData.GENE_SEEDS[sid]
			if str(sdef.slot) == ss[0]:
				var idx := opt.item_count
				opt.add_item(str(sdef.name))
				opt.set_item_metadata(idx, sid)
		opt.item_selected.connect(func(idx: int):
			if not _syncing_ui:
				set_seed(ss[0], str(opt.get_item_metadata(idx)))
		)
		row.add_child(opt)
		parent.add_child(row)
		seed_opts[ss[0]] = opt
	_ui["seed_opts"] = seed_opts

func _build_boss_page(parent: VBoxContainer):
	_add_section_header(parent, "选择 2.5D 分层首领")
	var boss_grid := GridContainer.new()
	boss_grid.columns = 2
	boss_grid.add_theme_constant_override("h_separation", 4)
	boss_grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(boss_grid)
	var boss_btns := {}
	for b in BOSS_CATALOG:
		var bb := Button.new()
		bb.text = b.name
		bb.toggle_mode = true
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.pressed.connect(func(): set_boss(b.id))
		boss_grid.add_child(bb)
		boss_btns[b.id] = bb
	_ui["boss_btns"] = boss_btns

	var chk_beside := CheckBox.new()
	chk_beside.text = "左侧同台显示当前配置主角（构图与体型对照）"
	chk_beside.toggled.connect(func(on: bool):
		if not _syncing_ui:
			show_diver_beside = on
			queue_redraw()
	)
	parent.add_child(chk_beside)
	_ui["chk_beside_boss"] = chk_beside

	var chk_autobg := CheckBox.new()
	chk_autobg.text = "切换首领时自动同步章节 2.5D 背景"
	chk_autobg.toggled.connect(func(on: bool):
		if not _syncing_ui:
			auto_bg_for_boss = on
	)
	parent.add_child(chk_autobg)
	_ui["chk_autobg"] = chk_autobg

	_add_section_header(parent, "通用动作与拆件状态")
	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 4)
	parent.add_child(act_hb)
	var b_lunge := Button.new()
	b_lunge.text = "[1]突刺"
	b_lunge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_lunge.pressed.connect(func(): trigger_action("boss_lunge"))
	act_hb.add_child(b_lunge)
	var b_hit := Button.new()
	b_hit.text = "[2]受击闪白"
	b_hit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_hit.pressed.connect(func(): trigger_action("boss_hit"))
	act_hb.add_child(b_hit)
	var b_auto := Button.new()
	b_auto.text = "自动蓄力循环"
	b_auto.toggle_mode = true
	b_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_auto.toggled.connect(func(on: bool):
		if not _syncing_ui:
			boss_auto_wind = on
	)
	act_hb.add_child(b_auto)
	_ui["boss_auto_btn"] = b_auto

	_ui["sl_boss_wind"] = _add_slider_row(parent, "蓄力 (wind)", 0.0, 1.0, 0.05, boss_wind, func(v: float):
		boss_auto_wind = false
		boss_wind = v
	)

	var brk_hb := HBoxContainer.new()
	brk_hb.add_theme_constant_override("separation", 8)
	parent.add_child(brk_hb)
	var chk_b4 := CheckBox.new()
	chk_b4.text = "拆部位4"
	chk_b4.toggled.connect(func(on: bool):
		if not _syncing_ui:
			boss_break4 = on
			queue_redraw()
	)
	brk_hb.add_child(chk_b4)
	_ui["chk_b4"] = chk_b4

	var chk_b5 := CheckBox.new()
	chk_b5.text = "拆部位5"
	chk_b5.toggled.connect(func(on: bool):
		if not _syncing_ui:
			boss_break5 = on
			queue_redraw()
	)
	brk_hb.add_child(chk_b5)
	_ui["chk_b5"] = chk_b5

	var side_hb := HBoxContainer.new()
	side_hb.add_theme_constant_override("separation", 4)
	parent.add_child(side_hb)
	var slb := Label.new()
	slb.text = "锁定标记:"
	side_hb.add_child(slb)
	var side_btns := {}
	for ss in [[-1, "无"], [4, "锁部位4"], [5, "锁部位5"]]:
		var sb := Button.new()
		sb.text = ss[1]
		sb.toggle_mode = true
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func():
			boss_side = ss[0]
			_sync_ui_from_state()
			queue_redraw()
		)
		side_hb.add_child(sb)
		side_btns[ss[0]] = sb
	_ui["side_btns"] = side_btns

	# 专属状态区：熔炉母机
	var sec_matron := VBoxContainer.new()
	sec_matron.add_theme_constant_override("separation", 6)
	parent.add_child(sec_matron)
	_ui["sec_matron"] = sec_matron
	_add_section_header(sec_matron, "熔炉母机专属状态")
	var mk_opt := OptionButton.new()
	for mk in [["mother_pump", "蓄力技: 血泵"], ["mother_furnace", "蓄力技: 炉心"], ["matron_shoulder_bite", "蓄力技: 肩颚"]]:
		var idx := mk_opt.item_count
		mk_opt.add_item(mk[1])
		mk_opt.set_item_metadata(idx, mk[0])
	mk_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			matron_kind = str(mk_opt.get_item_metadata(idx))
			queue_redraw()
	)
	sec_matron.add_child(mk_opt)
	var mf_hb := HBoxContainer.new()
	var chk_mfused := CheckBox.new()
	chk_mfused.text = "融合态"
	chk_mfused.toggled.connect(func(on: bool):
		if not _syncing_ui:
			matron_fused = on
			queue_redraw()
	)
	mf_hb.add_child(chk_mfused)
	var chk_msh := CheckBox.new()
	chk_msh.text = "肩颚破损"
	chk_msh.toggled.connect(func(on: bool):
		if not _syncing_ui:
			matron_shoulder_broken = on
			queue_redraw()
	)
	mf_hb.add_child(chk_msh)
	var chk_mseal := CheckBox.new()
	chk_mseal.text = "灼封"
	chk_mseal.toggled.connect(func(on: bool):
		if not _syncing_ui:
			boss_sealed = on
			queue_redraw()
	)
	mf_hb.add_child(chk_mseal)
	sec_matron.add_child(mf_hb)
	_add_slider_row(sec_matron, "抓取进度", 0.0, 1.0, 0.05, matron_grab, func(v: float): matron_grab = v)
	_add_slider_row(sec_matron, "再生芽进度", 0.0, 1.0, 0.05, boss_bud, func(v: float): boss_bud = v)

	# 专属状态区：灵视教士
	var sec_priest := VBoxContainer.new()
	sec_priest.add_theme_constant_override("separation", 6)
	parent.add_child(sec_priest)
	_ui["sec_priest"] = sec_priest
	_add_section_header(sec_priest, "灵视教士专属状态")
	var pk_opt := OptionButton.new()
	for pk in [["priest_eyes", "蓄力技: 菌眼射线"], ["priest_chant", "蓄力技: 灵视咏唱"]]:
		var idx := pk_opt.item_count
		pk_opt.add_item(pk[1])
		pk_opt.set_item_metadata(idx, pk[0])
	pk_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			priest_kind = str(pk_opt.get_item_metadata(idx))
			queue_redraw()
	)
	sec_priest.add_child(pk_opt)
	var chk_pseal := CheckBox.new()
	chk_pseal.text = "灼封再生芽"
	chk_pseal.toggled.connect(func(on: bool):
		if not _syncing_ui:
			boss_sealed = on
			queue_redraw()
	)
	sec_priest.add_child(chk_pseal)
	_add_slider_row(sec_priest, "再生芽进度", 0.0, 1.0, 0.05, boss_bud, func(v: float): boss_bud = v)

	# 专属状态区：造物主
	var sec_creator := VBoxContainer.new()
	sec_creator.add_theme_constant_override("separation", 6)
	parent.add_child(sec_creator)
	_ui["sec_creator"] = sec_creator
	_add_section_header(sec_creator, "造物主专属状态")
	var cp_hb := HBoxContainer.new()
	cp_hb.add_theme_constant_override("separation", 4)
	var cp_btns := {}
	for ph in [1, 2, 3]:
		var pb := Button.new()
		pb.text = "阶段 P%d" % ph
		pb.toggle_mode = true
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.pressed.connect(func():
			creator_phase = ph
			_sync_ui_from_state()
			queue_redraw()
		)
		cp_hb.add_child(pb)
		cp_btns[ph] = pb
	sec_creator.add_child(cp_hb)
	_ui["cp_btns"] = cp_btns
	var ck_hb := HBoxContainer.new()
	ck_hb.add_theme_constant_override("separation", 4)
	var ck_btns := {}
	for ck in [["mech", "机械臂"], ["bio", "血肉臂"], ["sacred", "圣骸臂"]]:
		var cb := Button.new()
		cb.text = ck[1]
		cb.toggle_mode = true
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func():
			creator_kind = ck[0]
			_sync_ui_from_state()
			queue_redraw()
		)
		ck_hb.add_child(cb)
		ck_btns[ck[0]] = cb
	sec_creator.add_child(ck_hb)
	_ui["ck_btns"] = ck_btns
	_add_slider_row(sec_creator, "展翼度", 0.0, 1.0, 0.05, creator_opening, func(v: float): creator_opening = v)
	_add_slider_row(sec_creator, "受伤度", 0.0, 1.0, 0.05, creator_injury, func(v: float): creator_injury = v)

	# 专属状态区：无尽主宰
	var sec_sov := VBoxContainer.new()
	sec_sov.add_theme_constant_override("separation", 6)
	parent.add_child(sec_sov)
	_ui["sec_sov"] = sec_sov
	_add_section_header(sec_sov, "无尽主宰回响模式")
	var se_hb := HBoxContainer.new()
	se_hb.add_theme_constant_override("separation", 4)
	var se_btns := {}
	for em in [["bell", "骨钟金"], ["furnace", "熔炉赤"], ["spire", "菌塔青"]]:
		var eb := Button.new()
		eb.text = em[1]
		eb.toggle_mode = true
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.pressed.connect(func():
			sovereign_echo = em[0]
			_sync_ui_from_state()
			queue_redraw()
		)
		se_hb.add_child(eb)
		se_btns[em[0]] = eb
	sec_sov.add_child(se_hb)
	_ui["se_btns"] = se_btns

func _build_enemy_page(parent: VBoxContainer):
	_add_section_header(parent, "选择章节常规敌怪（20 种）")
	var e_opt := OptionButton.new()
	e_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in ENEMY_CATALOG.size():
		var item: Dictionary = ENEMY_CATALOG[i]
		e_opt.add_item("[%s] %s" % [item.chapter, item.name])
		e_opt.set_item_metadata(i, i)
	e_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			set_enemy(idx)
	)
	parent.add_child(e_opt)
	_ui["enemy_opt"] = e_opt

	var e_grid := GridContainer.new()
	e_grid.columns = 2
	e_grid.add_theme_constant_override("h_separation", 4)
	e_grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(e_grid)
	var e_btns := []
	for i in ENEMY_CATALOG.size():
		var item: Dictionary = ENEMY_CATALOG[i]
		var eb := Button.new()
		eb.text = "%s · %s" % [item.chapter, item.name]
		eb.toggle_mode = true
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.pressed.connect(func(): set_enemy(i))
		e_grid.add_child(eb)
		e_btns.append(eb)
	_ui["enemy_btns"] = e_btns

	_add_section_header(parent, "敌怪状态控制")
	var chk_ebeside := CheckBox.new()
	chk_ebeside.text = "左侧同台显示当前配置主角"
	chk_ebeside.toggled.connect(func(on: bool):
		if not _syncing_ui:
			show_diver_beside = on
			queue_redraw()
	)
	parent.add_child(chk_ebeside)
	_ui["chk_beside_enemy"] = chk_ebeside

	var e_act := HBoxContainer.new()
	e_act.add_theme_constant_override("separation", 6)
	var eh_btn := Button.new()
	eh_btn.text = "触发受击闪白"
	eh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eh_btn.pressed.connect(func(): trigger_action("enemy_hit"))
	e_act.add_child(eh_btn)
	var chk_ebrk := CheckBox.new()
	chk_ebrk.text = "部位已破拆"
	chk_ebrk.toggled.connect(func(on: bool):
		if not _syncing_ui:
			enemy_broken = on
			queue_redraw()
	)
	e_act.add_child(chk_ebrk)
	_ui["chk_ebrk"] = chk_ebrk
	parent.add_child(e_act)

	_add_slider_row(parent, "蓄力 (wind)", 0.0, 1.0, 0.05, enemy_wind, func(v: float): enemy_wind = v)
	_add_slider_row(parent, "伤势 (injury)", 0.0, 1.0, 0.05, enemy_injury, func(v: float): enemy_injury = v)

	var fac_opt := OptionButton.new()
	for i in FACTIONS.size():
		fac_opt.add_item("派系变体: " + FACTIONS[i].name)
		fac_opt.set_item_metadata(i, FACTIONS[i].id)
	fac_opt.item_selected.connect(func(idx: int):
		if not _syncing_ui:
			enemy_faction = str(fac_opt.get_item_metadata(idx))
			queue_redraw()
	)
	parent.add_child(fac_opt)
	_ui["fac_opt"] = fac_opt

# ==================== UI 同步 ====================

func _sync_play_button():
	if _ui.has("play_btn"):
		_ui["play_btn"].text = "播放" if paused else "暂停"

func _sync_speed_buttons():
	if _ui.has("speed_btns"):
		for sp in _ui["speed_btns"]:
			_ui["speed_btns"][sp].button_pressed = is_equal_approx(time_scale, sp)

func _sync_ui_from_state():
	if _ui.is_empty():
		return
	_syncing_ui = true
	_sync_play_button()
	_sync_speed_buttons()
	_ui.models.get_child(0).set_pressed_no_signal(not use_hunter)
	_ui.models.get_child(1).set_pressed_no_signal(use_hunter)
	_ui.model_note.text = "当前为特殊骨架，使用原有躯体" if use_hunter and not hunter_active() else "[M] 同配装切换模型　[6] 空手 / 断臂"
	for i in _ui.grips.size():
		_ui.grips[i].set_pressed_no_signal(grip_preview != null and grip_preview.kind == i)
	if _ui.has("joints_btn"):
		_ui["joints_btn"].button_pressed = show_joints
	if _ui.has("lock_btn"):
		_ui["lock_btn"].button_pressed = lock_parallax
	for mk in _ui["mode_btns"]:
		_ui["mode_btns"][mk].button_pressed = (mk == mode)
	_ui["page_diver"].visible = (mode == "diver")
	_ui["page_boss"].visible = (mode == "boss")
	_ui["page_enemy"].visible = (mode == "enemy")

	for lk in _ui["loop_btns"]:
		_ui["loop_btns"][lk].button_pressed = (lk == loop_action)
	for sk in _ui["skel_btns"]:
		_ui["skel_btns"][sk].button_pressed = (sk == skeleton)
	_ui["chk_depth"].button_pressed = depth_25d
	for gk in _ui["v3_chks"]:
		_ui["v3_chks"][gk].disabled = hunter_active()
		_ui["v3_chks"][gk].button_pressed = bool(v3_groups[gk]) or (gk == "arm" and grip_preview != null)
	for t in _ui["ab_btns"]:
		_ui["ab_btns"][t].button_pressed = (t == aberration_tier)
	_ui["chk_shader"].button_pressed = use_aberration_shader
	_ui["chk_seam"].button_pressed = seam_bridge
	_ui["chk_mild"].button_pressed = mild_gore
	_ui["sl_pressure"]["slider"].value = pressure
	for i in _ui["head_opt"].item_count:
		if str(_ui["head_opt"].get_item_metadata(i)) == head_override:
			_ui["head_opt"].select(i)
			break
	for i in _ui["lin_opt"].item_count:
		if str(_ui["lin_opt"].get_item_metadata(i)) == lineage_override:
			_ui["lin_opt"].select(i)
			break
	for bi in _ui["br_btns"]:
		_ui["br_btns"][bi].button_pressed = (bi == branch_side)
	for s in 6:
		var opt: OptionButton = _ui["organ_opts"][s]
		for i in opt.item_count:
			if int(opt.get_item_metadata(i)) == int(parts[s]):
				opt.select(i)
				break
		_ui["crown_chks"][s].button_pressed = bool(organ_crowns[s])
	_ui["chk_evo5"].button_pressed = weapon_evo5
	for ws in [0, 1, 4]:
		var wopt: OptionButton = _ui["weapon_opts"][ws]
		var target_w := str(weapons.get(ws, ""))
		for i in wopt.item_count:
			if str(wopt.get_item_metadata(i)) == target_w:
				wopt.select(i)
				break
	for skey in ["frame", "dermal", "gland"]:
		var sopt: OptionButton = _ui["seed_opts"][skey]
		var target_s := str(gene_seeds.get(skey, ""))
		for i in sopt.item_count:
			if str(sopt.get_item_metadata(i)) == target_s:
				sopt.select(i)
				break

	# Boss UI 同步
	for bk in _ui["boss_btns"]:
		_ui["boss_btns"][bk].button_pressed = (bk == boss_id)
	_ui["chk_beside_boss"].button_pressed = show_diver_beside
	_ui["chk_autobg"].button_pressed = auto_bg_for_boss
	_ui["boss_auto_btn"].button_pressed = boss_auto_wind
	_ui["sl_boss_wind"]["slider"].value = boss_wind
	_ui["sl_boss_wind"]["label"].text = "%.2f" % boss_wind
	_ui["chk_b4"].button_pressed = boss_break4
	_ui["chk_b5"].button_pressed = boss_break5
	for b in BOSS_CATALOG:
		if b.id == boss_id:
			_ui["chk_b4"].text = "拆部位4 (%s)" % b.p4
			_ui["chk_b5"].text = "拆部位5 (%s)" % b.p5
			break
	for sk in _ui["side_btns"]:
		_ui["side_btns"][sk].button_pressed = (sk == boss_side)
	_ui["sec_matron"].visible = (boss_id == "matron")
	_ui["sec_priest"].visible = (boss_id == "priest")
	_ui["sec_creator"].visible = (boss_id == "creator")
	_ui["sec_sov"].visible = (boss_id == "sovereign")
	for ph in _ui["cp_btns"]:
		_ui["cp_btns"][ph].button_pressed = (ph == creator_phase)
	for ck in _ui["ck_btns"]:
		_ui["ck_btns"][ck].button_pressed = (ck == creator_kind)
	for em in _ui["se_btns"]:
		_ui["se_btns"][em].button_pressed = (em == sovereign_echo)

	# Enemy UI 同步
	_ui["enemy_opt"].select(enemy_idx)
	for i in _ui["enemy_btns"].size():
		_ui["enemy_btns"][i].button_pressed = (i == enemy_idx)
	_ui["chk_beside_enemy"].button_pressed = show_diver_beside
	_ui["chk_ebrk"].button_pressed = enemy_broken
	_syncing_ui = false

func _update_status_text():
	if status_label == null:
		return
	var subject := ""
	match mode:
		"diver":
			subject = "主角[%s] · yaw=%.2f · 2.5D=%s" % [Registry.SKELETON_NAMES.get(skeleton, skeleton), diver.yaw, "开" if depth_25d else "关"]
		"boss":
			var bname := boss_id
			for b in BOSS_CATALOG:
				if b.id == boss_id:
					bname = b.name
					break
			subject = "首领[%s] · wind=%.2f" % [bname, boss_wind]
		"enemy":
			var es: Dictionary = ENEMY_CATALOG[enemy_idx]
			subject = "敌怪[%s · %s]" % [es.chapter, es.name]
	status_label.text = "%s  |  缩放 %d%%  |  t=%.2fs  |  滚轮缩放 · 右键拖移 · 空格暂停 · 1-6动作 · G锚点 · H全屏 · Esc返回" % [subject, roundi(stage_zoom * 100.0), sim_time]
