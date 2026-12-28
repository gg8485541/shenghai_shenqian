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
	if inner_canvas == null or inner_canvas.diver == null or inner_canvas.diver.sheets.size() < 3:
		return []
	return inner_canvas.diver.predict_joints(
		inner_canvas.parts,
		inner_canvas.feet,
		float(inner_canvas.zoom),
		float(inner_canvas.seconds),
		inner_canvas.target,
		inner_canvas.pose,
		inner_canvas.effects
	)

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
	var sx := -zoom if bool(pose.get("mirror", false)) else zoom
	var look_local := Vector2(target_local.x / (sx if absf(sx) > 0.001 else 1.0), target_local.y / maxf(0.001, zoom))
	var yaw := Diver.compute_yaw(seconds, look_local, pose)

	shader_mat.set_shader_parameter("rim_ink", rim_ink)
	shader_mat.set_shader_parameter("motion_time", seconds)
	shader_mat.set_shader_parameter("yaw", yaw)
	shader_mat.set_shader_parameter("sheen_strength", float(shader_params.get("sheen_strength", 0.24 if bool(pose.get("depth_25d", true)) else 0.0)))
	if shader_params.has("shadow_lift"):
		shader_mat.set_shader_parameter("shadow_lift", float(shader_params["shadow_lift"]))
	if shader_params.has("exposure"):
		shader_mat.set_shader_parameter("exposure", float(shader_params["exposure"]))
	if shader_params.has("rim_light"):
		shader_mat.set_shader_parameter("rim_light", float(shader_params["rim_light"]))
	if shader_params.has("rim_color"):
		shader_mat.set_shader_parameter("rim_color", shader_params["rim_color"])
