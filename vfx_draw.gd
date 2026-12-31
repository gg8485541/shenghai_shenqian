extends RefCounted
const Ritual=preload("res://ritual_cast.gd")
static var motion = preload("res://combat_motion.gd").new()
const Ascension:=preload("res://ascension_vfx.gd")
# 轨迹和节奏由战斗时钟驱动，细节来自独立的厚涂笔触。
const Raven=preload("res://storm_raven.gd")
const Bows=preload("res://bow_effects.gd")
const PiercePaint=preload("res://weapon_finish.gd")
const Brush = preload("res://combat_brush.gd")
const ATLAS_PATH := "res://art/vfx/combat_vfx.png"
const ZONE_ATLAS_PATH := "res://art/vfx/element_zone_vfx.png"
const PartVfx := preload("res://part_vfx.gd")

# 1248x832 原生透明 RGBA PNG 实测外接矩形（2x3 元素与场域特效图集）
const ZONE_RECTS := {
	"frost_cage": Rect2(23, 51, 366, 336),
	"hot_brand": Rect2(425, 65, 396, 314),
	"prism_field": Rect2(842, 9, 395, 398),
	"sacred_nail": Rect2(44, 457, 327, 339),
	"blight_cloud": Rect2(447, 458, 352, 336),
	"hex_brand": Rect2(860, 447, 360, 359),
}

const ELEMENT_COLORS := Brush.PALETTE

static func element_color(elem: String, mild_gore := false) -> Color:
	if elem == "blood" and mild_gore:
		return Color("72e8d8")
	return ELEMENT_COLORS.get(elem, Color("f0cfa0"))

static func _seal_for_elem(elem: String) -> String:
	if elem == "fire":
		return "boss_aura_fire"
	if elem == "sacred":
		return "boss_sacred_seal"
	if elem == "abyss":
		return "boss_abyss_vortex"
	return "boss_bell_wave"

# 2048x2048 原生透明 PNG 实测外接矩形
const RECTS := {
	"slash_blood": Rect2(71, 73, 558, 560),
	"slash_steel": Rect2(746, 70, 581, 565),
	"pierce_cone": Rect2(1393, 126, 614, 449),
	"blast_burst": Rect2(39, 735, 612, 590),
	"shock_ring": Rect2(698, 721, 647, 611),
	"beam_reticle": Rect2(1411, 728, 592, 593),
	"ward_barrier": Rect2(73, 1413, 503, 605),
	"hit_splatter": Rect2(725, 1427, 641, 565),
	"ember_bolt": Rect2(1362, 1605, 636, 221),
}

static var _tex: Texture2D = null
static var _zone_tex: Texture2D = null
static var _loaded := false

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(ATLAS_PATH):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS_PATH)) == OK:
			img.fix_alpha_edges()
			img.generate_mipmaps()
			_tex = ImageTexture.create_from_image(img)
	if FileAccess.file_exists(ZONE_ATLAS_PATH):
		var zimg := Image.new()
		if zimg.load_png_from_buffer(FileAccess.get_file_as_bytes(ZONE_ATLAS_PATH)) == OK:
			zimg.fix_alpha_edges()
			zimg.generate_mipmaps()
			_zone_tex = ImageTexture.create_from_image(zimg)

static func has_assets() -> bool:
	_ensure_loaded()
	return _tex != null

static func has_zone_atlas() -> bool:
	_ensure_loaded()
	return _zone_tex != null

static func _blit_zone(canvas, key: String, pos: Vector2, rot: float, target_w: float, target_h: float, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE) -> bool:
	_ensure_loaded()
	if _zone_tex == null or not ZONE_RECTS.has(key) or tint.a <= 0.005:
		return false
	var r: Rect2 = ZONE_RECTS[key]
	var sx: float = target_w / maxf(1.0, r.size.x)
	var sy: float = target_h / maxf(1.0, r.size.y)
	canvas.draw_set_transform(pos, rot, Vector2(sx, sy))
	canvas.draw_texture_rect_region(_zone_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	return true

static func _blit(canvas, key: String, pos: Vector2, rot: float, target_w: float, target_h: float, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _tex == null or not RECTS.has(key):
		return
	var r: Rect2 = RECTS[key]
	var sx := target_w / maxf(1.0, r.size.x)
	var sy := target_h / maxf(1.0, r.size.y)
	canvas.draw_set_transform(pos, rot, Vector2(sx, sy))
	canvas.draw_texture_rect_region(_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_slash(canvas, pos: Vector2, power: float, kind := "blood", size := 320.0, rot := 0.0, mirror := false):
	draw_tinted_slash(canvas, pos, power, kind, size, rot, mirror)

static func draw_pierce_cone(canvas, origin: Vector2, dir_angle: float, thrust: float, length := 360.0, tint := Color.WHITE, opacity := 1.0):
	# A short textured pressure wake travels with the thrust. No solid shaft.
	if thrust<=.02 or opacity<=.02 or length<8.:return
	var power:=minf(1.,thrust)
	var dir:=Vector2.from_angle(dir_angle)
	var tip:=origin+dir*length*(.8+.2*power)
	var span:=minf(length*.64,152.)*(.56+.44*power)
	PiercePaint.wake(canvas,tip-dir*span,tip,9.+6.*power,tint,1.-power,opacity*power*.8)
	PiercePaint.paint(canvas,PiercePaint.EDGE,tip-dir*19.,dir_angle,Vector2(52.,72.)*(1.25-.35*power),tint.lightened(.22),power*opacity*.74)

static func projectile_pierce(style:String,meta:Dictionary)->bool:
	# Weapon impact events are emitted after the actual projectile has arrived.
	return style=="pierce" and meta.has("weapon") and meta.has("wave") and not meta.has("from_enemy") and not meta.has("ink") and not meta.has("evo")

static func draw_blast_burst(canvas, pos: Vector2, power: float, tint := Color.WHITE, size := 390.0, with_debris := true, with_flash := true, opacity := 1.0, elem := "fire"):
	Brush.burst(canvas, pos, power, tint, size, with_debris, with_flash, opacity, elem)

static func draw_aim_beam(canvas, src: Vector2, dst: Vector2, power: float, tint := Color("5df7eb"), time := 0.0, opacity := 1.0, detail := true, flash := true):
	if power <= 0.01:
		return
	var p := clampf(power, 0.0, 1.0)
	var alpha := clampf(p * opacity, 0.0, 1.0)
	if src.distance_squared_to(dst) > 64.0:
		motion.beam(canvas, src, dst, time, alpha, tint, 0.92, detail and opacity > 0.45, flash and opacity > 0.45)
	# 准星中心留空，四片非对称弧刃在命中时收拢
	var radius := 28.0 + (1.0 - p) * 16.0
	var edge := Brush.dark_edge_for(tint)
	var core := Brush.core_for(tint)
	for k in 4:
		var a := time * 1.15 + float(k) * PI * 0.5
		Brush.sweep_crescent(canvas, dst, radius, a, a + 0.68, 5.2, Color(edge, alpha * 0.80), 0.72)
		Brush.sweep_crescent(canvas, dst, radius, a + 0.04, a + 0.68, 2.8, Color(core, alpha * 0.95), 0.76)

static func draw_bolt(canvas, pos: Vector2, prev_pos: Vector2, is_insect: bool, _time := 0.0, compact := false, mild := false):
	var vel := pos - prev_pos
	var ang := vel.angle() if vel.length_squared() > 0.25 else 0.0
	var tint := element_color("blood", mild) if is_insect else Color("edbb8d")
	var size := 0.78 if compact else 1.0
	if vel.length_squared() > 4.0:
		var tail_len := minf(58.0 * size, vel.length() * 2.2)
		Brush.stroke3(canvas, pos - vel.normalized() * tail_len, pos, 5.0 * size, tint, 0.84)
	if not compact:
		canvas.glow(pos, 26.0, Color(tint, 0.42))
	if not is_insect:
		_blit(canvas, "ember_bolt", pos, ang, 64.0 * size, 25.0 * size, Vector2(0.72, 0.5), tint)

static func ward_element_for(sim) -> String:
	if sim == null or sim.ward_ledger.is_empty():
		return "cyan"
	var best_elem := "cyan"
	var best_score := -1.0
	for layer in sim.ward_ledger:
		var amt: float = float(layer.get("amount", 0.0))
		var end_t: int = int(layer.get("end_tick", 0))
		if amt <= 0.001 or (end_t > 0 and sim.clock >= end_t):
			continue
		var src: String = str(layer.get("source", ""))
		var elem := "cyan"
		var prio := 0.0
		if src in ["boiler_slag", "iron_forge", "ember_recycle", "slag_fuel", "hive_clockwork_feed", "ult_overdrive", "ember_ward"]:
			elem = "fire"; prio = 2.0
		elif src in ["cryo_reactor", "cryo_dome", "fin_armor", "reactor_turbine", "reactor_zero", "freeze_ward", "shatter_ward", "gill_breath", "rail_end_ward", "mirror"]:
			elem = "frost"; prio = 2.0
		elif src in ["porcelain_buckler", "porcelain", "china_glaze", "ichor_furnace", "holy_oath", "nail_bless", "kneel_vow", "mirror_veil", "relic_ichor", "incubator", "ult_siphon", "aegis", "bone_court", "beam_ward", "settle_ward"]:
			elem = "sacred"; prio = 2.0
		elif src in ["symbiont_lung", "lung_symbiosis", "gill_purge", "pipe_purify", "pupil_feed", "frog_apex"]:
			elem = "blight"; prio = 2.0
		elif src in ["pain_martyr", "hood_relief", "leap_guard", "spine_reserve"]:
			elem = "abyss"; prio = 2.2
		elif src in ["brood_carapace", "molt_cocoon", "saw_graft", "cocoon_nest", "mut_blood_siphon", "gill_heart", "rib_regrow"]:
			elem = "blood"; prio = 2.0
		elif src in ["jelly_rest", "medusa_save", "ear_shelter", "scream_mute", "neural_jelly", "sucker_ward", "cancel_ward"]:
			elem = "arc"; prio = 2.0
		var score: float = prio * 100.0 + amt
		if score > best_score:
			best_score = score
			best_elem = elem
	return best_elem

static func draw_ward_barrier(canvas, center: Vector2, radius: float, time: float, pulse := 0.0, elem := "cyan", mild_gore := false):
	var col := element_color(elem, mild_gore) if elem != "cyan" else Color("92c8c5")
	Brush.ward(canvas,center,radius,time,pulse,col)

static func draw_molt_shell(canvas, center: Vector2, radius: float, time: float):
	var r := radius*(0.68+0.014*sin(time*4.2))
	Brush.rim(canvas,center,r,-0.84,0.84,3.2,Color(Brush.BRASS,0.78))
	for side in [-1.0,1.0]:
		var a: float = side*(0.48+0.06*sin(time*3.5))
		Brush.fragment(canvas,"relic",center+Vector2.from_angle(a)*r,a+2.4,r*0.26,Color(1,1,1,0.84))

static func draw_ground_shock(canvas, hero_pos: Vector2, progress: float, tint := Color("ff9742")):
	var u := clampf(progress, 0.0, 1.0)
	if u <= 0.0 or u >= 1.0:
		return
	var p := hero_pos + Vector2(64.0 + u * 860.0, -14.0)
	_wave(canvas, p, 118.0 + u * 70.0, tint, 1.0 - u)
	Brush.fragment(canvas, "flame", p + Vector2(18.0, -16.0), 0.35, 72.0 * (1.0 - u * 0.4), Color(1, 0.9, 0.75, 0.78 * (1.0 - u)))
	Brush.fragment(canvas, "smoke", p - Vector2(46.0, 14.0), -1.1, 102.0, Color(1, 0.95, 0.86, 0.65 * (1.0 - u)))

static func _wave(canvas, p: Vector2, radius: float, col: Color, alpha: float):
	var a_cl := clampf(alpha, 0.0, 1.0)
	if a_cl <= 0.02 or radius < 6.0:
		return
	var edge := Brush.dark_edge_for(col)
	var core := Brush.core_for(col)
	canvas.glow(p, radius * 1.18, Color(col, a_cl * 0.34), 0.28)
	canvas.draw_set_transform(p, 0.0, Vector2(1.0, 0.27))
	for k in 3:
		var a := float(k) * TAU / 3.0 + radius * 0.004
		var span := 1.72
		var r_edge := radius + 4.0 * sin(float(k) * 5.2 + radius * 0.045)
		Brush.sweep_crescent(canvas, Vector2.ZERO, r_edge, a, a + span, 22.0, Color(edge, a_cl * 0.84), 0.72)
		Brush.sweep_crescent(canvas, Vector2.ZERO, r_edge, a + 0.05, a + span, 16.0, Color(col, a_cl * 0.94), 0.74)
		Brush.sweep_crescent(canvas, Vector2.ZERO, r_edge + 5.0, a + 0.24, a + span, 5.2, Color(core, a_cl), 0.78)
		Brush.sweep_crescent(canvas, Vector2.ZERO, r_edge * 0.74, a - 0.38, a + 0.85, 10.0, Color(col, a_cl * 0.45), 0.65)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_hit_splatter(canvas, pos: Vector2, power: float, tint := Color.WHITE, rot := 0.0, size := 195.0):
	if power <= 0.02:
		return
	var p := clampf(power,0.0,1.0)
	var key := "drops" if tint.r > tint.g * 1.3 and not PartVfx.mild_gore else "metal"
	for i in 2:
		var a := rot + i*2.76
		var pt := pos + Vector2.from_angle(a)*size*(0.12+0.26*(1.0-p))
		Brush.fragment(canvas,key,pt,a+0.45,size*(0.26+0.10*p),Color(1,1,1,p*0.94))

static func draw_vfx_particle(canvas, pt: Dictionary):
	var max_l := maxf(0.01, float(pt.get("max", 0.3)))
	var al := clampf(float(pt.get("life", 0.0)) / max_l, 0.0, 1.0)
	if al <= 0.01:
		return
	var p: Vector2 = pt.p
	var v: Vector2 = pt.get("v", Vector2.ZERO)
	var r := float(pt.get("r", 4.0)) * (0.42 + 0.38 * al)
	var c: Color = pt.get("c", Color.WHITE)
	var spd := v.length()
	if spd > 28.0:
		var dir := v / spd
		var n := dir.orthogonal()
		var tail := p - dir * clampf(spd * 0.055, r * 1.8, 28.0)
		var head := p + dir * (r * 1.2)
		var ink_pts := PackedVector2Array([head, p + n * (r + 1.4), tail, p - n * (r + 1.4)])
		canvas.draw_colored_polygon(ink_pts, Color(0.14, 0.07, 0.09, al * 0.75))
		var core_pts := PackedVector2Array([head, p + n * r, tail, p - n * r])
		canvas.draw_colored_polygon(core_pts, Color(c.r, c.g, c.b, al * 0.76))
	else:
		canvas.disk(p, r + 1.2, Color(0.14, 0.07, 0.09, al * 0.70))
		canvas.disk(p, r, Color(c.r, c.g, c.b, al * 0.76))
	canvas.glow(p, r * 2.6, Color(c.r, c.g, c.b, al * 0.38))

static func draw_tinted_slash(canvas, pos: Vector2, power: float, elem: String, size := 280.0, rot := 0.0, mirror := false, mild_gore := false, opacity := 1.0):
	if power > 0.01:
		Brush.slash(canvas,pos,minf(power,1.0),size,rot,mirror,element_color(elem,mild_gore),opacity)

static func _skill_power(fx: Dictionary, time: float) -> float:
	var age: float = time - float(fx.get("t0", 0.0))
	var dur: float = maxf(0.05, float(fx.get("dur", 0.36)))
	return 1.0 - age / dur if age >= 0.0 and age < dur else 0.0

# 按落点累计尚未消退的强度，错峰的群攻和不同目标互不挤占亮度。
static func _skill_load(fx_list: Array, time: float) -> Dictionary:
	var load_by_pos := {}
	for fx in fx_list:
		var power := _skill_power(fx, time)
		if power > 0.0:
			var pos: Vector2 = fx.get("dst_pos", Vector2(1060, 490))
			load_by_pos[pos] = float(load_by_pos.get(pos, 0.0)) + power
	return load_by_pos

# 只筛选当帧绘制项，不改变技能事件、回放或伤害。按落点保留最清楚的不同动作。
static func visible_skills(fx_list: Array, time: float, warning: bool) -> Array:
	var groups := {}
	var limit := 2 if warning else 3
	for fx in fx_list:
		var p := _skill_power(fx,time)
		if p <= 0.0:
			continue
		var pos: Vector2 = fx.dst_pos
		var key := pos.snapped(Vector2(48,48))
		if not groups.has(key):
			groups[key] = []
		var group: Array = groups[key]
		var priority:=1.65 if int(fx.tier)>=8 else (1.26 if int(fx.tier)==5 else 1.0)
		var ink:Dictionary=fx.get("meta",{}).get("ink",{})
		if ink.get("accent",false):priority*=2.0
		var score:=p*priority*(0.5 if fx.style=="impact" and int(fx.tier)<3 else 1.0)
		var rank := 0
		var duplicate := -1
		for j in group.size():
			if group[j].score > score:
				rank += 1
			if group[j].fx.style == fx.style and group[j].fx.get("meta",{}).get("ink",{}).get("id","")==ink.get("id",""):
				duplicate = j
		if rank >= limit or (duplicate >= 0 and duplicate < rank):
			continue
		if duplicate >= 0:
			group.remove_at(duplicate)
		group.insert(rank,{"fx":fx,"score":score})
		if group.size() > limit:
			group.pop_back()
	var visible := []
	for group in groups.values():
		for k in range(group.size()-1,-1,-1):
			visible.append(group[k].fx)
	return visible

static func draw_skill_fx(canvas, fx_list: Array, time: float, opts: Dictionary = {}, layer := "both"):
	if fx_list.is_empty():
		return
	_ensure_loaded()
	var blood_level: int = int(opts.get("blood_level", 2))
	var debris_on: bool = bool(opts.get("debris_on", true))
	var flash_on: bool = bool(opts.get("flash_on", true))
	var mild_gore: bool = bool(opts.get("mild_gore", false)) or blood_level <= 0
	var warning := bool(opts.get("warning",false))
	var load_by_pos := _skill_load(fx_list, time)
	var joints: Array = opts.get("joints",[])
	var arm_frames: Dictionary = opts.get("arm_frames", {})
	var crowded := warning or bool(opts.get("crowded",false)) or fx_list.size() >= 6
	var dense := fx_list.size() >= 6
	for entry in fx_list:
		var fx: Dictionary = entry
		var t0: float = float(fx.get("t0", 0.0))
		var power := _skill_power(fx, time)
		if power <= 0.0:
			continue
		var u := 1.0 - power
		var tier: int = int(fx.get("tier", 0))
		var is_ult: bool = tier >= 8
		var style: String = str(fx.get("style", "burst"))
		if dense and power<.10 and tier<8:
			continue
		if layer == "ground" and style not in ["burst", "wave"] and not fx.get("meta",{}).has("ink"):
			continue
		if layer == "overlay" and style == "wave" and not fx.get("meta",{}).get("ritual",false):
			continue
		var elem: String = str(fx.get("elem", "steel"))
		var meta: Dictionary = fx.get("meta", {})
		var sc_mul := clampf(float(meta.get("scale",1.0)),0.55,1.15) * (1.08 if is_ult else 1.0)
		var col: Color = element_color(elem, mild_gore)
		var src_pos: Vector2 = fx.get("src_pos", Vector2(330, 510))
		var slot := int(fx.get("src_slot",-1))
		var coupled_frame: Dictionary = arm_frames.get(slot, {})
		if style=="support" and meta.get("organ",-1)==38 and not meta.has("code") and not meta.has("from_enemy"):
			var knot:Vector2=coupled_frame.get("anchor",src_pos)
			var pulse:float=power*float(coupled_frame.get("vfx_gain",1.))*(.4 if warning or not flash_on else 1.)
			canvas.glow(knot,30.,Color(col,.45*pulse))
			PartVfx.draw_sacred_motes(canvas,Transform2D.IDENTITY,knot,time,t0,pulse,.43)
			continue
		if meta.get("ritual",false):
			if layer!="ground":
				var at:Vector2=fx.dst_pos
				var gain:=Ritual.gain(coupled_frame,opts)/(1.+maxf(0.,load_by_pos[at]-power)*.32)
				Ritual.contact(canvas,meta,at,u,gain,debris_on and not warning and not crowded)
			continue
		if meta.get("raven",false):
			if layer!="ground":
				var gain:float=maxf(.58,coupled_frame.get("vfx_gain",1.))
				if warning or not flash_on:gain*=.36
				Raven.strike(canvas,motion,fx.dst_pos,meta.wave,time-t0,gain,debris_on and not warning and not crowded and flash_on)
			continue
		if meta.get("bow_contact",false) and not meta.has("from_enemy"):
			if layer!="ground":
				var at:Vector2=fx.get("dst_pos",src_pos)
				var gain:float=coupled_frame.get("vfx_gain",1.)
				gain*=(.4 if warning or not flash_on else 1.)/(1.+maxf(0.,load_by_pos[at]-power)*.45)
				Bows.hit(canvas,meta,at,src_pos.angle_to_point(at),u,gain,mild_gore,debris_on and not warning and not crowded)
			continue
		if projectile_pierce(style,meta) and not coupled_frame.has("action") and not coupled_frame.get("coupled",false):
			var at:Vector2=fx.get("dst_pos",src_pos)
			var life:=1.-smoothstep(.0,.6,u)
			var force:float=life*float(coupled_frame.get("vfx_gain",1.))*(.42 if warning or not flash_on else 1.)
			var tone:=Color("ffce86") if meta.weapon=="harpoon" else col
			var angle:float=src_pos.angle_to_point(at)
			PiercePaint.paint(canvas,PiercePaint.FILM,at,angle,Vector2(26.+110.*u,42.+138.*u),tone,force*.84)
			if debris_on and not warning:Brush.fragment(canvas,"sparks",at,angle+PI,96.,Color(tone,force))
			continue
		if not coupled_frame.is_empty() and not meta.has("from_enemy") and not meta.has("evo") and not meta.has("ink"):
			var held_id:String=coupled_frame.id
			if style=="pierce" and meta.get("organ",-1)==11 and coupled_frame.has("ready_aim") and not meta.has("code"):
				if layer!="ground":Brush.rim(canvas,fx.dst_pos,20.+56.*u,PI-.85,PI+.85,6.*power,Color(1.,.78,.46,.68*power))
				continue
			if style=="tendril" and meta.get("organ",-1) in [18,22] and not meta.has("code"):
				continue
			if meta.get("base_contact",false) and meta.weapon==held_id and not coupled_frame.get("coupled",false) and held_id in ["maul","evo_magma_axe","scythe","storm","blood","sun","frost","hook"]:
				continue
		if coupled_frame.get("coupled", false) and not meta.has("from_enemy") and not meta.has("evo"):
			if style in ["tendril","slash","pierce","thrust","beam","trail"] and not meta.has("ink"):continue
			if str(meta.get("weapon", "")) == str(coupled_frame.get("id", "")) and style in ["arc", "ward"]:continue
		if arm_frames.get(slot,{}).has("action") and not meta.has("from_enemy") and not meta.has("evo"):
			if meta.has("ink") or style in ["arc","tendril","slash","pierce","thrust","projectile","beam","trail"]:continue
		if not meta.has("from_enemy") and slot>=0 and slot<joints.size() and style in ["arc","beam","pierce","tendril"]:
			src_pos = joints[slot]
		var dst_pos: Vector2 = fx.get("dst_pos", Vector2(1060, 490))
		var overlap: float = maxf(0.0, float(load_by_pos[dst_pos]) - power)
		var alpha_mul := (1.0 if flash_on else 0.78) * (0.64 if warning else 1.0) / (1.0 + overlap * 0.44)
		var detail := debris_on and not warning and (overlap < 1.1 if not crowded else is_ult and overlap < 0.85)
		if meta.has("ink"):
			if layer!="overlay":
				preload("res://weapon_finish.gd").ground(canvas,meta.ink,dst_pos,u,warning,crowded,debris_on,flash_on)
			if layer!="ground":
				preload("res://weapon_finish.gd").contact(canvas,meta.ink,dst_pos,u,alpha_mul,crowded,detail,mild_gore)
				preload("res://weapon_ink.gd").impact(canvas,meta.ink,src_pos,dst_pos,u,crowded,detail,flash_on,alpha_mul)
			continue
		var hit := maxf(0.0,1.0-u/0.48)*sqrt(alpha_mul)
		var seal_key: String = _seal_for_elem(elem)
		# 波纹只在地面画一次，爆裂的签名留到前景。质变追击用专属动作替代重复的大范围底图。
		var action:=Ascension.action(meta)
		var enhanced:=action!=""
		if enhanced and (style!="burst" or layer!="ground"):
			var friendly:=style in ["support","ward"]
			var center:=dst_pos
			if friendly:
				center=opts.get("hero_mid",dst_pos)
				var anchor:Vector2=joints[slot] if slot>=0 and slot<joints.size() else src_pos
				center=center+Vector2(126,-12) if style=="ward" else anchor.lerp(center,0.24)
			elif style=="wave":
				center.y+=45
			var radius:=78.0 if is_ult else (55.0 if tier==5 else 34.0)
			if crowded:radius*=0.80
			var angle:float=0.0 if friendly else (dst_pos-src_pos).angle()
			if int(meta.get("wave",0))%2:angle+=0.36
			Ascension.draw(canvas,action,center,u,radius,col,alpha_mul,angle,detail and tier>=5)
			if not is_ult and not friendly:
				Brush.impact(canvas,center,col,hit,angle,false,flash_on)
		if enhanced:
			if not is_ult or style in ["support","summon"]:continue
			# 保持终极斩击、雷电、射线和爆炸的完整厚涂细节，仅适度收束亮度防止过曝。
			if style=="ward":
				var wm:Vector2=opts.get("hero_mid",dst_pos)
				Brush.sweep_crescent(canvas,wm,143+23*u,-0.92,0.92,11.0,Color(Brush.dark_edge_for(col),power*alpha_mul*0.75),0.5)
				Brush.sweep_crescent(canvas,wm,143+23*u,-0.88,0.88,6.5,Color(col,power*alpha_mul),0.5)
				continue
			alpha_mul*=0.88

		match style:
			"slash":
				var slash_sz := (268.0 if meta.get("wide",false) else 224.0)*sc_mul
				if dense and not is_ult:
					var start := -1.51 + 1.54 * (1.0 - power * power)
					var center := dst_pos - Vector2(38, 14)
					var radius := clampf(slash_sz * 0.445, 44.0, 129.0)
					var sw := clampf(slash_sz * 0.11, 14.0, 26.0) * (0.6 + 0.4 * power)
					Brush.sweep_crescent(canvas, center, radius, start, start + 2.38 - u * 0.55, sw * 1.18, Color(Brush.dark_edge_for(col), power * alpha_mul * 0.85), 0.75)
					Brush.sweep_crescent(canvas, center, radius, start + 0.04, start + 2.38 - u * 0.55, sw * 0.88, Color(col, power * alpha_mul * 0.94), 0.77)
					Brush.sweep_crescent(canvas, center, radius + sw * 0.22, start + 0.34, start + 2.38 - u * 0.55, 3.0, Color(Brush.core_for(col), power * alpha_mul), 0.82)
				else:
					draw_tinted_slash(canvas,dst_pos-Vector2(38,14),power,elem,slash_sz,-0.06,false,mild_gore,alpha_mul)
				if meta.get("dual",false) and u >= 0.16:
					draw_tinted_slash(canvas,dst_pos+Vector2(22,-14),power/0.84,elem,slash_sz*0.92,0.13,true,mild_gore,alpha_mul)
				Brush.impact(canvas,dst_pos,col,hit,-0.8,detail,flash_on)
				if detail and blood_level > 0 and elem == "blood" and not mild_gore:
					draw_hit_splatter(canvas,dst_pos,power*alpha_mul*(1.0 if blood_level>1 else 0.45),col,-1.05,138.0)

			"pierce":
				var ang := (dst_pos-src_pos).angle()
				var dist := minf(492.0,src_pos.distance_to(dst_pos)*0.85)
				var count := 3 if int(meta.get("multi",1)) > 1 and not crowded else 1
				for k in count:
					var v := (u-k*0.11)/(1.0-k*0.11)
					if v < 0.0:
						continue
					var spread := 0.0 if k==0 else (0.09 if k==1 else -0.09)
					draw_pierce_cone(canvas,src_pos,ang+spread,1.0-v,dist*(1.0 if k==0 else 0.8),col,alpha_mul*(1.0 if k==0 else 0.63))
				Brush.impact(canvas,dst_pos,col,hit,ang,detail,flash_on)

			"burst":
				if layer != "overlay":
					if meta.get("vfx_kind")=="mortar":
						motion.explosion(canvas,dst_pos+Vector2(0,42),u*1.94,.53*sc_mul,detail and not crowded and overlap<.35,flash_on and not warning,alpha_mul)
					else:
						var material := "metal" if mild_gore and elem=="blood" else elem
						draw_blast_burst(canvas,dst_pos,power,col,268.0*sc_mul,detail,flash_on,alpha_mul,material)
				if layer != "ground":
					var shell:bool=meta.get("vfx_kind")=="mortar"
					Brush.impact(canvas,dst_pos,col,hit,-0.7,detail and not shell,flash_on)
					if shell and flash_on and not warning:
						var impact:=dst_pos+Vector2(0,14)
						motion.star(canvas,impact,motion.FLARE,60*sc_mul,hit,-.25)
						if detail:
							motion.sparks(canvas,impact,u*.93,motion.FLARE,24,alpha_mul,-PI*.5,2.95,380,390)

			"wave":
				var center := dst_pos+Vector2(0.0,50.0)
				var r := (82.0+u*(2.0-u)*116.0)*sc_mul
				_wave(canvas,center,r,col,power*alpha_mul)
				if detail:
					# 沿扩散波前缘立起元素波峰（冰晶/火舌/雷弧/圣柱/孢雾），保持中心通透
					var crest_cnt := 4 if not crowded else 2
					for k in crest_cnt:
						var ang := lerpf(-0.18, PI + 0.18, float(k) / float(maxi(1, crest_cnt - 1)))
						var pt := center + Vector2(cos(ang) * r * 0.90, sin(ang) * r * 0.25)
						var lift_h := (26.0 + 38.0 * sin(u * PI)) * sc_mul
						if elem == "frost":
							Brush.fragment(canvas, "ice", pt + Vector2(0.0, -lift_h * 0.5), (float(k) - 1.5) * 0.28, 56.0 * sc_mul, Color(0.86, 0.98, 1.0, power * alpha_mul))
						elif elem == "fire":
							Brush.fragment(canvas, "flame", pt + Vector2(0.0, -lift_h * 0.55), 0.15 * sin(float(k) * 3.0), 62.0 * sc_mul, Color(1.0, 0.92, 0.78, power * alpha_mul))
						elif elem == "arc":
							motion.bolt(canvas, pt, pt + Vector2(cos(ang) * 18.0, -lift_h * 1.1), time, power * alpha_mul * 0.9, 0.45, t0 + float(k) * 4.3, false, col)
						elif elem == "blight":
							Brush.fragment(canvas, "spores", pt + Vector2(0.0, -lift_h * 0.45), float(k) * 0.5, 56.0 * sc_mul, Color(1.0, 1.0, 1.0, power * alpha_mul))
						else:
							Brush.stroke3(canvas, pt, pt + Vector2(cos(ang) * 16.0, -lift_h), 6.0 * sc_mul * power, col, power * alpha_mul * 0.9)

			"beam":
				draw_aim_beam(canvas,src_pos,dst_pos,power,col,time,alpha_mul,detail and not crowded,flash_on)
				if is_ult or detail:
					Brush.impact(canvas,dst_pos,col,hit,(dst_pos-src_pos).angle(),detail,flash_on)

			"arc":
				if src_pos.distance_squared_to(dst_pos) > 4.0:
					var bolt_a := power * sqrt(alpha_mul)
					var bolt_col: Color = motion.CYAN if elem == "arc" else col
					motion.bolt(canvas, src_pos, dst_pos, time, bolt_a, clampf(sc_mul * 0.96, 0.68, 1.18), fmod(t0, 23.0), detail and not crowded, bolt_col)
					if flash_on:
						motion.star(canvas, src_pos, bolt_col, 24.0 * sc_mul, bolt_a * 0.85, time * 2.5)
						motion.star(canvas, dst_pos, bolt_col, 36.0 * sc_mul, bolt_a, -time * 2.0)
					if detail and not crowded:
						PartVfx.draw_arc_burst(canvas, dst_pos, bolt_col, bolt_a * 0.85, sc_mul * 1.05, t0 * 3.7)
				Brush.impact(canvas, dst_pos, col, hit, (dst_pos - src_pos).angle(), detail, flash_on)

			"tendril":
				if not meta.has("from_enemy") and arm_frames.has(slot) and str(arm_frames[slot].get("system", "")) == "vine":
					if u < 0.36:
						Brush.impact(canvas, dst_pos, col, hit, (dst_pos - src_pos).angle(), detail, flash_on)
					continue
				var grab:bool=meta.get("organ")==3 or meta.get("code")=="tentacle_drag_all" or meta.get("weapon")=="hook"
				var reach:=smoothstep(0.0,0.17,u)*(1.0-smoothstep(0.67,1.0,u)) if grab else sin(u*PI)
				var tip:Vector2=src_pos.lerp(dst_pos,reach if grab else minf(1.0,0.35+reach*0.75))
				if src_pos.distance_squared_to(tip)<1.0:continue
				var d_vec: Vector2 = tip - src_pos
				var side: Vector2 = d_vec.normalized().orthogonal() if d_vec.length_squared() > 4.0 else Vector2.UP
				var segs := 18 if detail else 12
				var pts := PackedVector2Array()
				pts.resize(segs + 1)
				var hw := PackedFloat32Array()
				hw.resize(segs + 1)
				for k in segs + 1:
					var frac: float = float(k) / float(segs)
					var bend: float = sin(frac * PI) * (36.0 * sin(time * 9.5 + t0 * 5.0 + frac * 3.8))
					pts[k] = src_pos.lerp(tip, frac) + side * bend
					hw[k] = lerpf(7.8, 1.8, pow(frac, 0.72)) * sc_mul * (0.65 + 0.35 * power)
				var edge := Brush.dark_edge_for(col)
				var core := Brush.core_for(col)
				var al := power * alpha_mul
				canvas.draw_set_transform(Vector2.ZERO)
				var w_buf := PackedFloat32Array()
				w_buf.resize(segs + 1)
				for k in segs + 1:
					w_buf[k] = hw[k] * 1.48
				Brush.tapered_strip(canvas, pts, w_buf, Color(edge, al * 0.86))
				Brush.tapered_strip(canvas, pts, hw, Color(col, al * 0.96))
				for k in segs + 1:
					w_buf[k] = maxf(0.8, hw[k] * 0.38)
				Brush.tapered_strip(canvas, pts, w_buf, Color(core, al * 0.82))
				if detail:
					# 沿触须疾驰的高亮能量脉动波
					var pulse_idx := int(u * float(segs))
					var p_pts := PackedVector2Array()
					var p_hw := PackedFloat32Array()
					for k in range(maxi(0, pulse_idx - 4), mini(segs + 1, pulse_idx + 4)):
						p_pts.append(pts[k])
						var fall := maxf(0.0, 1.0 - absf(float(k - pulse_idx)) / 4.2)
						p_hw.append(hw[k] * (0.65 + 0.85 * fall))
					if p_pts.size() >= 2:
						Brush.tapered_strip(canvas, p_pts, p_hw, Color(core, al * 0.88))
						canvas.glow(pts[clampi(pulse_idx, 0, segs)], 34.0 * sc_mul, Color(col, al * 0.44))
				if grab and reach > 0.82:
					var ang := d_vec.angle()
					Brush.sweep_crescent(canvas, tip, 26.0 * sc_mul, ang - 1.75, ang + 1.75, 8.5 * sc_mul, Color(Brush.BRASS, al), 0.5)
					Brush.impact(canvas, tip, col, hit, ang, detail, flash_on)
					if meta.get("weapon") == "hook" and not crowded:
						for k in range(2, segs, 3):
							Brush.rim(canvas, pts[k], 6.5 * sc_mul, ang + 0.35, ang + 5.4, 2.8, Color(Brush.BRASS, al))
				if detail and blood_level > 0 and not mild_gore and elem == "blood" and (not grab or reach > 0.82):
					draw_hit_splatter(canvas, dst_pos, power * 0.82 * alpha_mul, col, t0 * 2.1, 145.0 * sc_mul)

			"support":
				# 紧致柔顺的螺旋上升光带，留空角色躯干与头部，清晰区分于护膜
				var center: Vector2 = opts.get("hero_mid", dst_pos)
				var foot_p := center + Vector2(0.0, 118.0)
				motion.heal(canvas, foot_p, u * 1.65 + fmod(t0, 4.0), power * alpha_mul * 0.82, true, 0.46 * sc_mul, detail and not crowded, col)
				var anchor: Vector2 = joints[slot] if slot >= 0 and slot < joints.size() else src_pos
				var knot := anchor.lerp(center, 0.18 + 0.58 * u)
				canvas.glow(knot, 34.0 * sc_mul, Color(col, power * alpha_mul * 0.42))
				Brush.stroke3(canvas, knot + Vector2(0.0, 18.0), knot - Vector2(0.0, 26.0), 5.0 * sc_mul * power, col, power * alpha_mul)

			"ward":
				dst_pos = opts.get("hero_mid", dst_pos)
				var foot_pos := dst_pos + Vector2(0.0, 128.0)
				var al := power * alpha_mul
				var r_w := (145.0 + u * 36.0) * sc_mul
				var edge := Brush.dark_edge_for(col)
				var core := Brush.core_for(col)
				PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, seal_key, foot_pos, (96.0 + u * 56.0) * sc_mul, time * 1.1, Color(col, al * 0.58), 0.24)
				canvas.glow(dst_pos + Vector2(r_w * 0.72, 0.0), r_w * 0.55, Color(col, al * 0.34), 1.35)
				Brush.sweep_crescent(canvas, dst_pos, r_w - 8.0, -1.04, 1.04, 28.0 * sc_mul, Color(col, al * 0.24), 0.5)
				Brush.sweep_crescent(canvas, dst_pos, r_w, -1.02, 1.02, 14.0 * sc_mul, Color(edge, al * 0.88), 0.5)
				Brush.sweep_crescent(canvas, dst_pos, r_w, -0.98, 0.98, 8.2 * sc_mul, Color(col.lerp(core, 0.2), al * 0.96), 0.5)
				Brush.sweep_crescent(canvas, dst_pos, r_w + 4.0, -0.88, 0.88, 3.0 * sc_mul, Color(core, al), 0.5)
				if detail:
					Brush.fragment(canvas, "relic", dst_pos + Vector2(r_w + 4.0, 0.0), 2.45, 38.0 * sc_mul, Color(1, 1, 1, al * 0.94))

			"summon":
				var mid_p: Vector2 = src_pos.lerp(dst_pos, 0.28 + u * 0.44)
				var al := power * alpha_mul
				var vort_r := (64.0 + 36.0 * (1.0 - power * 0.5)) * sc_mul
				canvas.glow(mid_p, vort_r * 1.35, Color(col.r, col.g, col.b, al * (0.46 if flash_on else 0.22)))
				PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_abyss_vortex" if elem in ["abyss", "blight", "blood"] else seal_key, mid_p + Vector2(0.0, 22.0 * sc_mul), vort_r, time * 1.8 + u * 2.2, Color(col.lerp(Color.WHITE, 0.25), al * 0.72), 0.34)
				# 3 股向内旋涌的召唤能量丝带
				for k in 3:
					var a0 := float(k) * TAU / 3.0 + u * 3.6 + t0
					var outer_p := mid_p + Vector2(cos(a0) * vort_r * 0.95, sin(a0) * vort_r * 0.55)
					var inner_p := mid_p + Vector2(cos(a0 + 1.1) * vort_r * 0.18, -22.0 * sc_mul * u)
					Brush.ribbon(canvas, outer_p, inner_p, 22.0 * sc_mul, 5.2 * sc_mul * power, col, al * 0.88, 12, true)
				if elem == "blood" and not mild_gore:
					PartVfx.draw_blood_mist(canvas, Transform2D.IDENTITY, mid_p, time, t0, al * 0.92, sc_mul * 1.15, col)
				elif elem == "sacred":
					PartVfx.draw_sacred_motes(canvas, Transform2D.IDENTITY, mid_p, time, t0, al * 0.95, sc_mul * 1.15)
				elif elem == "frost":
					PartVfx.draw_frost_mist(canvas, Transform2D.IDENTITY, mid_p, time, t0, al * 0.95, sc_mul * 1.15)
				else:
					PartVfx.draw_spores(canvas, Transform2D.IDENTITY, mid_p, time, t0, col, al * 0.95, sc_mul * 1.18, mild_gore)

			_:
				Brush.impact(canvas,dst_pos,col,power*alpha_mul,t0*2.0,detail,flash_on)
	canvas.draw_set_transform(Vector2.ZERO)

static func grub(c,p:Vector2,angle:float,u:float,g:float):
	var n:=Vector2.from_angle(angle)
	for k in range(6,-1,-1):
		var q:=p-n*k*9.+n.orthogonal()*sin(k*1.2+u*17.)*4.
		var r:=11.-k*.93
		c.draw_circle(q,r+2.,Color("3a1726",g))
		c.draw_circle(q,r,Color("e4924f" if k==0 else "c4da68",g))
		c.draw_circle(q+Vector2(-2,-3),r*.39,Color("ffefbf",g))
	for side in [-1.,1.]:
		var edge:Vector2=n.orthogonal()*side
		c.draw_polyline(PackedVector2Array([p+edge*6.,p+n*9.+edge*11.,p+n*20.+edge*(3.+sin(u*21.)*3.)]),Color("c53040",g),4.,true)

static func draw_organ_flights(canvas, sim, joints: Array, time: float, opts: Dictionary = {}):
	if sim == null or sim.flights.is_empty():
		return
	_ensure_loaded()
	var blood_level: int = int(opts.get("blood_level", 2))
	var mild_gore: bool = bool(opts.get("mild_gore", false)) or blood_level <= 0
	var compact:=bool(opts.get("crowded",false)) or bool(opts.get("warning",false))
	var detail:=not compact and bool(opts.get("debris_on",true))
	var size:=0.79 if compact else 1.0
	for row in sim.flights:
		if row.size() < 5 or not (row[4] is Dictionary):
			continue
		var meta: Dictionary = row[4]
		if meta.has("weapon"):
			continue
		if opts.get("arm_frames",{}).get(row[2],{}).has("action") and not meta.has("from_target"):continue
		var vk: String = str(meta.get("vfx_kind", ""))
		if vk == "" or vk in ["chainsaw_tick", "spider_poke"]:
			continue
		var end_cs: int = int(row[0])
		var start_cs: int = int(meta.get("start", end_cs - 28))
		var dur_cs: int = maxi(1, end_cs - start_cs)
		var u: float = clampf(float(sim.clock - start_cs) / float(dur_cs), 0.0, 1.0)
		if sim.clock < start_cs:
			continue
		var dst_i: int = int(row[1])
		var dst_valid: int = dst_i if sim.active(dst_i) else sim.victim()
		if dst_valid < 0 or dst_valid >= sim.targets.size():
			continue
		var to_p: Vector2 = canvas.point(dst_valid)
		var from_p: Vector2 = canvas.HERO + Vector2(36.0, -150.0)
		if meta.has("from_target"):
			var ft: int = int(meta.get("from_target", -1))
			if ft >= 0 and ft < sim.targets.size():
				from_p = canvas.point(ft)
		else:
			var src_s: int = int(row[2])
			if src_s >= 0 and src_s < joints.size() and joints[src_s].length_squared() > 1.0:
				from_p = joints[src_s]
				if vk=="eye_beam":from_p=opts.get("arm_frames",{}).get(src_s,{}).get("eye_port",from_p)

		if meta.has("brood_side"):
			var side:float=meta.brood_side
			var q:=from_p.lerp(to_p,u)+Vector2(side*118.*sin(PI*u),-104.*sin(PI*u)+45.*sin(TAU*u))
			var tangent:=to_p-from_p+PI*Vector2(side*118.*cos(PI*u),-104.*cos(PI*u)+90.*cos(TAU*u))
			grub(canvas,q,tangent.angle(),u,.48 if compact or not opts.get("flash_on",true) else 1.)
			continue
		var lift: float = -36.0
		match vk:
			"mortar": lift = -185.0
			"missile", "hive_heavy": lift = -95.0
			"prism_split": lift = -44.0
			"maggot": lift = -28.0
			"icicle": lift = -22.0
			"blood_shot", "slag_shot", "sonic_shot": lift = -16.0
			"eye_beam": lift = -10.0

		var p: Vector2 = from_p.lerp(to_p, u) + Vector2(0.0, lift * sin(PI * u))
		var prev_u: float = maxf(0.0, u - 0.07)
		var prev_p: Vector2 = from_p.lerp(to_p, prev_u) + Vector2(0.0, lift * sin(PI * prev_u))
		var vel: Vector2 = p - prev_p
		var ang: float = vel.angle() if vel.length_squared() > 0.25 else (to_p - from_p).angle()

		var dir:=Vector2.from_angle(ang)
		var normal:=dir.orthogonal()
		# 连续变宽能量尾迹（替代分段折线，密集时自动降级）
		if detail and vk in ["missile", "hive_heavy", "icicle", "slag_shot", "prism_split", "blood_shot", "maggot", "mortar"]:
			var tone := Color("ffae61")
			if vk in ["icicle", "prism_split"]:
				tone = Color("94e6ff")
			elif vk == "blood_shot":
				tone = element_color("blood", mild_gore)
			elif vk == "maggot":
				tone = element_color("blight" if mild_gore else "blood", mild_gore)
			var steps := 10 if vk == "mortar" else 8
			var step_dt := 0.018 if vk == "mortar" else 0.015
			var t_pts := PackedVector2Array()
			var t_hw := PackedFloat32Array()
			var base_tw := (5.8 if vk == "mortar" else 4.2) * size
			for k in steps:
				var phase := maxf(0.0, u - step_dt * float(k))
				var past := from_p.lerp(to_p, phase) + Vector2(0.0, lift * sin(PI * phase))
				var fade := 1.0 - float(k) / float(steps)
				t_pts.append(past)
				t_hw.append(base_tw * fade)
				if k % 2 == 1 and vk != "mortar":
					var off := normal * sin(float(k) * 4.0 + u * 12.0) * float(k) * 1.9
					Brush.shard(canvas, past + off, past + off - dir * 12.0, 1.7, Color(tone, fade * 0.82))
				if phase <= 0.0:
					break
			if t_pts.size() >= 2:
				Brush.tapered_strip(canvas, t_pts, t_hw, Color(tone, 0.56))
				var c_hw := PackedFloat32Array()
				c_hw.resize(t_hw.size())
				for k in t_hw.size():
					c_hw[k] = t_hw[k] * 0.42
				Brush.tapered_strip(canvas, t_pts, c_hw, Color(Brush.core_for(tone), 0.78))
		match vk:
			"mortar":
				# 炮弹与敌方危险圈分开，落点只用两枚向内合拢的准星。
				if not compact:
					for side in [-1.0,1.0]:
						var at:Vector2=to_p+Vector2(side*(64-39*u),32)
						Brush.shard(canvas,at,at-Vector2(side*18,0),3,Color(Brush.BRASS,u))
				if detail:Brush.fragment(canvas,"smoke",p-dir*23,ang-PI/2,48,Color(1,1,1,0.57))
				Brush.fragment(canvas,"metal",p,ang,43*size,Color.WHITE)
				canvas.disk(p,10*size,Brush.INK)
				Brush.rim(canvas,p,9*size,ang-1.54,ang+1.24,3,Brush.LIGHT)

			"missile", "hive_heavy":
				var mcol:=Color("dda976") if vk=="missile" else Color("d88258")
				_blit(canvas,"ember_bolt",p,ang,68*size,26*size,Vector2(0.72,0.5),mcol)
				if detail:Brush.fragment(canvas,"smoke",p-dir*39,ang-PI/2,39,Color(1,1,1,0.42))

			"icicle":
				var shat: bool = bool(meta.get("shatter", false))
				var icol: Color = Color("c0e6ec") if shat else element_color("frost")
				if detail:canvas.glow(p, 26, Color(icol,0.38))
				Brush.fragment(canvas,"ice",p,ang+1.45,(57.0 if shat else 46.0)*size,icol)

			"bone_spear", "bone_shard", "bone_spit", "needle":
				var length:float=(83 if vk=="bone_spear" else (52 if vk=="needle" else 40))*size
				var w:float=(6.2 if vk=="bone_spear" else (1.7 if vk=="needle" else 3.8))*size
				var tail:=p-dir*length*0.67
				var tip:=p+dir*length*0.33
				Brush.stroke3(canvas, tail, tip, w, Color("d7bd95"), 1.0)
				if vk!="needle":
					for side in [-1.0,1.0]:
						Brush.shard(canvas,tail+normal*w*side*1.5,tail.lerp(tip,0.52),w*0.48,Brush.BRASS)
					if detail:Brush.fragment(canvas,"metal",tail,ang,length*0.48,Color(1,1,1,0.8))

			"blood_shot":
				var blood:=element_color("blood",mild_gore)
				if detail and not mild_gore:Brush.fragment(canvas,"drops",p-dir*17,ang,37,Color.WHITE)
				Brush.stroke3(canvas, p - dir * 48.0 * size, p + dir * 4.0, 6.2 * size, blood, 0.96)
				canvas.disk(p, 5.5 * size, blood)
				canvas.disk(p + dir * 2.0, 2.2 * size, Brush.LIGHT)

			"slag_shot":
				Brush.fragment(canvas,"flame",p-dir*17,ang-PI/2,51*size,Color.WHITE)
				Brush.fragment(canvas,"metal",p,ang+u*5,30*size,Color.WHITE)
				canvas.disk(p,3.5,Brush.LIGHT)

			"sonic_shot":
				var scol := element_color("arc")
				for k in (1 if compact else 2):
					var center := p - dir * (13.0 * float(k) + 9.0)
					var sr := 16.0 + float(k) * 7.0
					Brush.sweep_crescent(canvas, center, sr, ang - 1.32, ang + 1.32, 7.2, Brush.dark_edge_for(scol), 0.5)
					Brush.sweep_crescent(canvas, center, sr, ang - 1.24, ang + 1.24, 4.2, scol, 0.5)
					Brush.sweep_crescent(canvas, center, sr + 2.0, ang - 1.0, ang + 1.0, 1.8, Brush.core_for(scol), 0.5)

			"eye_beam":
				# 保留实际弹道与弹射起止点，绝不超前绘制
				var tail_p := from_p
				var source:Dictionary=opts.get("arm_frames",{}).get(row[2],{})
				var gain:=1. if meta.has("from_target") else float(source.get("vfx_gain",1.))
				var strength:float=(0.65 if compact else 1.0)*gain
				var use_flash := bool(opts.get("flash_on", true)) and not compact and gain>.5
				motion.beam(canvas, tail_p, p, time, strength, motion.HOT, 0.68 * size * sqrt(gain), detail and not compact and gain>.5, use_flash)
				if use_flash and detail and u > 0.7:
					motion.sparks(canvas, p, (u - 0.7) * 0.68, motion.FLARE, 9, strength, ang, 3.2, 210.0)

			"maggot":
				var mcol2: Color = element_color("blight" if mild_gore else "blood", mild_gore)
				canvas.glow(p, 24.0, Color(mcol2.r, mcol2.g, mcol2.b, 0.48))
				canvas.disk(p, 9.0, Color("241318"))
				canvas.disk(p, 6.2, mcol2)
				canvas.disk(p + Vector2.from_angle(ang) * 4.0, 2.8, Color("fff2d4"))

			"prism_split":
				for side in [-1.0, 1.0]:
					var split: Vector2 = p - dir * 38.0 * size + normal * side * 11.0 * size
					Brush.stroke3(canvas, split, p + dir * 10.0, 3.6 * size, Color("87bdb7"), 0.92)
				Brush.stroke3(canvas, p - dir * 26.0, p + dir * 16.0, 2.8 * size, Color("b8f4ee"), 0.96)

			_:
				draw_bolt(canvas, p, prev_p, false, time)
	canvas.draw_set_transform(Vector2.ZERO)

static func _row_floor_center(canvas, sim, row: int) -> Vector2:
	var sum := Vector2.ZERO
	var cnt := 0
	for j in sim.targets.size():
		if not sim.active(j):
			continue
		var rj: int = int(sim.targets[j].get("row", 1 if j > 0 else 0))
		if rj == row:
			sum += canvas.point(j)
			cnt += 1
	if cnt > 0:
		return sum / float(cnt) + Vector2(0.0, 66.0 if row == 0 else 52.0)
	return Vector2(1120.0, 628.0) if row == 0 else Vector2(1160.0, 368.0)

static func draw_battlefield_zones(canvas, sim, hero_pos: Vector2, _joints: Array, time: float, layer := "both", opts: Dictionary = {}):
	if sim == null:
		return
	_ensure_loaded()
	var blood_level: int = int(opts.get("blood_level", 2))
	var debris_on: bool = bool(opts.get("debris_on", true))
	var flash_on: bool = bool(opts.get("flash_on", true))
	var mild_gore: bool = bool(opts.get("mild_gore", false)) or blood_level <= 0
	var alpha_mul: float = (1.0 if flash_on else 0.76) * (0.75 if opts.get("warning",false) else 1.0)
	var compact:bool=opts.get("crowded",false) or opts.get("warning",false)
	debris_on=debris_on and not compact
	if compact:alpha_mul*=.76

	if layer == "ground" or layer == "both":
		# 1) 66 烙铁跗足：烙铁热区
		if sim.hot_zone_end > sim.clock:
			var fade: float = clampf(float(sim.hot_zone_end - sim.clock) / 40.0, 0.0, 1.0) * alpha_mul
			var rows: Array = [0, 1] if (sim.branch_is(5, "wide_hot_zone") or sim.branch_is(5, "iron_brand")) else [sim.hot_zone_row if sim.hot_zone_row >= 0 else 0]
			for r_idx in rows:
				var fc: Vector2 = _row_floor_center(canvas, sim, int(r_idx))
				var pulse: float = 0.84 + 0.16 * sin(time * 5.2 + float(r_idx))
				canvas.glow(fc, 220.0, Color(1.0, 0.42, 0.12, 0.34 * fade * pulse), 0.24)
				if not _blit_zone(canvas, "hot_brand", fc, 0.0, 440.0, 112.0, Vector2(0.5, 0.5), Color(1.0, 0.92, 0.82, 0.57 * fade * pulse)):
					PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_aura_fire", fc, 210.0, time * 0.4, Color(1.0, 0.52, 0.18, 0.72 * fade), 0.28)
				if debris_on:
					PartVfx.draw_embers(canvas, Transform2D.IDENTITY, fc + Vector2(sin(time * 2.1) * 75.0, -8.0), time, 0.18 + float(r_idx) * 0.3, 0.75 * fade, 0.85)

		# 2) 68 霜轨鳍足：双排冰轨
		if sim.frost_rail_end > sim.clock:
			var ffade: float = clampf(float(sim.frost_rail_end - sim.clock) / 40.0, 0.0, 1.0) * alpha_mul
			for r_idx in 2:
				var fc2: Vector2 = _row_floor_center(canvas, sim, r_idx)
				var fpulse: float = 0.86 + 0.14 * sin(time * 4.0 + float(r_idx) * 1.4)
				canvas.glow(fc2, 230.0, Color(0.45, 0.88, 1.0, 0.28 * ffade * fpulse), 0.22)
				canvas.draw_set_transform(Vector2.ZERO)
				for side in [-1,1]:
					var rail:=PackedVector2Array()
					for k in 17:
						rail.append(fc2+Vector2((k-8)*26,side*(10+2.6*sin(k*3.9+side))))
					canvas.draw_polyline(rail,Color("80ddee",.51*ffade),3,true)
					if not compact:
						for k in range(1,16,3):
							var phase:=.5+.5*sin(time*3-k*.65+side)
							var tip:Vector2=rail[k]+Vector2(side*12,-7-15*phase)
							Brush.shard(canvas,rail[k],tip,4,Color("affaff",(.27+.56*phase)*ffade))
							Brush.shard(canvas,rail[k-1],rail[k+1],2,Color("f0ffff",phase*ffade))
				if not _blit_zone(canvas, "frost_cage", fc2 + Vector2(-120.0, -6.0), 0.0, 148.0, 62.0, Vector2(0.5, 0.6), Color(0.88, 0.96, 1.0, 0.68 * ffade)):
					PartVfx.draw_frost_mist(canvas, Transform2D.IDENTITY, fc2, time, 0.25 + float(r_idx) * 0.4, 0.8 * ffade, 0.95)
				else:
					_blit_zone(canvas, "frost_cage", fc2 + Vector2(120.0, -6.0), 0.0, 148.0, 62.0, Vector2(0.5, 0.6), Color(0.88, 0.96, 1.0, 0.68 * ffade))
				if debris_on:
					PartVfx.draw_frost_mist(canvas, Transform2D.IDENTITY, fc2, time, 0.4 + float(r_idx) * 0.3, 0.58 * ffade, 0.80)

		# 3) 69 朝圣跪甲：0.7s 蓄势脚底圣环
		if sim.pilgrim_kick_at > sim.clock:
			var prog: float = clampf(1.0 - float(sim.pilgrim_kick_at - sim.clock) / 70.0, 0.0, 1.0)
			var rad: float = lerpf(150.0, 72.0, prog)
			PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_sacred_seal", hero_pos + Vector2(0.0, -8.0), rad, time * 1.9, Color(1.0, 0.88, 0.52, (0.52 + 0.42 * prog) * alpha_mul), 0.24)
			canvas.glow(hero_pos + Vector2(0.0, -14.0), rad * 0.72, Color(1.0, 0.84, 0.42, 0.32 * alpha_mul), 0.26)

	if layer == "overlay" or layer == "both":
		# 4) 33 火控测距棱镜头：弹道分裂棱镜场域
		if sim.prism_end > sim.clock:
			var pfade: float = clampf(float(sim.prism_end - sim.clock) / 40.0, 0.0, 1.0) * alpha_mul
			var ppos: Vector2 = hero_pos + Vector2(128.0, -218.0)
			var psc: float = 65.0 + 4.0 * sin(time * 4.5)
			canvas.glow(ppos, psc * 0.58, Color(0.45, 0.96, 0.92, 0.14 * pfade))
			if not _blit_zone(canvas, "prism_field", ppos, time * 0.65, psc, psc, Vector2(0.5, 0.5), Color(0.95, 1.0, 1.0, 0.52 * pfade)):
				_blit(canvas, "beam_reticle", ppos, time * 1.2, psc, psc, Vector2(0.5, 0.5), Color(0.58, 0.98, 0.94, 0.85 * pfade))

		# 5) 70 折光跃肢：折光替身残影
		if sim.decoy_end > sim.clock and not sim.decoy_used:
			var dfade: float = clampf(float(sim.decoy_end - sim.clock) / 35.0, 0.0, 1.0) * alpha_mul
			var dpos: Vector2 = hero_pos + Vector2(128.0, -142.0)
			var shimmer: float = 0.78 + 0.22 * sin(time * 12.0)
			PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_abyss_vortex", dpos + Vector2(0.0, 118.0), 68.0, time * 1.4, Color(0.68, 0.86, 1.0, 0.56 * dfade), 0.24)
			canvas.glow(dpos, 78.0, Color(0.58, 0.88, 1.0, 0.30 * dfade * shimmer))
			_blit(canvas, "ward_barrier", dpos, 0.0, 80.0, 138.0, Vector2(0.5, 0.5), Color(0.76, 0.86, 1.0, 0.58 * dfade * shimmer))
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_line(dpos + Vector2(0.0, -76.0), dpos + Vector2(0.0, 76.0), Color(0.84, 0.96, 1.0, 0.52 * dfade * shimmer), 2.5, true)

		# 6) 40 棘轮绞索：两敌间黄铜锯链连线
		if sim.snare != null and sim.clock <= int(sim.snare.get("end", 0)):
			var sa: int = int(sim.snare.get("a", -1))
			var sb: int = int(sim.snare.get("b", -1))
			if sa >= 0 and sim.active(sa):
				var p_a: Vector2 = canvas.point(sa)
				var p_b: Vector2 = canvas.point(sb) if (sb >= 0 and sim.active(sb)) else (hero_pos + Vector2(72.0, -112.0))
				var moved: bool = bool(sim.snare.get("moved", false))
				var ccol: Color = Color("ff6e54") if moved else Color("e6b868")
				var span: Vector2 = p_b - p_a
				var perp: Vector2 = span.normalized().orthogonal() if span.length_squared() > 4.0 else Vector2.UP
				var chain_pts := PackedVector2Array()
				for k in 15:
					var frac: float = float(k) / 14.0
					var sag: float = sin(frac * PI) * (14.0 if not moved else 3.0)
					var tooth:float=(2.2*sin(frac*TAU*2.0-time*5.0) if not moved else .6)*sin(frac*PI)
					chain_pts.append(p_a.lerp(p_b, frac) + Vector2(0.0, sag) + perp * tooth)
				canvas.draw_set_transform(Vector2.ZERO)
				canvas.draw_polyline(chain_pts,Color(Brush.INK,.83*alpha_mul),5.8,true)
				canvas.draw_polyline(chain_pts,Color(ccol,.87*alpha_mul),2.2,true)
				if not compact and span.length()>60:
					for k in range(1,14):
						var axis:Vector2=(chain_pts[k+1]-chain_pts[k-1]).normalized()
						var at:=chain_pts[k]
						var shine:=.5+.5*cos(k*.65-time*5)
						var across:=perp*(3.5 if k%2 else 1.7)
						var tip:=axis*minf(10,span.length()/32)
						canvas.draw_polyline(PackedVector2Array([at-tip,at+across,at+tip,at-across,at-tip]),Color(ccol.lerp(Brush.LIGHT,shine),alpha_mul*.94),1.6,true)
				for ep in [p_a, p_b]:
					canvas.ring(ep, 22.0, Color(ccol.r, ccol.g, ccol.b, 0.85 * alpha_mul), 3.0)

		# 7) 42 移植圣钉：钉入敌人截疗圣钉
		if sim.nail_end > sim.clock and sim.nail_target >= 0 and sim.active(sim.nail_target):
			var npos: Vector2 = canvas.point(sim.nail_target) + Vector2(0.0, -28.0)
			var npulse: float = 0.86 + 0.14 * sin(time * 6.0)
			canvas.glow(npos, 52.0, Color(1.0, 0.82, 0.42, 0.36 * npulse * alpha_mul))
			if not _blit_zone(canvas, "sacred_nail", npos, 0.0, 68.0, 70.0, Vector2(0.5, 0.55), Color(1.0, 0.96, 0.86, 0.92 * alpha_mul)):
				PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_sacred_seal", npos, 42.0, time * 1.3, Color(1.0, 0.84, 0.44, 0.82 * alpha_mul), 1.0)

		# 8) 61 余烬烟囱：敌人身上的引火线火花
		if not sim.ember_fuses.is_empty():
			var fuse_counts: Dictionary = {}
			for ef in sim.ember_fuses:
				var ti: int = int(ef.get("target", -1))
				if ti >= 0 and sim.active(ti):
					fuse_counts[ti] = int(fuse_counts.get(ti, 0)) + 1
			for ti in fuse_counts:
				var fcnt: int = int(fuse_counts[ti])
				var tp: Vector2 = canvas.point(int(ti))
				for k in mini(3, fcnt):
					var ang: float = time * 3.8 + float(k) * (TAU / float(maxi(1, fcnt)))
					var fp: Vector2 = tp + Vector2(cos(ang) * 44.0, sin(ang) * 26.0 - 12.0)
					canvas.glow(fp, 22.0, Color(1.0, 0.48, 0.12, 0.65 * alpha_mul))
					canvas.disk(fp, 5.2, Color("241318"))
					canvas.disk(fp, 3.4, Color("ffbe4f"))

		# 9) 54 缝眼痛觉罩：闭眼记痛暗红眼印
		if sim.pain_hood_end > sim.clock:
			var hpos: Vector2 = hero_pos + Vector2(-65.0, -254.0)
			var charge_k: float = clampf(float(sim.pain_hood_max_loss) / 18.0, 0.25, 1.0)
			var hsz: float = 54.0 + 18.0 * charge_k
			canvas.glow(hpos, hsz * 0.6, Color(0.92, 0.24, 0.48, (0.28 + 0.34 * charge_k) * alpha_mul))
			if not _blit_zone(canvas, "hex_brand", hpos, -time * 0.7, hsz, hsz, Vector2(0.5, 0.5), Color(1.0, 0.86, 0.92, (0.65 + 0.30 * charge_k) * alpha_mul)):
				PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_eye_halo", hpos, hsz * 0.48, -time * 0.8, Color(0.95, 0.32, 0.52, 0.78 * alpha_mul), 1.0)

		# 10) 59 翻壳蟹背：合壳待反黄铜护弧
		if sim.crab_shell != null and sim.clock <= int(sim.crab_shell.get("end", 0)):
			var cpos: Vector2 = hero_pos + Vector2(82.0, -148.0)
			_blit(canvas, "ward_barrier", cpos, 0.08, 78.0, 114.0, Vector2(0.5, 0.5), Color(1.0, 0.84, 0.48, 0.62 * alpha_mul))

	canvas.draw_set_transform(Vector2.ZERO)

static func draw_enemy_statuses(canvas, sim, idx: int, pos: Vector2, scale_by: float, time: float, opts: Dictionary = {}):
	if sim == null or idx < 0 or idx >= sim.targets.size() or not sim.active(idx):
		return
	_ensure_loaded()
	var t: Dictionary = sim.targets[idx]
	var sc: float = clampf(scale_by, 0.48, 1.35)
	var blood_level: int = int(opts.get("blood_level", 2))
	var debris_on: bool = bool(opts.get("debris_on", true))
	var flash_on: bool = bool(opts.get("flash_on", true))
	var mild_gore: bool = bool(opts.get("mild_gore", false)) or blood_level <= 0
	var alpha_mul: float = (1.0 if flash_on else 0.76) * (0.75 if opts.get("warning",false) else 1.0)
	var compact:bool=opts.get("crowded",false) or opts.get("warning",false)
	debris_on=debris_on and not compact
	if compact:alpha_mul*=.76

	# 短拉结束后仍可能处于脱离掩护状态，用断链和倒计时弧提示。
	var exposed:=int(t.get("drag",0))-int(sim.clock)
	if exposed>0:
		var at:=pos+Vector2(-73,59)*sc
		var a:=alpha_mul*minf(1.0,exposed*0.1)
		for side in [-1.0,1.0]:
			var center:Vector2=at+Vector2(6,-4)*side
			var start:float=-2.5 if side<0 else 0.64
			Brush.rim(canvas,center,6.8,start,start+4.0,5,Color(Brush.INK,a))
			Brush.rim(canvas,center,6.8,start,start+4.0,2.8,Color(Brush.LIGHT,a))
		Brush.rim(canvas,at,17,-1.57,-1.57+5.95*minf(1.0,exposed/float(t.get("exposure_span",185))),2.4,Color(Brush.BRASS,a))

	# 1) 锁定 marked
	if int(t.get("marked", 0)) > sim.clock:
		var mr: float = 76.0 * sc
		PiercePaint.paint(canvas,PiercePaint.SIGIL,pos,.18*time,Vector2.ONE*mr*2.,Color("63e5d8"),.68*alpha_mul)

	# 2) 灼烧 burn
	var burn_n: int = int(t.get("burn", 0))
	if burn_n > 0:
		var b_cnt: int = mini(4, burn_n)
		Brush.fragment(canvas,"flame",pos+Vector2(-58,38)*sc,0.16*sin(time*8.0),(40+4*b_cnt)*sc,Color(1,1,1,alpha_mul))
		for j in b_cnt:
			var f:float=fposmod(time*(.87+.09*j)+j*.37+idx*.19,1.0)
			var side:=1 if j%2 else -1
			var pt:Vector2=pos+Vector2(side*(46+9*j)+9*sin(6*f+idx+j),56-f*124)*sc
			var strength:=sin(PI*f)*alpha_mul
			canvas.glow(pt,23*sc,Color(1,.46,.12,.38*strength))
			if debris_on:
				Brush.shard(canvas,pt,pt+Vector2(4*sin(j+f*5),-17)*sc,2.3*sc,Color("ffd585",strength))

	# 3) 流血 blood
	var blood_n: int = int(t.get("blood", 0))
	if blood_n > 0:
		if mild_gore:
			canvas.ring(pos, (64.0 + 3.0 * sin(time * 5.0)) * sc, Color(0.85, 0.70, 0.44, 0.58 * alpha_mul), 2.0)
		else:
			var d_cnt: int = mini(5, blood_n if blood_level >= 2 else maxi(1, ceili(float(blood_n) * 0.5)))
			for j in d_cnt:
				var f:=fposmod(time*1.16+j*.31+idx*.41,1.0)
				var pt2:=pos+Vector2(sin(j*3.75+idx)*68,-20+108*f*f)*sc
				var opacity:=alpha_mul*sin(PI*f)
				Brush.shard(canvas,pt2-Vector2(0,(6+23*f)*sc),pt2,2.4*sc,Color("ca3749",opacity))
				canvas.disk(pt2,3.7*sc,Color("8b1628",opacity))

	# 4) 霜冻 / 冻结 frost & is_frozen
	var frost_n: int = int(t.get("frost", 0))
	var frozen: bool = sim.is_frozen(idx)
	if frozen:
		var foot := pos+Vector2(0,88)*sc
		for j in 3:
			var pt := foot+Vector2((j-1)*36.0,8.0 if j==1 else 0.0)*sc
			Brush.fragment(canvas,"ice",pt,(j-1)*0.46,(52 if j==1 else 65)*sc,Color(0.82,0.96,1,alpha_mul))
		if debris_on:
			PartVfx.draw_frost_mist(canvas,Transform2D.IDENTITY,foot,time,idx*0.3,0.84*alpha_mul,sc)
	elif frost_n > 0:
		PartVfx.draw_frost_mist(canvas, Transform2D.IDENTITY, pos + Vector2(0.0, 34.0 * sc), time, float(idx) * 0.27, clampf(0.5 + 0.14 * float(frost_n), 0.5, 1.1) * alpha_mul, sc * 0.82)

	# 5) 麻痹 stasis
	var stasis_n: int = int(t.get("stasis", 0))
	if stasis_n > 0:
		var base:=pos+Vector2(0,32)*sc
		var power:=clampf(.45+stasis_n*.1,.45,.88)*alpha_mul
		var offset:=Vector2(43,12*sin(time*5+idx))*sc
		motion.bolt(canvas,base-offset,base+offset,time,power,.52,idx*2.13,false)

	# 6) 孢蚀 blight
	var blight_n: int = int(t.get("blight", 0))
	if blight_n > 0:
		for side in [-1,1]:
			var pt := pos+Vector2(side*53,32+sin(time*2.6+side)*8)*sc
			Brush.fragment(canvas,"spores",pt,side*0.45,(38+mini(4,blight_n)*5)*sc,Color(1,1,1,alpha_mul))

	# 7) 审判烙印 brand_judge
	if int(t.get("brand_judge_end", 0)) > sim.clock:
		PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_sacred_seal", pos + Vector2(-38.0, -57.0) * sc, 23.0 * sc, time * 1.1, Color(1.0, 0.90, 0.54, 0.74 * alpha_mul), 1.0)

	# 8) 深渊血咒 brand_hex
	if int(t.get("brand_hex_end", 0)) > sim.clock:
		var hsz2: float = 47.0 * sc
		if not _blit_zone(canvas, "hex_brand", pos + Vector2(52.0, -8.0) * sc, -time * 0.75, hsz2, hsz2, Vector2(0.5, 0.5), Color(1.0, 0.86, 0.92, 0.48 * alpha_mul)):
			PartVfx.draw_boss_seal(canvas, Transform2D.IDENTITY, "boss_abyss_vortex", pos + Vector2(0.0, 8.0 * sc), 48.0 * sc, -time * 0.9, Color(0.92, 0.36, 0.64, 0.68 * alpha_mul), 1.0)

	# 9) 封修 seal_end
	if int(t.get("seal_end", 0)) > sim.clock:
		var spos: Vector2 = pos + Vector2(40.0 * sc, -30.0 * sc)
		if not _blit_zone(canvas, "sacred_nail", spos, 0.25, 58.0 * sc, 60.0 * sc, Vector2(0.5, 0.5), Color(1.0, 0.78, 0.62, 0.86 * alpha_mul)):
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.ln(spos + Vector2(-10, -10) * sc, spos + Vector2(10, 10) * sc, Color("ff6e54"), 3.2)
			canvas.ln(spos + Vector2(10, -10) * sc, spos + Vector2(-10, 10) * sc, Color("ff6e54"), 3.2)

	# 10) 破口/易伤/脆化 weak / fragile / mech_vuln
	if int(t.get("weak", 0)) > sim.clock or int(t.get("fragile", 0)) > 0 or int(t.get("mech_vuln", 0)) > sim.clock:
		var wpos: Vector2 = pos + Vector2(-42.0 * sc, -26.0 * sc)
		var wpulse: float = 0.7 + 0.3 * sin(time * 7.0 + float(idx))
		canvas.glow(wpos, 18.0 * sc, Color(1.0, 0.76, 0.34, 0.52 * wpulse * alpha_mul))
		canvas.shape([wpos.x, wpos.y - 9.0 * sc, wpos.x + 7.0 * sc, wpos.y, wpos.x, wpos.y + 9.0 * sc, wpos.x - 7.0 * sc, wpos.y], Color(1.0, 0.84, 0.46, 0.85 * wpulse), Color("241318"), 1.6)

	canvas.draw_set_transform(Vector2.ZERO)
