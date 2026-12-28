extends RefCounted
# 共用一张画布材质。菜单、序章直接合成，章节场景在合成之后继续调色。
const SHADER = preload("res://shaders/bg_grade.gdshader")
const MENU = ["res://art/menu/depth/valley.png", "res://art/menu/depth/rig.png", "res://art/menu/depth/diver.png"]
const CANAL = ["res://art/gate/depth/falls.png", "res://art/gate/depth/aqueduct.png", "res://art/gate/depth/bridge.png"]
const BELL = ["res://art/bell/depth/far.png", "res://art/bell/depth/mid.png", "res://art/bell/depth/front.png"]
const FURNACE = ["res://art/furnace/depth/far.png", "res://art/furnace/depth/mid.png", "res://art/furnace/depth/front.png"]
const SPIRE = ["res://art/spire/depth/far.png", "res://art/spire/depth/mid.png", "res://art/spire/depth/front.png"]

var planes: Array[Texture2D] = []
var view := Vector2.ZERO
var sprite: Sprite2D
var _cache: Dictionary = {}

func load_planes(paths: Array) -> bool:
	planes = []
	if paths.size()!=3:return false
	var key := "|".join(PackedStringArray(paths))
	if _cache.has(key):
		planes = _cache[key]
		return not planes.is_empty()
	var loaded: Array[Texture2D] = []
	var base_size := Vector2i.ZERO
	for path in paths:
		if not FileAccess.file_exists(path):
			_cache[key] = planes
			return false
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			_cache[key] = planes
			return false
		if loaded.is_empty():
			base_size = img.get_size()
			if base_size.x <= 0 or base_size.y <= 0:
				_cache[key] = planes
				return false
		elif img.get_size() != base_size or img.get_format() != Image.FORMAT_RGBA8:
			_cache[key] = planes
			return false
		if img.get_format() == Image.FORMAT_RGBA8:
			img.fix_alpha_edges()
		img.generate_mipmaps()
		loaded.append(ImageTexture.create_from_image(img))
	_cache[key] = loaded
	planes = loaded
	return true

func mount(parent: Node2D, paths: Array, original: Texture2D):
	if DisplayServer.get_name() == "headless" or not original or not load_planes(paths):
		return
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.show_behind_parent = true
	sprite.texture = planes[0]
	sprite.scale = Vector2(1600, 900) / sprite.texture.get_size()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("grade", false)
	bind_planes(mat, original, 1 if paths == MENU else 2)
	sprite.material = mat
	parent.add_child(sprite)

func bind_planes(mat: ShaderMaterial, original: Texture2D, mode: Variant):
	var kind: int = (1 if mode else 2) if mode is bool else int(mode)
	mat.set_shader_parameter("landscape", kind)
	mat.set_shader_parameter("middle", planes[1])
	mat.set_shader_parameter("foreground", planes[2])
	if kind == 2:
		mat.set_shader_parameter("canal_reference", original)

func follow(pointer: Vector2, delta: float):
	var target := (pointer - Vector2(800, 450)) / Vector2(800, 450)
	view = view.lerp(target.clampf(-1.0, 1.0), 1.0 - exp(-5.5 * delta))

func animate(mat: ShaderMaterial, t: float, battle: bool):
	var drift := Vector2(sin(t * 0.62), sin(t * 0.79 + 0.5))
	var pose := view * 0.78 + drift * 0.22
	if battle:
		pose = view * 0.22 + drift * 0.62
	mat.set_shader_parameter("parallax", pose)
	mat.set_shader_parameter("motion_time", t)
