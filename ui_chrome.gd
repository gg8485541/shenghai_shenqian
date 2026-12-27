extends RefCounted
# 精雕黄铜 9 宫格界面边框 + 7 颗手绘心脏 + 5 枚剩余手绘基因种子渲染器
# 使用 gemini-nano-banana-3 原生透明通道 2K RGBA PNG（art/ui/brass_frames.png & art/lab/hearts_and_seeds.png）

const UI_PATH := "res://art/ui/brass_frames.png"
const ICONS_PATH := "res://art/lab/hearts_and_seeds.png"
const BAG_ICONS_PATH := "res://art/ui/bag_vault_icons.png"

const BAG_ICON_RECTS := {
	"icon_bag": Rect2(44, 50, 326, 316),
	"icon_vault": Rect2(480, 66, 288, 303),
	"icon_flask_nutrient": Rect2(935, 53, 210, 318),
	"icon_flask_catalyst": Rect2(79, 471, 266, 308),
	"icon_bond": Rect2(469, 471, 309, 310),
	"icon_mutation": Rect2(877, 470, 326, 313),
}

const UI_RECTS := {
	"btn_brass_dark": Rect2(44, 321, 936, 450),
	"btn_brass_gold": Rect2(1068, 321, 936, 450),
	"slot_card_frame": Rect2(139, 1174, 746, 649),
	"btn_parchment": Rect2(1072, 1283, 928, 439),
}

const ICON_RECTS := {
	"heart_embryo": Rect2(49, 83, 416, 532),
	"heart_brass": Rect2(560, 75, 426, 542),
	"heart_frenzy": Rect2(1067, 57, 424, 604),
	"heart_rot": Rect2(1572, 65, 427, 599),
	"heart_ichor": Rect2(47, 705, 419, 640),
	"heart_abyss": Rect2(569, 747, 405, 604),
	"heart_mimic": Rect2(1086, 756, 400, 543),
	"seed_vent_spines": Rect2(1569, 767, 430, 552),
	"seed_sacred_porcelain": Rect2(61, 1442, 413, 529),
	"seed_magma_hide": Rect2(569, 1420, 406, 560),
	"seed_furnace_gland": Rect2(1054, 1476, 448, 460),
	"seed_leech_nest": Rect2(1580, 1450, 417, 529),
}

static var _ui_tex: Texture2D = null
static var _icons_tex: Texture2D = null
static var _bag_icons_tex: Texture2D = null
static var _loaded := false

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(UI_PATH):
		var uimg := Image.new()
		if uimg.load_png_from_buffer(FileAccess.get_file_as_bytes(UI_PATH)) == OK:
			uimg.fix_alpha_edges()
			uimg.generate_mipmaps()
			_ui_tex = ImageTexture.create_from_image(uimg)
	if FileAccess.file_exists(ICONS_PATH):
		var iimg := Image.new()
		if iimg.load_png_from_buffer(FileAccess.get_file_as_bytes(ICONS_PATH)) == OK:
			iimg.fix_alpha_edges()
			iimg.generate_mipmaps()
			_icons_tex = ImageTexture.create_from_image(iimg)
	if FileAccess.file_exists(BAG_ICONS_PATH):
		var bimg := Image.new()
		if bimg.load_png_from_buffer(FileAccess.get_file_as_bytes(BAG_ICONS_PATH)) == OK:
			bimg.fix_alpha_edges()
			bimg.generate_mipmaps()
			_bag_icons_tex = ImageTexture.create_from_image(bimg)

static func has_ui() -> bool:
	_ensure_loaded()
	return _ui_tex != null

static func has_icons() -> bool:
	_ensure_loaded()
	return _icons_tex != null

static func has_bag_icons() -> bool:
	_ensure_loaded()
	return _bag_icons_tex != null

static func draw_bag_icon(canvas, key: String, pos: Vector2, size: float, tint := Color.WHITE) -> bool:
	_ensure_loaded()
	if _bag_icons_tex == null or not BAG_ICON_RECTS.has(key) or tint.a <= 0.005:
		return false
	var r: Rect2 = BAG_ICON_RECTS[key]
	var dim := r.size * (size / maxf(r.size.x, r.size.y))
	canvas.draw_texture_rect_region(_bag_icons_tex, Rect2(pos - dim * 0.5, dim), r, tint)
	return true

static func draw_nine_slice(canvas, key: String, dest: Rect2, corner_dst := 16.0, corner_src_frac := 0.22, tint := Color.WHITE) -> bool:
	_ensure_loaded()
	if _ui_tex == null or not UI_RECTS.has(key):
		return false
	var src: Rect2 = UI_RECTS[key]
	# 卡片框顶部有居中接驳凹槽，直接整图等比拉伸效果最干净（比例与 176x144 技能卡几乎一致！）
	if key == "slot_card_frame":
		canvas.draw_texture_rect_region(_ui_tex, dest, src, tint)
		return true
	var cs := minf(src.size.x, src.size.y) * corner_src_frac
	var cd := minf(corner_dst, minf(dest.size.x * 0.44, dest.size.y * 0.44))
	var sx := [src.position.x, src.position.x + cs, src.position.x + src.size.x - cs, src.position.x + src.size.x]
	var sy := [src.position.y, src.position.y + cs, src.position.y + src.size.y - cs, src.position.y + src.size.y]
	var dx := [dest.position.x, dest.position.x + cd, dest.position.x + dest.size.x - cd, dest.position.x + dest.size.x]
	var dy := [dest.position.y, dest.position.y + cd, dest.position.y + dest.size.y - cd, dest.position.y + dest.size.y]
	for ry in 3:
		var dh: float = dy[ry + 1] - dy[ry]
		var sh: float = sy[ry + 1] - sy[ry]
		if dh <= 0.2 or sh <= 0.2:
			continue
		for rx in 3:
			var dw: float = dx[rx + 1] - dx[rx]
			var sw: float = sx[rx + 1] - sx[rx]
			if dw <= 0.2 or sw <= 0.2:
				continue
			canvas.draw_texture_rect_region(_ui_tex, Rect2(dx[rx], dy[ry], dw, dh), Rect2(sx[rx], sy[ry], sw, sh), tint)
	return true

static func draw_heart_icon(canvas, heart_id: String, pos: Vector2, size: float, tint := Color.WHITE) -> bool:
	_ensure_loaded()
	if _icons_tex == null or not ICON_RECTS.has(heart_id):
		return false
	var r: Rect2 = ICON_RECTS[heart_id]
	var dim := r.size * (size / maxf(r.size.x, r.size.y))
	canvas.draw_texture_rect_region(_icons_tex, Rect2(pos - dim * 0.5, dim), r, tint)
	return true

static func draw_seed_sprite(canvas, seed_id: String, pos: Vector2, size: float, rot := 0.0, tint := Color.WHITE, flip_x := false) -> bool:
	_ensure_loaded()
	if _icons_tex == null or not ICON_RECTS.has(seed_id):
		return false
	var r: Rect2 = ICON_RECTS[seed_id]
	var sc := size / maxf(r.size.x, r.size.y)
	if absf(rot) < 0.001 and not flip_x:
		var dim := r.size * sc
		canvas.draw_texture_rect_region(_icons_tex, Rect2(pos - dim * 0.5, dim), r, tint)
	else:
		canvas.draw_set_transform(pos, rot, Vector2(-sc if flip_x else sc, sc))
		canvas.draw_texture_rect_region(_icons_tex, Rect2(-r.size * 0.5, r.size), r, tint)
		canvas.draw_set_transform(Vector2.ZERO)
	return true

static func draw_seed_on_diver(canvas, base_xf: Transform2D, seed_id: String, pos: Vector2, size: float, rot := 0.0, tint := Color.WHITE, flip_x := false) -> bool:
	_ensure_loaded()
	if _icons_tex == null or not ICON_RECTS.has(seed_id):
		return false
	var r: Rect2 = ICON_RECTS[seed_id]
	var sc := size / maxf(r.size.x, r.size.y)
	canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, Vector2(-sc if flip_x else sc, sc), 0.0, pos))
	canvas.draw_texture_rect_region(_icons_tex, Rect2(-r.size * 0.5, r.size), r, tint)
	canvas.draw_set_transform_matrix(base_xf)
	return true
