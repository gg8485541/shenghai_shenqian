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

static func draw_trail(c,what:String,p:Vector2,ang:float,col:Color,t:float,wave:int):
	var dir:=Vector2.from_angle(ang)
	var n:=dir.orthogonal()
	var strength:=sin(PI*t)
	var tone:=Color(col,strength*0.78)
	match what:
		"fan","net","prism","pike","echo":
			for side in [-1.0,1.0]:
				var off:Vector2=n*side*(5.0+5.0*sin(PI*t))
				Brush.shard(c,p+off,p+off*1.7-dir*58,1.9,tone)
		"rain","flock","blast","bloom":
			Brush.fragment(c,"sparks",p-dir*30,ang+PI,54,tone)
		"gear","saw","cross","crescent","fang":
			var a:=ang+(1.0 if wave%2 else -1.0)*t*TAU
			Brush.rim(c,p,28,a,a+2.8,3.4,tone)
		_:
			Brush.shard(c,p,p-dir*70,2.5,tone)

# 每次只画一个短动作。环刃留空中心，防守动作沿角色外缘收束。
static func draw(c,what:String,p:Vector2,u:float,r:float,col:Color,alpha:float,angle:float,detail:bool):
	if what=="" or u>=0.91:return
	var life:float=(1.0-smoothstep(0.20,0.91,u))*alpha
	var fast:=1.0-pow(1.0-u,3)
	var ink:=Color(Brush.INK,life*0.91)
	var tone:=Color(col.lerp(Brush.LIGHT,0.13),life)
	var light:=Color(Brush.LIGHT,life)
	var gold:=Color(Brush.BRASS,life)
	var dir:=Vector2.from_angle(angle)
	var normal:=dir.orthogonal()
	match what:
		"saw","gear","rewind":
			var spin:=fast*(-1.8 if what=="rewind" else 2.4)
			var rad:=r*(1.18-fast*0.59 if what=="rewind" else 0.66+0.24*fast)
			var count:=9 if what=="saw" else 6
			for k in count:
				var a:=TAU*k/count+spin
				var v:=Vector2.from_angle(a)
				var at:=p+v*rad
				Brush.shard(c,at,at+v.rotated(1.02 if what=="saw" else -0.3)*r*0.32,4.6,ink)
				Brush.shard(c,at,at+v.rotated(1.02 if what=="saw" else -0.3)*r*0.30,2.6,light if k%2 else tone)
			for k in 3:
				var a:=TAU*k/3+spin
				Brush.rim(c,p,rad,a,a+1.93,5.7,ink)
				Brush.rim(c,p,rad,a,a+1.91,3.3,gold if what=="gear" else tone)
		"cross","crescent","fang":
			for side in [-1.0,1.0]:
				var axis:Vector2=Vector2.from_angle(angle+side*0.86)
				if what=="cross":
					var cut:=p+axis*r*(fast-0.6)
					Brush.shard(c,cut-axis*r,cut+axis*r,6.2,ink)
					Brush.shard(c,cut-axis*r,cut+axis*r,4.1,tone)
					Brush.shard(c,cut-axis*r*0.7,cut+axis*r,1.5,light)
				else:
					var arc:float=angle+PI*0.5*side+(1.2*fast if what=="crescent" else 0.0)
					var radius:=r*(1.2-0.64*fast if what=="fang" else 0.7+0.35*fast)
					Brush.rim(c,p,radius,arc-1.04,arc+1.04,8,ink)
					Brush.rim(c,p,radius,arc-1.04,arc+1.04,5,tone)
					Brush.rim(c,p,radius+2,arc-0.85,arc+1.04,1.7,light)
					if what=="fang":
						for k in [-1,0,1]:
							var tooth:=Vector2.from_angle(arc+k*0.51)
							Brush.shard(c,p+tooth*radius,p+tooth*(radius-r*0.39),3.1,light)
		"fan","pike","rain","spike":
			for k in [-1,0,1]:
				var axis:=dir.rotated(k*0.39 if what=="fan" else 0.0)
				if what=="rain":axis=Vector2(0.24,0.97)
				if what=="spike":axis=Vector2.UP.rotated(0.42*k)
				var off:=float(k)*r*(0.43 if what=="rain" else 0.23)
				var tip:=p+axis.orthogonal()*off+axis*r*(1.38*fast-0.2-absf(k)*0.22)
				var end:=tip-axis*r*(1.55 if what=="pike" else 1.13)
				Brush.shard(c,end,tip,5,ink)
				Brush.shard(c,end,tip,3.5,tone)
				Brush.shard(c,end.lerp(tip,0.32),tip,1.4,light)
				if detail and what=="spike":Brush.fragment(c,"ice" if col==Brush.PALETTE.frost else "metal",end.lerp(tip,0.36),axis.angle()+PI/2,r*0.68,Color(1,1,1,life))
		"lock","brand","prism":
			var rad:=r*(1.22-0.72*fast if what!="prism" else 0.49+0.6*fast)
			for k in 4:
				var a:=k*PI/2+(fast*1.1 if what=="prism" else 0.0)
				var v:=Vector2.from_angle(a)
				if what=="brand":
					Brush.shard(c,p+v*rad*0.3,p+v*rad*1.64,4.5,ink)
					Brush.shard(c,p+v*rad*0.3,p+v*rad*1.64,3.0,light)
				if what=="prism":
					Brush.shard(c,p+v*rad,p+v.rotated(PI*0.5)*rad,3.7,tone)
					Brush.shard(c,p+v*rad,p+v*rad*1.33,1.8,light)
				else:
					Brush.rim(c,p,rad,a-0.54,a+0.54,5.5,ink)
					Brush.rim(c,p,rad,a-0.54,a+0.54,2.8,tone)
					Brush.shard(c,p+v*rad*1.35,p+v*rad*0.8,2,light)
		"net","stitch":
			for k in 4:
				var a:=k*PI/4+fast*0.46
				if what=="net":
					var pos:=p+Vector2.from_angle(a)*r*(1.13-0.29*fast)
					# 电网沿边缘闭合，留出敌人脸部及读条。
					var next:=p+(pos-p).rotated(PI*0.52)
					var mid:=pos.lerp(next,0.54)+Vector2.from_angle(a+0.8)*r*0.14
					for side in [-1.0,1.0]:
						var elbow:Vector2=p+(mid-p)*side
						Brush.shard(c,p+(pos-p)*side,elbow,2.3,tone)
						Brush.shard(c,elbow,p+(next-p)*side,1.4,light)
					Brush.rim(c,p,r*0.79,a*2-0.44,a*2+0.83,2,tone)
				else:
					var v:=p+Vector2(0,r*(0.45*k-0.65))
					var d:=Vector2(r*(0.63-0.39*fast),r*0.19)
					Brush.shard(c,v-d,v+d,2.8,light)
					Brush.shard(c,v+Vector2(-d.x,d.y),v+Vector2(d.x,-d.y),2.2,tone)
		"fracture","blast":
			for k in (5 if detail else 3):
				var axis:=Vector2.from_angle(k*2.4+angle)
				if what=="fracture":axis.y*=0.41
				var tip:=p+axis*r*(0.54+fast)
				var elbow:=p.lerp(tip,0.56)+axis.orthogonal()*12
				Brush.shard(c,p,elbow,5.6,ink)
				Brush.shard(c,p,elbow,3.1,tone)
				Brush.shard(c,elbow,tip,2.1,light)
				if detail:Brush.fragment(c,"metal" if what=="fracture" else "sparks",tip,axis.angle(),r*0.56,Color(1,1,1,life))
		"drain","flock","bloom","cleanse":
			var inward:=what=="drain"
			for k in (6 if detail else 4):
				var axis:=Vector2.from_angle(k*2.4+fast*(1.5 if inward else -0.86))
				var rad:=r*(1.22-fast if inward else 0.41+fast*(0.6+0.14*(k%3)))
				var pos:=p+axis*rad
				if what=="cleanse":pos=p+Vector2(axis.x*r,(0.64-1.96*u)*r+axis.y*14)
				if what=="flock":pos.y+=r*0.2*sin(14*u+k)
				var tip:=Vector2.UP if what=="cleanse" else axis.rotated(-0.53)
				Brush.shard(c,pos-tip*13,pos+tip*10,4.5,ink)
				Brush.shard(c,pos-tip*12,pos+tip*9,2.9,light if k%2 else tone)
				if detail and k%2==0:
					var key:="spores" if what=="bloom" else ("relic" if what=="cleanse" else "sparks")
					Brush.fragment(c,key,pos,axis.angle(),r*0.63,Color(1,1,1,life*0.86))
		"echo","spring","reload":
			for k in 3:
				var phase:=clampf((u-0.085*k)*1.83,0.0,1.0)
				if phase<=0.0:continue
				var rad:=r*(0.30+0.81*phase)
				var pos:=p
				if what!="echo":
					pos+=Vector2(0,(0.47*k-0.54)*r)
					rad=r*(1.22-phase*0.53)
				var a:float=0.2 if what=="echo" else (-PI/2 if what=="spring" else PI/2)
				Brush.rim(c,pos,rad,a-0.81,a+0.81,6,ink)
				Brush.rim(c,pos,rad,a-0.81,a+0.81,3,light if k==1 else tone)
		"forge","wings","shell":
			for side in [-1.0,1.0]:
				var a:float=side*(0.36+0.44*fast)
				if what=="wings":
					for k in 4:
						var axis:=Vector2.from_angle(-PI/2+side*(0.37+0.22*k+0.48*fast))
						var at:=p+Vector2(side*0.36*r,0.22*r)
						var tip:=at+axis*r*(1.16-0.14*k)
						Brush.shard(c,at,tip,6.1,ink)
						Brush.shard(c,at,tip,3.7,light if k==0 else tone)
				else:
					var rad:=r*(0.61+0.42*fast if what=="shell" else 1.32-0.55*fast)
					var start:float=side*PI/2+a*0.54
					Brush.rim(c,p,rad,start-1.28,start+1.28,9.2,ink)
					Brush.rim(c,p,rad,start-1.28,start+1.28,5.6,tone)
					Brush.rim(c,p,rad+3,start-1.28,start+1.28,1.8,light)
					if detail:Brush.fragment(c,"metal" if what=="forge" else "relic",p+Vector2.from_angle(start)*rad,a,r*0.69,Color(1,1,1,life))
