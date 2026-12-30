extends RefCounted
# 每个分支用战斗数据中的稳定键。签名只控制轮廓和运动，不参与结算。
const Brush:=preload("res://combat_brush.gd")
const ULTIMATE:={
	"drill_detonate":"blast", "drill_sub_cd":"fan",
	"sickle_crimson_tide":"crescent", "sickle_dual_moon":"cross",
	"shield_reflect_wall":"echo", "shield_grind_front":"saw",
	"tentacle_drag_all":"fang", "tentacle_feast_rush":"drain",
	"boiler_superheat":"blast", "boiler_slag_shell":"forge",
	"brood_queen_swarm":"flock", "brood_symbiotic_carapace":"shell",
	"eye_weakpoint_expose":"lock", "eye_break_chain":"prism",
	"hive_seeker_salvo":"rain", "hive_clockwork_feed":"gear",
	"piston_seismic_crack":"fracture", "piston_rebound_drive":"spring",
	"frog_apex_leap":"spike", "frog_predator_reset":"drain",
	"saw_rush":"saw", "saw_graft":"stitch",
	"ram_fault":"fracture", "ram_rewind":"rewind",
	"lens_focus":"lock", "lens_rain":"rain",
	"cryo_spike":"pike", "cryo_dome":"shell",
	"carrion_hatch":"flock", "carrion_sap":"drain",
	"arc_pierce":"pike", "arc_net":"net",
	"mortar_rain":"rain", "mortar_cache":"reload",
	"holy_brand":"brand", "holy_oath":"wings",
	"maw_crush":"fang", "maw_digest":"drain",
	"jelly_storm":"net", "jelly_rest":"spring",
	"needle_burst":"spring", "needle_filter":"cleanse",
	"china_shards":"prism", "china_glaze":"shell",
	"claw_rend":"fang", "claw_molt":"shell",
	"pod_lock":"lock", "pod_fire":"rain",
	"wing_feast":"drain", "wing_dash":"crescent",
	"pus_cloud":"flock", "pus_eggs":"bloom",
	"fin_shards":"fan", "fin_armor":"prism",
	"halo_verdict":"brand", "halo_grace":"wings",
	"incubator_twin_blast":"blast", "incubator_nursery_pulse":"bloom",
	"pain_crimson_nova":"spike", "pain_martyr_ward":"wings",
	"reactor_zero":"spike", "reactor_turbine":"gear",
	"aurum_rain":"rain", "aurum_reflow":"drain",
	"spine_echo":"cross", "spine_reserve":"reload",
	"prism_burn":"fan", "prism_long":"prism",
	"scream_rift":"fracture", "scream_mute":"echo",
	"crown_debt":"brand", "crown_tithe":"drain",
	"spider_brood":"flock", "spider_net":"net",
	"anchor_crush":"fracture", "anchor_brace":"shell",
	"stitch_vital":"stitch", "stitch_thorn":"pike",
	"gear_bite":"saw", "gear_return":"rewind",
	"cord_twin":"net", "cord_winch":"fang",
	"gill_purge":"cleanse", "gill_plague":"flock",
	"nail_seal":"pike", "nail_bless":"wings",
	"graft_tear":"cross", "graft_relay":"stitch",
	"gun_salvo":"fan", "gun_transfuse":"drain",
	"gill_flood":"echo", "gill_breath":"cleanse",
	"rib_lance":"pike", "rib_regrow":"reload",
	"clock_surge":"gear", "clock_bank":"rewind",
	"lung_bloom":"bloom", "lung_symbiosis":"stitch",
	"flow_blade":"crescent", "flow_pump":"spring",
	"cocoon_spines":"spike", "cocoon_nest":"bloom",
	"ear_echo":"echo", "ear_shelter":"shell",
	"jaw_hunt":"fang", "jaw_drink":"drain",
	"slag_spray":"rain", "slag_fuel":"forge",
	"hood_curse":"brand", "hood_relief":"cleanse",
	"pupil_rot":"flock", "pupil_feed":"drain",
	"mirror_ray":"prism", "mirror_veil":"shell",
	"beak_chisel":"pike", "beak_plate":"forge",
	"throat_duet":"echo", "throat_tempo":"gear",
	"crab_shatter":"fracture", "crab_bastion":"shell",
	"pipe_jet":"fan", "pipe_purify":"cleanse",
	"ember_burst":"blast", "ember_recycle":"rewind",
	"medusa_shock":"net", "medusa_save":"bloom",
	"wing_scissor":"cross", "wing_capacitor":"spring",
	"hook_quake":"fracture", "hook_drag":"fang",
	"wheel_saw":"saw", "wheel_spin":"gear",
	"iron_brand":"brand", "iron_forge":"forge",
	"sucker_bind":"net", "sucker_drain":"drain",
	"rail_sleet":"rain", "rail_glide":"crescent",
	"kneel_smite":"cross", "kneel_vow":"wings",
	"leap_ambush":"pike", "leap_guard":"prism",
	"pile_crack":"fracture", "pile_spring":"spring",
	"ult_overdrive":"gear", "ult_siphon":"drain",
}

# 每行依次为 +3 左右、+5 左右。弹道和落点共用动作名。
const WEAPON:={
	"cleaver":["crescent","shell","fang","cross"],
	"lance":["pike","lock","fan","net"],
	"scythe":["flock","drain","crescent","wings"],
	"maul":["echo","brand","net","fracture"],
	"twin":["bloom","pike","fan","cross"],
	"hook":["net","fang","gear","fracture"],
	"gun":["blast","lock","prism","pike"],
	"scatter":["rain","saw","lock","fan"],
	"flamer":["blast","spring","bloom","pike"],
	"mortar":["fracture","brand","flock","rain"],
	"rail":["lock","spike","echo","fan"],
	"coil":["spring","pike","prism","net"],
	"frost":["spike","shell","prism","net"],
	"sun":["blast","brand","fan","wings"],
	"venom":["lock","bloom","flock","drain"],
	"blood":["fang","cleanse","stitch","crescent"],
	"hex":["brand","net","lock","blast"],
	"storm":["pike","shell","rain","net"],
	"swords":["brand","shell","crescent","fan"],
	"split":["spike","blast","cross","gear"],
	"hunt":["fang","spring","lock","crescent"],
	"halo":["spike","rewind","saw","shell"],
	"silence":["lock","pike","net","cross"],
	"seasons":["spike","blast","fan","rain"],
	"disc":["saw","fang","gear","forge"],
	"tower":["spring","fracture","echo","shell"],
	"thorn":["fang","spring","rain","spike"],
	"mirror":["prism","cleanse","cross","spike"],
	"ram":["echo","pike","fracture","fan"],
	"aegis":["stitch","echo","brand","wings"],
	"markbow":["pike","spring","lock","fan"],
	"viper":["bloom","fang","prism","pike"],
	"harpoon":["fang","lock","pike","rewind"],
	"volley":["flock","spike","rain","lock"],
	"leech":["fang","shell","wings","fan"],
	"repeater":["net","spike","fan","pike"],
	"evo_magma_axe":["blast","saw","fracture","cross"],
	"evo_flesh_maw":["fang","drain","crescent","wings"],
	"evo_jellyfish":["net","spring","prism","fan"],
	"evo_ocular_rifle":["lock","bloom","rain","pike"],
	"evo_singularity":["brand","net","fracture","blast"],
	"evo_ocular_reliquary":["cleanse","lock","flock","wings"],
	"evo_phase_rift":["pike","prism","cross","gear"],
	"evo_sacred_wheel":["fan","shell","saw","brand"],
	"evo_superconduct_wall":["shell","cleanse","prism","fracture"],
	"evo_carapace_shield":["bloom","shell","drain","rain"],
	"evo_rail_crossbow":["pike","spring","fracture","fan"],
	"evo_bonewing_bow":["flock","wings","rain","cross"],
}

static func weapon_action(id:String,tier:int,choice:String)->String:
	if not WEAPON.has(id) or tier not in [3,5] or choice not in ["a","b"]:return ""
	return WEAPON[id][(2 if tier==5 else 0)+(1 if choice=="b" else 0)]

static func action(meta:Dictionary)->String:
	return meta.get("motion",ULTIMATE.get(meta.get("code",""),""))

# 弓矢沿不同弧线分叉，交叉斩走相反半弧。起点、终点和命中时刻沿用战斗队列。
static func lift(motion:String,wave:int,base:float)->float:
	var side:=1.0 if wave%2 else -1.0
	match motion:
		"fan":return (-1.0 if wave%2 else 1.0)*(26.0+21.0*wave)
		"cross","crescent":return side*(80.0+wave*17)
		"rain","flock":return -142.0-18.0*(wave%3)
		"prism","echo":return side*52.0
		"pike","lock","brand":return 0.0
		"net","fang":return -56.0+52.0*(wave%3)
		"fracture","spike":return 65.0
		"gear","saw":return 46.0*side
	return base

static func draw_trail(c, what: String, p: Vector2, ang: float, col: Color, t: float, wave: int):
	var dir := Vector2.from_angle(ang)
	var n := dir.orthogonal()
	var strength := sin(PI * t)
	if strength <= 0.02:
		return
	match what:
		"fan", "net", "prism", "pike", "echo":
			for side in [-1.0, 1.0]:
				var off: Vector2 = n * side * (6.0 + 6.0 * strength)
				Brush.stroke3(c, p + off * 1.6 - dir * 64.0, p + off, 2.8 * strength, col, strength * 0.85)
		"rain", "flock", "blast", "bloom":
			Brush.fragment(c, "sparks", p - dir * 30.0, ang + PI, 58.0, Color(col.lerp(Color.WHITE, 0.4), strength * 0.82))
		"gear", "saw", "cross", "crescent", "fang":
			var a := ang + (1.0 if wave % 2 else -1.0) * t * TAU
			Brush.sweep_crescent(c, p, 30.0, a, a + 2.9, 7.5 * strength, Color(col, strength * 0.86), 0.76)
			Brush.sweep_crescent(c, p, 31.0, a + 0.5, a + 2.9, 2.4 * strength, Color(Brush.core_for(col), strength), 0.82)
		_:
			Brush.stroke3(c, p - dir * 74.0, p, 3.6 * strength, col, strength * 0.86)

# 每次只画一个短动作。环刃留空中心，防守动作沿角色外缘收束。
static func draw(c, what: String, p: Vector2, u: float, r: float, col: Color, alpha: float, angle: float, detail: bool):
	if what == "" or u >= 0.91:
		return
	var life: float = (1.0 - smoothstep(0.20, 0.91, u)) * alpha
	if life <= 0.02:
		return
	var fast := 1.0 - pow(1.0 - u, 3.0)
	var edge := Brush.dark_edge_for(col)
	var core := Brush.core_for(col)
	var ink := Color(edge, life * 0.90)
	var tone := Color(col.lerp(core, 0.16), life * 0.96)
	var light := Color(core, life)
	var gold := Color(Brush.BRASS, life)
	var dir := Vector2.from_angle(angle)
	match what:
		"saw", "gear", "rewind":
			var spin := fast * (-1.9 if what == "rewind" else 2.5)
			var rad := r * (1.18 - fast * 0.58 if what == "rewind" else 0.68 + 0.25 * fast)
			var count := 8 if what == "saw" else 6
			c.glow(p, rad * 1.15, Color(col, life * 0.22))
			for k in count:
				var a := TAU * float(k) / float(count) + spin
				var v := Vector2.from_angle(a)
				var at := p + v * rad
				Brush.stroke3(c, at, at + v.rotated(1.05 if what == "saw" else -0.32) * r * 0.36, 4.4, col if k % 2 == 0 else core, life)
			for k in 3:
				var a := TAU * float(k) / 3.0 + spin
				Brush.sweep_crescent(c, p, rad, a, a + 1.96, 9.5, ink, 0.72)
				Brush.sweep_crescent(c, p, rad, a + 0.05, a + 1.96, 6.2, gold if what == "gear" else tone, 0.75)
				Brush.sweep_crescent(c, p, rad + 2.5, a + 0.35, a + 1.96, 2.2, light, 0.80)
		"cross", "crescent", "fang":
			c.glow(p, r * 0.95, Color(col, life * 0.28))
			for side in [-1.0, 1.0]:
				var axis: Vector2 = Vector2.from_angle(angle + side * 0.86)
				if what == "cross":
					var cut := p + axis * r * (fast - 0.55)
					Brush.ribbon(c, cut - axis * r * 1.05, cut + axis * r * 1.05, side * r * 0.14, 8.5 * (0.6 + 0.4 * life), col, life, 14, true)
				else:
					var arc_a: float = angle + PI * 0.5 * side + (1.25 * fast if what == "crescent" else 0.0)
					var radius := r * (1.20 - 0.62 * fast if what == "fang" else 0.72 + 0.36 * fast)
					var pw := 16.0 if what == "crescent" else 12.5
					Brush.sweep_crescent(c, p, radius, arc_a - 1.12, arc_a + 1.12, pw * 1.2, ink, 0.74)
					Brush.sweep_crescent(c, p, radius, arc_a - 1.08, arc_a + 1.12, pw * 0.88, tone, 0.76)
					Brush.sweep_crescent(c, p, radius + 3.0, arc_a - 0.78, arc_a + 1.12, 3.0, light, 0.82)
					if what == "fang":
						for k in [-1, 0, 1]:
							var tooth := Vector2.from_angle(arc_a + float(k) * 0.52)
							Brush.stroke3(c, p + tooth * radius, p + tooth * (radius - r * 0.42), 3.8, core, life)
		"fan", "pike", "rain", "spike":
			for k in [-1, 0, 1]:
				var axis := dir.rotated(float(k) * 0.39 if what == "fan" else 0.0)
				if what == "rain":
					axis = Vector2(0.24, 0.97)
				elif what == "spike":
					axis = Vector2.UP.rotated(0.42 * float(k))
				var off := float(k) * r * (0.44 if what == "rain" else 0.24)
				var tip := p + axis.orthogonal() * off + axis * r * (1.40 * fast - 0.18 - absf(float(k)) * 0.20)
				var end := tip - axis * r * (1.58 if what == "pike" else 1.18)
				Brush.stroke3(c, end, tip, 6.8 if what == "pike" else 5.6, col, life)
				if detail and what == "spike":
					Brush.fragment(c, "ice" if col == Brush.PALETTE.frost else "metal", end.lerp(tip, 0.36), axis.angle() + PI * 0.5, r * 0.70, Color(1, 1, 1, life))
		"lock", "brand", "prism":
			var rad := r * (1.22 - 0.70 * fast if what != "prism" else 0.50 + 0.60 * fast)
			c.glow(p, rad * 0.95, Color(col, life * 0.24))
			for k in 4:
				var a := float(k) * PI * 0.5 + (fast * 1.15 if what == "prism" else 0.0)
				var v := Vector2.from_angle(a)
				if what == "brand":
					Brush.stroke3(c, p + v * rad * 0.32, p + v * rad * 1.66, 5.2, col, life)
				if what == "prism":
					Brush.ribbon(c, p + v * rad, p + v.rotated(PI * 0.5) * rad, r * 0.08, 4.8, col, life * 0.92, 10, true)
					Brush.stroke3(c, p + v * rad, p + v * rad * 1.38, 2.8, core, life)
				else:
					Brush.sweep_crescent(c, p, rad, a - 0.56, a + 0.56, 8.2, ink, 0.5)
					Brush.sweep_crescent(c, p, rad, a - 0.52, a + 0.52, 4.6, tone, 0.5)
					Brush.stroke3(c, p + v * rad * 1.38, p + v * rad * 0.78, 3.0, core, life)
		"net", "stitch":
			for k in 4:
				var a := float(k) * PI * 0.25 + fast * 0.46
				if what == "net":
					var pos := p + Vector2.from_angle(a) * r * (1.14 - 0.28 * fast)
					var next := p + (pos - p).rotated(PI * 0.52)
					var mid := pos.lerp(next, 0.52) + Vector2.from_angle(a + 0.85) * r * 0.18
					for side in [-1.0, 1.0]:
						var a0: Vector2 = p + (pos - p) * side
						var e0: Vector2 = p + (mid - p) * side
						var a1: Vector2 = p + (next - p) * side
						var z_pts := PackedVector2Array([a0, a0.lerp(e0, 0.5) + Vector2(4.0, -5.0) * side, e0, e0.lerp(a1, 0.5) + Vector2(-4.0, 5.0) * side, a1])
						var z_hw := PackedFloat32Array([2.6, 3.4, 3.8, 2.8, 1.8])
						Brush.tapered_strip(c, z_pts, z_hw, tone)
						var c_hw := PackedFloat32Array([1.1, 1.5, 1.7, 1.2, 0.8])
						Brush.tapered_strip(c, z_pts, c_hw, light)
					Brush.sweep_crescent(c, p, r * 0.80, a * 2.0 - 0.48, a * 2.0 + 0.88, 4.6, tone, 0.72)
				else:
					var v := p + Vector2(0.0, r * (0.45 * float(k) - 0.65))
					var d := Vector2(r * (0.64 - 0.38 * fast), r * 0.20)
					Brush.stroke3(c, v - d, v + d, 3.8, core, life)
					Brush.stroke3(c, v + Vector2(-d.x, d.y), v + Vector2(d.x, -d.y), 3.2, col, life)
		"fracture", "blast":
			c.glow(p, r * 1.1, Color(col, life * 0.30))
			for k in (5 if detail else 3):
				var axis := Vector2.from_angle(float(k) * 2.4 + angle)
				if what == "fracture":
					axis.y *= 0.42
				var tip := p + axis * r * (0.58 + fast)
				var elbow := p.lerp(tip, 0.54) + axis.orthogonal() * 14.0
				Brush.stroke3(c, p, elbow, 6.2, col, life)
				Brush.stroke3(c, elbow, tip, 4.0, core, life)
				if detail:
					Brush.fragment(c, "metal" if what == "fracture" else "sparks", tip, axis.angle(), r * 0.58, Color(1, 1, 1, life))
		"drain", "flock", "bloom", "cleanse":
			var inward := what == "drain"
			for k in (6 if detail else 4):
				var axis := Vector2.from_angle(float(k) * 2.4 + fast * (1.55 if inward else -0.90))
				var rad := r * (1.24 - fast if inward else 0.42 + fast * (0.62 + 0.14 * float(k % 3)))
				var pos := p + axis * rad
				if what == "cleanse":
					pos = p + Vector2(axis.x * r, (0.64 - 1.96 * u) * r + axis.y * 14.0)
				elif what == "flock":
					pos.y += r * 0.22 * sin(14.0 * u + float(k))
				var tip_d := Vector2.UP if what == "cleanse" else axis.rotated(-0.53)
				Brush.ribbon(c, pos - tip_d * 20.0, pos + tip_d * 14.0, 7.0 * (1.0 if k % 2 == 0 else -1.0), 4.6, col if k % 2 == 0 else core, life, 10, true)
				if detail and k % 2 == 0:
					var key := "spores" if what == "bloom" else ("relic" if what == "cleanse" else "sparks")
					Brush.fragment(c, key, pos, axis.angle(), r * 0.64, Color(1, 1, 1, life * 0.88))
		"echo", "spring", "reload":
			for k in 3:
				var phase := clampf((u - 0.085 * float(k)) * 1.83, 0.0, 1.0)
				if phase <= 0.0:
					continue
				var rad := r * (0.32 + 0.82 * phase)
				var pos := p
				if what != "echo":
					pos += Vector2(0.0, (0.47 * float(k) - 0.54) * r)
					rad = r * (1.22 - phase * 0.52)
				var a: float = 0.2 if what == "echo" else (-PI * 0.5 if what == "spring" else PI * 0.5)
				Brush.sweep_crescent(c, pos, rad, a - 0.88, a + 0.88, 9.5, ink, 0.5)
				Brush.sweep_crescent(c, pos, rad, a - 0.84, a + 0.84, 5.4, light if k == 1 else tone, 0.5)
		"forge", "wings", "shell":
			for side in [-1.0, 1.0]:
				var a: float = side * (0.36 + 0.44 * fast)
				if what == "wings":
					for k in 4:
						var axis := Vector2.from_angle(-PI * 0.5 + side * (0.37 + 0.22 * float(k) + 0.48 * fast))
						var at := p + Vector2(side * 0.36 * r, 0.22 * r)
						var tip := at + axis * r * (1.18 - 0.14 * float(k))
						Brush.ribbon(c, at, tip, side * r * 0.14, 7.2 - float(k) * 0.8, core if k == 0 else col, life, 12, true)
				else:
					var rad := r * (0.62 + 0.42 * fast if what == "shell" else 1.32 - 0.54 * fast)
					var start: float = side * PI * 0.5 + a * 0.54
					Brush.sweep_crescent(c, p, rad, start - 1.32, start + 1.32, 13.5, ink, 0.5)
					Brush.sweep_crescent(c, p, rad, start - 1.28, start + 1.28, 8.6, tone, 0.5)
					Brush.sweep_crescent(c, p, rad + 3.0, start - 1.15, start + 1.15, 2.8, light, 0.5)
					if detail:
						Brush.fragment(c, "metal" if what == "forge" else "relic", p + Vector2.from_angle(start) * rad, a, r * 0.70, Color(1, 1, 1, life))
