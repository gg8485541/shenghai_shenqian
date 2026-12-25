extends Node2D
# 可复用的 2D 禁忌畸变角色渲染封装：
# 支持两种模式：
# 1. 直接显示模式（offscreen_only = false）：单 SubViewport -> Sprite2D(aberration.gdshader)，适合独立预览舞台。
# 2. 离屏纹理模式（offscreen_only = true）：双 SubViewport（inner_vp -> out_vp 内 Sprite2D(shader)），
#    调用方在 _draw() 原图层顺序中直接 draw_texture(rig.get_processed_texture(), feet - rig.feet_offset)，
#    彻底保证玻璃舱水光气泡、手术台槽位连线、战斗护膜/斩击与 HUD 全部自然叠在角色上方，零层级冲突。

const Diver := preload("res://diver.gd")
const ABERRATION_SHADER := preload("res://shaders/aberration.gdshader")

class _DiverCanvas extends "res://ink.gd":
	var diver = Diver.new()
	var parts := [0, 2, 4, 6, 7, 8]
	var feet := Vector2(380.0, 620.0)
	var zoom := 1.0
	var seconds := 1.2
	var target := Vector2(680.0, 320.0)
	var pose := {}
	var effects := {}

	func _ready():
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw():
		diver.draw(self, parts, feet, zoom, seconds, target, pose, effects)

var viewport: SubViewport
var out_viewport: SubViewport = null
var inner_canvas: _DiverCanvas
var sprite: Sprite2D
var shader_mat: ShaderMaterial
var viewport_size := Vector2i(760, 760)
var feet_offset := Vector2(380.0, 620.0)
var offscreen_only := false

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

func sync_joints_to(target_diver, world_feet: Vector2):
	if target_diver == null or inner_canvas == null or inner_canvas.diver == null:
		return
	var delta := world_feet - feet_offset
	for s in 6:
		var jp: Vector2 = inner_canvas.diver.joints[s]
		if jp.is_finite() and jp != Vector2.ZERO:
			target_diver.joints[s] = jp + delta

func configure(parts: Array, zoom: float, seconds: float, target_local: Vector2, pose: Dictionary = {}, effects: Dictionary = {}, shader_params: Dictionary = {}):
	inner_canvas.parts = parts.duplicate()
	inner_canvas.feet = feet_offset
	inner_canvas.zoom = zoom
	inner_canvas.seconds = seconds
	inner_canvas.target = feet_offset + target_local
	inner_canvas.pose = pose.duplicate(true)
	inner_canvas.effects = effects.duplicate(true)
	inner_canvas.queue_redraw()

	var corruption := float(shader_params.get("corruption", 0.0))
	var blur_flesh := float(shader_params.get("blur_flesh", 0.0))
	var pressure := float(shader_params.get("pressure", float(pose.get("pressure", 0.0))))
	var time_override := float(shader_params.get("time_override", seconds))
	var mild_gore := 1.0 if bool(pose.get("mild_gore", false)) else 0.0
	var rim_ink := float(shader_params.get("rim_ink", 0.55))

	shader_mat.set_shader_parameter("corruption", corruption)
	shader_mat.set_shader_parameter("blur_flesh", blur_flesh)
	shader_mat.set_shader_parameter("pressure", pressure)
	shader_mat.set_shader_parameter("time_override", time_override)
	shader_mat.set_shader_parameter("mild_gore", mild_gore)
	shader_mat.set_shader_parameter("rim_ink", rim_ink)
	if shader_params.has("shadow_lift"):
		shader_mat.set_shader_parameter("shadow_lift", float(shader_params["shadow_lift"]))
	if shader_params.has("exposure"):
		shader_mat.set_shader_parameter("exposure", float(shader_params["exposure"]))
	if shader_params.has("rim_light"):
		shader_mat.set_shader_parameter("rim_light", float(shader_params["rim_light"]))
	if shader_params.has("rim_color"):
		shader_mat.set_shader_parameter("rim_color", shader_params["rim_color"])
