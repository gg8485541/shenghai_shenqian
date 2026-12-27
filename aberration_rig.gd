extends Node2D
# 可复用的 2D 禁忌畸变角色渲染封装：
# 支持两种模式：
# 1. 直接显示模式（offscreen_only = false）：单 SubViewport -> Sprite2D(aberration.gdshader)，适合独立预览舞台。
# 2. 离屏纹理模式（offscreen_only = true）：双 SubViewport（inner_vp -> out_vp 内 Sprite2D(shader)），
#    调用方在 _draw() 原图层顺序中直接 draw_texture(rig.get_processed_texture(), feet - rig.feet_offset)，
#    彻底保证玻璃舱水光气泡、手术台槽位连线、战斗护膜/斩击与 HUD 全部自然叠在角色上方，零层级冲突。

const Diver := preload("res://diver.gd")
const AberrationDraw := preload("res://aberration_draw.gd")
const ABERRATION_SHADER := preload("res://shaders/aberration.gdshader")

class _DiverCanvas extends "res://ink.gd":
	signal drawn(seq: int)
	var diver = Diver.new()
	var parts := [0, 2, 4, 6, 7, 8]
	var feet := Vector2(380.0, 620.0)
	var zoom := 1.0
	var seconds := 1.2
	var target := Vector2(680.0, 320.0)
	var pose := {}
	var effects := {}
	var config_seq: int = 0
	var drawn_seq: int = -1

	func _ready():
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw():
		diver.draw(self, parts, feet, zoom, seconds, target, pose, effects)
		drawn_seq = config_seq
		drawn.emit(drawn_seq)

var viewport: SubViewport
var out_viewport: SubViewport = null
var inner_canvas: _DiverCanvas
var sprite: Sprite2D
var shader_mat: ShaderMaterial
var viewport_size := Vector2i(760, 760)
var feet_offset := Vector2(380.0, 620.0)
var offscreen_only := false
var _sync_target = null
var _sync_world_feet := Vector2.ZERO
var _first_draw_notified := false
var _sync_redraw_seq := -1

func _init(vp_size := Vector2i(760, 760), feet_pos := Vector2(380.0, 620.0), p_offscreen_only := false):
	viewport_size = vp_size
	feet_offset = feet_pos
	offscreen_only = p_offscreen_only

	viewport = SubViewport.new()
	viewport.size = viewport_size
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	inner_canvas = _DiverCanvas.new()
	inner_canvas.feet = feet_offset
	inner_canvas.drawn.connect(_on_inner_canvas_drawn)
	viewport.add_child(inner_canvas)

	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = viewport.get_texture()
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = ABERRATION_SHADER
	sprite.material = shader_mat

	if offscreen_only:
		out_viewport = SubViewport.new()
		out_viewport.size = viewport_size
		out_viewport.transparent_bg = true
		out_viewport.disable_3d = true
		out_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		out_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(out_viewport)
		sprite.position = Vector2.ZERO
		out_viewport.add_child(sprite)
	else:
		sprite.position = -feet_offset
		add_child(sprite)

func get_processed_texture() -> Texture2D:
	if out_viewport != null:
		return out_viewport.get_texture()
	return viewport.get_texture()

static func _joints_valid(joints: Array) -> bool:
	if joints.size() < 6:
		return false
	for s in 6:
		var jp = joints[s]
		if not (jp is Vector2) or not jp.is_finite() or jp == Vector2.ZERO:
			return false
	return true

static func _attack_curve(age: float, dur := 0.46) -> Vector3:
	if age < 0.0 or age >= dur:
		return Vector3.ZERO
	var u := clampf(age / dur, 0.0, 1.0)
	var ant := sin(clampf(u / 0.18, 0.0, 1.0) * PI) if u < 0.18 else 0.0
	var stk := sin(clampf((u - 0.12) / 0.36, 0.0, 1.0) * PI) if (u >= 0.12 and u < 0.48) else 0.0
	var rec := sin(clampf((u - 0.44) / 0.56, 0.0, 1.0) * PI) * 0.45 if u >= 0.44 else 0.0
	return Vector3(ant, stk, rec)

func has_drawn() -> bool:
	return inner_canvas != null and inner_canvas.drawn_seq >= 0 and _joints_valid(inner_canvas.diver.joints)

func is_joints_ready() -> bool:
	return inner_canvas != null and inner_canvas.drawn_seq == inner_canvas.config_seq and _joints_valid(inner_canvas.diver.joints)

func compute_local_joints() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if inner_canvas == null or inner_canvas.diver == null or inner_canvas.diver.sheets.size() < 3:
		return out
	var d = inner_canvas.diver
	var parts: Array = inner_canvas.parts
	var feet: Vector2 = inner_canvas.feet
	var zoom := float(inner_canvas.zoom)
	var t := float(inner_canvas.seconds)
	var pose: Dictionary = inner_canvas.pose
	var effects: Dictionary = inner_canvas.effects
	var seeds: Dictionary = pose.get("gene_seeds", {})
	var frame_seed := str(seeds.get("frame", ""))
	var len_sc := 1.22 if frame_seed == "seed_ossmodula" else (1.15 if frame_seed == "seed_chitin_limb" else (0.86 if frame_seed == "seed_fetal_coil" else 1.0))
	var bulk_sc := 1.18 if frame_seed == "seed_ossmodula" else (0.86 if frame_seed == "seed_chitin_limb" else (1.06 if frame_seed == "seed_fetal_coil" else 1.0))
	var root := Transform2D(0.0, Vector2(-zoom if bool(pose.get("mirror", false)) else zoom, zoom), 0.0, feet)
	var skel := str(pose.get("skeleton", "humanoid"))
	var drider := skel == "crawler"
	var is_hover := skel == "hover"
	if is_hover:
		var hover_lift := 76.0 * float(len_sc) + sin(t * 2.4) * 10.0
		var hover_move := clampf(maxf(float(pose.get("walk", 0.0)), maxf(float(pose.get("stride", 0.0)), float(pose.get("thrust", 0.0)) * 0.7)), 0.0, 1.0)
		var hover_lean := 0.025 * sin(t * 1.9) + hover_move * 0.11 - float(pose.get("hurt", 0.0)) * 0.12
		var pivot_local := Vector2(0.0, -190.0 * float(len_sc))
		root = root * Transform2D(0.0, Vector2(0.0, -hover_lift)) * Transform2D(0.0, pivot_local) * Transform2D(hover_lean, Vector2.ZERO) * Transform2D(0.0, -pivot_local)
	var body_atk := _attack_curve(float(pose.get("slot0_age", -1.0)), 0.48)
	var atk_shift := Vector2(-14.0 * body_atk.x + 26.0 * body_atk.y - 7.0 * body_atk.z, 6.0 * body_atk.x - 5.0 * body_atk.y) if bool(pose.get("combat", false)) else Vector2.ZERO
	var leg_id: int = int(parts[5]) if parts.size() > 5 else -1
	var has_custom_leg: bool = leg_id in [8, 9, 64, 65, 37, 36, 66, 71, 67, 68, 69, 70] and d.has_piece(leg_id)
	var waist_y := -186.0 * len_sc if is_hover else (-146.0 * len_sc if (frame_seed == "seed_fetal_coil" and not has_custom_leg) else (-212.0 * len_sc if (frame_seed == "seed_chitin_limb" and not has_custom_leg) else -186.0 * len_sc))
	var waist: Vector2
	var j5: Vector2
	if is_hover:
		waist = Vector2(-float(pose.get("hurt", 0.0)) * 18.0, waist_y) + atk_shift
		var hip_shift := Vector2(waist.x, waist.y - waist_y)
		if not has_custom_leg and AberrationDraw.has_assets() and frame_seed == "seed_fetal_coil":
			j5 = Vector2(26.0 * bulk_sc, -44.0 * len_sc)
		elif not has_custom_leg and AberrationDraw.has_assets() and frame_seed == "seed_chitin_limb":
			j5 = Vector2(44.0 * bulk_sc, -62.0 * len_sc)
		else:
			j5 = Vector2(24.0 * bulk_sc, -68.0 * len_sc) + hip_shift * 0.7
	elif drider:
		var walk := float(pose.get("walk", 0.0))
		var wp := float(pose.get("walk_phase", 0.0))
		var hurt := float(pose.get("hurt", 0.0))
		var bob := sin(t * 2.4) * 2.5 - absf(sin(wp * 2.0)) * 5.0 * walk
		var drider_waist := Vector2(-hurt * 16.0 + 14.0 * bulk_sc, -178.0 * len_sc + bob)
		j5 = drider_waist + Vector2(-6.0 * bulk_sc, 40.0 * len_sc)
		waist = drider_waist + atk_shift * 0.6
	else:
		var walk_bob := absf(sin(float(pose.get("walk_phase", 0.0)))) * 7.0 * float(pose.get("walk", 0.0))
		waist = Vector2(-float(pose.get("hurt", 0.0)) * 18.0, waist_y + sin(t * 2.3) * 3.0 - walk_bob) + atk_shift
		if not has_custom_leg and AberrationDraw.has_assets() and frame_seed == "seed_fetal_coil":
			j5 = Vector2(26.0 * bulk_sc, -44.0 * len_sc)
		elif not has_custom_leg and AberrationDraw.has_assets() and frame_seed == "seed_chitin_limb":
			j5 = Vector2(44.0 * bulk_sc, -62.0 * len_sc)
		else:
			j5 = Vector2(38.0 * bulk_sc, -57.0 * len_sc)
	var neck := waist + (Vector2(8.0 * bulk_sc, -198.0 * len_sc) if is_hover else (Vector2(42.0 * bulk_sc, -142.0 * len_sc) if frame_seed == "seed_fetal_coil" else (Vector2(44.0 * bulk_sc, -166.0 * len_sc) if frame_seed == "seed_chitin_limb" else Vector2(3.0, -163.0 * len_sc))))
	var j4 := waist + (Vector2(-78.0 * bulk_sc, -106.0 * len_sc) if is_hover else Vector2(-87.0 * bulk_sc, -94.0 * len_sc))
	var shoulder := waist + (Vector2(54.0 * bulk_sc, -134.0 * len_sc) if is_hover else Vector2(49.0 * bulk_sc, -123.0 * len_sc))
	var off_shoulder := waist + (Vector2(-46.0 * bulk_sc, -130.0 * len_sc) if is_hover else Vector2(-45.0 * bulk_sc, -121.0 * len_sc))
	var c2 := _attack_curve(float(pose.get("slot2_age", -1.0)), 0.42)
	var j2 := waist + Vector2((14.0 if is_hover else 22.0) * bulk_sc + c2.y * 8.0, (-98.0 if is_hover else -84.0) * len_sc)
	var j3 := neck + Vector2(38.0, -52.0)
	var j0: Vector2
	if bool(pose.get("arm_detached", false)):
		j0 = shoulder
	else:
		var id0: int = int(parts[0]) if parts.size() > 0 else -1
		var fx0: Dictionary = effects.get(0, {})
		var reach := float(pose.get("thrust", 0.0))
		var slash := float(pose.get("slash", 0.0))
		var c0 := _attack_curve(float(pose.get("slot0_age", -1.0)), 0.48)
		var speed := 4.5 if str(fx0.get("instinct", "")) == "irritable" else 2.1
		var is_thrust := id0 in [0, 11, 15]
		var is_slash := id0 in [1, 10, 17, 39]
		var is_whip := id0 == 14
		var is_cannon := id0 in [12, 13, 16]
		var is_stitch := id0 == 38
		var arm_delta := -0.62 * maxf(reach, slash)
		if is_slash:
			arm_delta = minf(arm_delta, -0.78 * c0.y) + 0.42 * c0.x + 0.14 * c0.z
		elif is_thrust:
			arm_delta = minf(arm_delta, -0.54 * c0.y) + 0.34 * c0.x
		elif is_whip:
			arm_delta = 0.55 * c0.x - 0.95 * c0.y + 0.25 * c0.z
		elif is_cannon:
			arm_delta = -0.35 * c0.y + 0.18 * c0.z
		elif is_stitch:
			arm_delta = sin(t * 24.0) * 0.28 * c0.y
		else:
			arm_delta += 0.28 * c0.x - 0.65 * c0.y
		var combat := bool(pose.get("combat", false))
		var arm_angle := (-0.77 if combat else -0.28) + arm_delta + sin(t * speed) * 0.035
		var sh_shift := Vector2(-14.0 * c0.x + 22.0 * c0.y - 6.0 * c0.z, -6.0 * c0.y) if combat else Vector2.ZERO
		if is_cannon:
			sh_shift = Vector2(-18.0 * c0.y + 6.0 * c0.z, -8.0 * c0.y)
		j0 = shoulder + sh_shift + Vector2(-5.0, 116.0).rotated(arm_angle)
	var id1: int = int(parts[1]) if parts.size() > 1 else -1
	var guard := float(pose.get("block", 0.0))
	var c1 := _attack_curve(float(pose.get("slot1_age", -1.0)), 0.44)
	var s_angle := 0.24 + 0.035 * sin(t * 2.3) - guard * 1.56 + c1.x * 0.35 - c1.y * 0.88 + c1.z * 0.18
	var wrist := off_shoulder + Vector2(-2.0, 132.0).rotated(s_angle) + Vector2(c1.y * 22.0, -c1.y * 10.0)
	if id1 == 2:
		wrist = wrist.lerp(Vector2(168.0, -240.0), guard)
	var j1 := wrist
	for jp in [j0, j1, j2, j3, j4, j5]:
		out.append(root * jp)
	return out

func compute_world_joints(world_feet: Vector2) -> Array[Vector2]:
	var local := compute_local_joints()
	var delta := world_feet - feet_offset
	var out: Array[Vector2] = []
	for jp in local:
		out.append(jp + delta)
	return out

func _apply_joints(target_diver, local_joints: Array, world_feet: Vector2) -> float:
	if target_diver == null or local_joints.size() < 6:
		return 0.0
	var delta := world_feet - feet_offset
	var max_diff := 0.0
	for s in 6:
		var jp: Vector2 = local_joints[s]
		if jp.is_finite() and jp != Vector2.ZERO:
			var next_pos := jp + delta
			var prev_pos: Vector2 = target_diver.joints[s]
			if prev_pos.is_finite() and prev_pos != Vector2.ZERO:
				max_diff = maxf(max_diff, prev_pos.distance_to(next_pos))
			else:
				max_diff = maxf(max_diff, 999.0)
			target_diver.joints[s] = next_pos
	return max_diff

func sync_joints_to(target_diver, world_feet: Vector2):
	if target_diver == null or inner_canvas == null or inner_canvas.diver == null:
		return
	_sync_target = target_diver
	_sync_world_feet = world_feet
	if is_joints_ready():
		_apply_joints(target_diver, inner_canvas.diver.joints, world_feet)
		return
	var predicted := compute_local_joints()
	if _joints_valid(predicted):
		_apply_joints(target_diver, predicted, world_feet)
	elif _joints_valid(inner_canvas.diver.joints):
		_apply_joints(target_diver, inner_canvas.diver.joints, world_feet)

func _on_inner_canvas_drawn(_seq: int):
	if inner_canvas == null or inner_canvas.diver == null:
		return
	if not _joints_valid(inner_canvas.diver.joints):
		return
	var max_diff := 0.0
	if _sync_target != null:
		max_diff = _apply_joints(_sync_target, inner_canvas.diver.joints, _sync_world_feet)
	if (not _first_draw_notified) or (max_diff > 0.5 and _sync_redraw_seq != inner_canvas.drawn_seq):
		_first_draw_notified = true
		_sync_redraw_seq = inner_canvas.drawn_seq
		var p := get_parent()
		if p is CanvasItem:
			p.queue_redraw()

func configure(parts: Array, zoom: float, seconds: float, target_local: Vector2, pose: Dictionary = {}, effects: Dictionary = {}, shader_params: Dictionary = {}):
	inner_canvas.parts = parts.duplicate()
	inner_canvas.feet = feet_offset
	inner_canvas.zoom = zoom
	inner_canvas.seconds = seconds
	inner_canvas.target = feet_offset + target_local
	inner_canvas.pose = pose.duplicate(true)
	inner_canvas.effects = effects.duplicate(true)
	inner_canvas.config_seq += 1
	inner_canvas.queue_redraw()

	var rim_ink := float(shader_params.get("rim_ink", 0.55))

	shader_mat.set_shader_parameter("rim_ink", rim_ink)
	if shader_params.has("shadow_lift"):
		shader_mat.set_shader_parameter("shadow_lift", float(shader_params["shadow_lift"]))
	if shader_params.has("exposure"):
		shader_mat.set_shader_parameter("exposure", float(shader_params["exposure"]))
	if shader_params.has("rim_light"):
		shader_mat.set_shader_parameter("rim_light", float(shader_params["rim_light"]))
	if shader_params.has("rim_color"):
		shader_mat.set_shader_parameter("rim_color", shader_params["rim_color"])
