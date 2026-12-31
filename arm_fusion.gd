extends RefCounted
const Ritual=preload("res://ritual_cast.gd")
# Presentation only. Slot age owns the limb, weapon age owns the attachment.
const DiverRig=preload("res://diver.gd")
const Parts=preload("res://part_vfx.gd")
static var piston_tex:Texture2D
const Art=preload("res://weapon_art.gd")
const Ribbon=preload("res://ribbon_draw.gd")
const Brush=preload("res://combat_brush.gd")
const Bone=preload("res://organ_draw.gd")
const MECHANICAL=[0,2,10,11,12,13,15,16,21,39,40,44]
const BIOLOGICAL=[1,17,18,20,22,38,41,42,43]
const VINE=[3,14,19]
const VINE_PIERCE=["lance","twin","hook"]
const AUGER_COLS:=48
const AUGER_ROWS:=14
const Catalog=preload("res://arm_mount_catalog.gd")
const CoupledVfx=preload("res://arm_fusion_vfx.gd")
const COUPLED=["bore","torch","press","carapace","volt","porcelain","optic","briar"]
const DIRECT_FORCE_STYLES:=["heavy_slam","reap_hook","lunge_thrust","twin_jab","tether_yank","maw_chomp","shield_ram","flame_channel","arc_chain","ritual_manifest"]
const INK_IDS:=["gun","cleaver","volley","venom","swords","aegis"]
static var _auger_idx:=PackedInt32Array()

static func mode(part:int)->String:
	if part in MECHANICAL:return "metal"
	if part in BIOLOGICAL:return "bio"
	if part in VINE:return "vine"
	return ""

static func force_style(id:String,family:String)->String:
	match id:
		"maul","evo_magma_axe":return "heavy_slam"
		"cleaver":return "heavy_cleave"
		"scythe":return "reap_hook"
		"lance":return "lunge_thrust"
		"twin":return "twin_jab"
		"hook":return "tether_yank"
		"evo_flesh_maw":return "maw_chomp"
		"ram":return "shield_ram"
		"disc":return "shield_throw"
		"tower","aegis","thorn","mirror","evo_superconduct_wall","evo_carapace_shield":return "shield_brace"
		"scatter":return "buckshot"
		"mortar":return "mortar_lob"
		"flamer":return "flame_channel"
		"coil","evo_jellyfish":return "arc_chain"
		"gun","rail","evo_ocular_rifle":return "ballistic"
	match family:
		"弓弩":return "bow_draw"
		"魔法":return "ritual_manifest"
		"飞剑":return "sword_orbit"
		"盾牌":return "shield_brace"
		"冷兵器":return "heavy_cleave"
	return "ballistic"

static func _force_kinematics(style:String,id:String,wt:float)->Dictionary:
	var wind:=0.
	var strike:=0.
	var hold:=0.
	var rebound:=0.
	var surge:=0.
	var bow_draw:=0.
	var shift:=Vector2.ZERO
	var rot:=0.
	var stretch:=0.
	var weight:=0.45
	if wt<0. or wt>0.72:
		return {"wind":0.,"strike":0.,"hold":0.,"rebound":0.,"active":0.,"surge":0.,"bow_draw":0.,
			"shift":Vector2.ZERO,"rot":0.,"stretch":0.,"weight":weight}
	match style:
		"heavy_slam":
			weight=1.0
			var hit_t:=0.26 if id=="maul" else 0.15
			var w_end:=hit_t-0.03
			wind=smoothstep(0.,w_end*.68,wt)*(1.-smoothstep(w_end*.78,hit_t,wt))
			strike=smoothstep(w_end*.62,hit_t,wt)*(1.-smoothstep(hit_t+.06,hit_t+.26,wt))
			hold=smoothstep(hit_t-.015,hit_t+.005,wt)*(1.-smoothstep(hit_t+.035,hit_t+.08,wt))
			rebound=sin(PI*clampf((wt-(hit_t+.08))/0.22,0.,1.))*(1. if wt>=hit_t+.08 and wt<=hit_t+.30 else 0.)
			surge=clampf((wt-w_end*.45)/(hit_t+.04-w_end*.45),0.,1.) if wt>=w_end*.45 and wt<=hit_t+.12 else 0.
			shift=Vector2(-16.*wind+42.*strike-12.*rebound,-24.*wind+12.*strike-6.*rebound)
			rot=-0.96*wind+1.06*strike-0.28*rebound
			stretch=0.14*strike-0.06*wind
		"heavy_cleave":
			weight=0.85
			wind=smoothstep(0.,0.08,wt)*(1.-smoothstep(0.09,0.145,wt))
			strike=smoothstep(0.085,0.155,wt)*(1.-smoothstep(0.21,0.40,wt))
			hold=smoothstep(0.14,0.16,wt)*(1.-smoothstep(0.185,0.23,wt))
			rebound=sin(PI*clampf((wt-0.22)/0.20,0.,1.))*(1. if wt>=0.22 and wt<=0.42 else 0.)
			surge=clampf((wt-0.04)/0.18,0.,1.) if wt>=0.04 and wt<=0.26 else 0.
			shift=Vector2(-14.*wind+36.*strike-9.*rebound,-10.*wind+4.*strike)
			rot=-0.82*wind+1.16*strike-0.22*rebound
			stretch=0.12*strike-0.05*wind
		"reap_hook":
			weight=0.78
			# Reach outward low, then snap sharply inward/upward to reap toward the diver.
			wind=smoothstep(0.,0.09,wt)*(1.-smoothstep(0.11,0.175,wt))
			strike=smoothstep(0.11,0.19,wt)*(1.-smoothstep(0.24,0.42,wt))
			rebound=sin(PI*clampf((wt-0.25)/0.18,0.,1.))*(1. if wt>=0.25 and wt<=0.43 else 0.)
			surge=clampf((wt-0.06)/0.20,0.,1.) if wt>=0.06 and wt<=0.30 else 0.
			shift=Vector2(28.*wind-18.*strike+6.*rebound,14.*wind-16.*strike)
			rot=0.52*wind-1.08*strike+0.20*rebound
			stretch=0.10*strike
		"lunge_thrust":
			weight=0.85
			wind=smoothstep(0.,0.095,wt)*(1.-smoothstep(0.11,0.17,wt))
			strike=smoothstep(0.105,0.185,wt)*(1.-smoothstep(0.24,0.43,wt))
			hold=smoothstep(0.17,0.19,wt)*(1.-smoothstep(0.215,0.26,wt))
			rebound=sin(PI*clampf((wt-0.24)/0.18,0.,1.))*(1. if wt>=0.24 and wt<=0.42 else 0.)
			surge=clampf((wt-0.06)/0.19,0.,1.) if wt>=0.06 and wt<=0.28 else 0.
			shift=Vector2(-18.*wind+50.*strike-8.*rebound,-3.*strike)
			rot=-0.12*wind+0.06*strike
			stretch=0.16*strike-0.06*wind
		"twin_jab":
			weight=0.65
			var s0:=smoothstep(0.03,0.11,wt)*(1.-smoothstep(0.13,0.23,wt))
			var s1:=smoothstep(0.16,0.25,wt)*(1.-smoothstep(0.27,0.39,wt))
			wind=smoothstep(0.,0.04,wt)*(1.-smoothstep(0.04,0.10,wt))
			strike=maxf(s0,s1)
			rebound=sin(PI*clampf((wt-0.30)/0.14,0.,1.))*(1. if wt>=0.30 and wt<=0.44 else 0.)
			surge=clampf(wt/0.28,0.,1.) if wt<=0.32 else 0.
			shift=Vector2(-10.*wind+34.*s0+38.*s1-6.*rebound,-10.*s0+10.*s1)
			rot=-0.18*s0+0.20*s1-0.08*wind
			stretch=0.10*strike
		"tether_yank":
			weight=0.78
			wind=smoothstep(0.,0.07,wt)*(1.-smoothstep(0.08,0.14,wt))
			var cast_ext:=smoothstep(0.06,0.18,wt)*(1.-smoothstep(0.24,0.34,wt))
			var yank:=smoothstep(0.27,0.35,wt)*(1.-smoothstep(0.39,0.54,wt))
			strike=maxf(cast_ext*0.75,yank)
			rebound=sin(PI*clampf((wt-0.40)/0.16,0.,1.))*(1. if wt>=0.40 and wt<=0.56 else 0.)
			surge=clampf((wt-0.22)/0.18,0.,1.) if wt>=0.22 and wt<=0.44 else 0.
			shift=Vector2(-12.*wind+26.*cast_ext-24.*yank,-6.*wind-10.*yank)
			rot=-0.42*wind+0.34*cast_ext-0.36*yank
			stretch=0.12*yank
		"maw_chomp":
			weight=0.82
			wind=smoothstep(0.,0.075,wt)*(1.-smoothstep(0.09,0.15,wt))
			strike=smoothstep(0.085,0.165,wt)*(1.-smoothstep(0.22,0.40,wt))
			rebound=sin(PI*clampf((wt-0.24)/0.18,0.,1.))*(1. if wt>=0.24 and wt<=0.42 else 0.)
			surge=clampf((wt-0.04)/0.18,0.,1.) if wt>=0.04 and wt<=0.28 else 0.
			shift=Vector2(-14.*wind+38.*strike-10.*rebound,-8.*wind+6.*strike)
			rot=-0.38*wind+0.32*strike+0.18*sin(wt*44.)*strike
			stretch=0.16*strike-0.05*wind
		"shield_ram":
			weight=0.80
			wind=smoothstep(0.,0.06,wt)*(1.-smoothstep(0.07,0.13,wt))
			strike=smoothstep(0.065,0.15,wt)*(1.-smoothstep(0.20,0.38,wt))
			rebound=sin(PI*clampf((wt-0.22)/0.18,0.,1.))*(1. if wt>=0.22 and wt<=0.40 else 0.)
			surge=clampf((wt-0.03)/0.18,0.,1.) if wt>=0.03 and wt<=0.26 else 0.
			shift=Vector2(-10.*wind+40.*strike-8.*rebound,4.*wind-4.*strike)
			rot=-0.14*wind+0.22*strike
			stretch=0.08*strike
		"shield_brace":
			weight=0.55
			strike=smoothstep(0.,0.09,wt)*(1.-smoothstep(0.24,0.48,wt))
			shift=Vector2(14.*strike,6.*strike)
			rot=0.08*strike
		"shield_throw":
			weight=0.60
			wind=smoothstep(0.,0.06,wt)*(1.-smoothstep(0.07,0.13,wt))
			strike=smoothstep(0.06,0.14,wt)*(1.-smoothstep(0.18,0.34,wt))
			shift=Vector2(-10.*wind+24.*strike,-6.*strike)
			rot=-0.45*wind+0.68*strike
		"mortar_lob":
			weight=0.72
			wind=smoothstep(0.,0.10,wt)*(1.-smoothstep(0.14,0.22,wt))
			strike=smoothstep(0.12,0.18,wt)*(1.-smoothstep(0.22,0.40,wt))
			rebound=sin(PI*clampf((wt-0.20)/0.22,0.,1.))*(1. if wt>=0.20 and wt<=0.42 else 0.)
			shift=Vector2(-14.*strike+4.*rebound,-6.*wind+12.*strike)
			rot=-0.78*maxf(wind,strike*0.85)-0.16*strike
		"buckshot":
			weight=0.75
			strike=smoothstep(0.,0.04,wt)*(1.-smoothstep(0.06,0.26,wt))
			rebound=sin(PI*clampf((wt-0.08)/0.22,0.,1.))*(1. if wt>=0.08 and wt<=0.30 else 0.)
			shift=Vector2(-20.*strike+6.*rebound,-8.*strike)
			rot=-0.42*strike+0.10*rebound
		"flame_channel":
			weight=0.60
			strike=smoothstep(0.03,0.10,wt)*(1.-smoothstep(0.26,0.40,wt))
			shift=Vector2(12.*strike+sin(wt*62.)*2.2*strike,cos(wt*51.)*1.6*strike)
			rot=0.04*strike
		"arc_chain":
			weight=0.55
			wind=smoothstep(0.,0.07,wt)*(1.-smoothstep(0.08,0.14,wt))
			strike=smoothstep(0.08,0.16,wt)*(1.-smoothstep(0.22,0.38,wt))
			shift=Vector2(sin(wt*75.)*2.5*wind+10.*strike,0.)
			rot=-0.08*strike
		"bow_draw":
			weight=0.62
			bow_draw=smoothstep(0.,0.11,wt)*(1.-smoothstep(0.13,0.20,wt))
			wind=bow_draw
			strike=smoothstep(0.12,0.17,wt)*(1.-smoothstep(0.22,0.38,wt))
			var twang:=(sin((wt-0.14)*52.)*exp(-(wt-0.14)*11.)) if wt>=0.14 and wt<=0.42 else 0.
			rebound=absf(twang)*0.5
			shift=Vector2(-14.*bow_draw+10.*strike+twang*3.5,0.)
			rot=-0.16*bow_draw+0.08*strike+twang*0.05
		"ritual_manifest":
			weight=0.50
			wind=smoothstep(0.,0.14,wt)*(1.-smoothstep(0.22,0.34,wt))
			strike=smoothstep(0.16,0.28,wt)*(1.-smoothstep(0.36,0.56,wt))
			surge=clampf(wt/0.30,0.,1.) if wt<=0.34 else 0.
			shift=Vector2(6.*strike,-16.*maxf(wind,strike*0.85))
			rot=-0.30*maxf(wind,strike*0.8)
		"sword_orbit":
			weight=0.45
			wind=smoothstep(0.,0.08,wt)*(1.-smoothstep(0.10,0.18,wt))
			strike=smoothstep(0.10,0.20,wt)*(1.-smoothstep(0.28,0.44,wt))
			shift=Vector2(-8.*wind+18.*strike,-12.*strike)
			rot=-0.36*wind+0.44*strike
		_:
			weight=0.52
			strike=smoothstep(0.,0.03,wt)*(1.-smoothstep(0.05,0.20,wt))
			shift=Vector2(-12.*strike,0.)
			rot=-0.14*strike
	var act:=clampf(maxf(maxf(wind,strike),maxf(hold,rebound*0.6)),0.,1.)
	return {"wind":wind,"strike":strike,"hold":hold,"rebound":rebound,"active":act,"surge":surge,
		"bow_draw":bow_draw,"shift":shift,"rot":rot,"stretch":stretch,"weight":weight}

# Visual release ticks only. Circuit still owns all impact deadlines.
const Bows=preload("res://bow_effects.gd")
const RANGED_RELEASE={"markbow":14,"viper":8,"volley":10,"leech":12,"evo_bonewing_bow":10,"evo_rail_crossbow":16,"scatter":4,"mortar":16,"harpoon":14,"evo_ocular_rifle":4}
const RANGED_INTERVAL={"volley":4,"evo_bonewing_bow":14,"scatter":2,"mortar":24,"harpoon":0,"evo_ocular_rifle":9}

static func release_tick(id:String,index:int)->int:
	return RANGED_RELEASE[id]+int(RANGED_INTERVAL.get(id,0))*index

static func ranged_lift(id:String,index:int,from:Vector2,to:Vector2)->float:
	match id:
		"mortar":return -clampf(minf(from.y,to.y)-188.,34.,152.)
		"scatter":return [-32.,0.,32.][posmod(index,3)]
		"harpoon":return -16.
		"markbow":return -24.
		"leech":return -32.
		"volley":return [-65.,-22.,28.][posmod(index,3)]
		"evo_bonewing_bow":return -44. if index%2==0 else 32.
	return 0.

static func ranged_pose(f:Dictionary):
	if not RANGED_RELEASE.has(f.id):return
	var w:float=f.elapsed*.01
	var first:float=release_tick(f.id,0)*.01
	var last:=first
	if f.id in ["scatter","evo_ocular_rifle"]:last=release_tick(f.id,2)*.01
	var bow:=Bows.COLORS.has(f.id)
	if bow:
		f.release=release_tick(f.id,0)
		f.spacing=int(RANGED_INTERVAL.get(f.id,0))
		last=release_tick(f.id,maxi(0,f.shots-1))*.01
	var ready:=smoothstep(0.,first,w)*(1.-smoothstep(last+.065,last+.25,w))
	var recoil:=0.
	for j in (f.shots if bow else (3 if f.id=="evo_ocular_rifle" else 1)):
		var dt:float=w-.01*release_tick(f.id,j)
		recoil=maxf(recoil,smoothstep(0.,.022,dt)*(1.-smoothstep(.022,.09,dt)))
	var side:bool=f.slot==1
	var offset:=Vector2(46.,-50.)
	match f.id:
		"mortar":
			offset=Vector2(28.,-70.)
			if f.part==10:offset+=Vector2(42.,-11.)*f.stroke
		"harpoon":
			offset=Vector2(104.,22.) if side else Vector2(58.,-55.)
			f.bow_draw=f.kin.bow_draw
			offset.x-=14.*f.bow_draw
		"evo_ocular_rifle":
			offset=Vector2(52.,-55.)
			if f.part==38:offset.x+=22.
	if side and f.id!="harpoon":offset.y=48.
	if f.slot==4:offset=Vector2(22.,-42.)
	if bow:
		var draw:=0.
		for j in f.shots:
			var left:float=release_tick(f.id,j)-f.elapsed
			draw=maxf(draw,(1.-smoothstep(0.,minf(f.release,11.),left))*smoothstep(-3.,0.,left))
		f.bow_draw=draw
		if f.slot==0:offset=Vector2(88.,-67.)
		elif side:offset=Vector2(110.,24.)
		else:offset=Vector2(48.,-36.)
		offset.x-=18.*draw
		f.length*=1.+ready*(.23 if f.slot!=4 else .08)
	var strength:=16. if f.id in ["scatter","mortar"] else 9.
	f.offset=f.offset.lerp(offset,ready)+Vector2(-strength,3.)*recoil
	f.scale=lerpf(f.scale,1.,ready)
	f.length*=1.+.26*ready
	f.ready_aim=ready
	f.recoil=recoil

static func aim_ranged(f:Dictionary,p:Vector2,dims:Vector2):
	if not f.has("ready_aim"):return
	var a:float=p.angle_to_point(f.target)
	var muzzle:Vector2=(f.binding.tip-f.grip)*dims*f.scale
	# Solve the initial tangent from the muzzle, not from the wrist.
	for j in 3:
		var start:=p+muzzle.rotated(a)
		var lift:=ranged_lift(f.id,f.get("aim_index",1),start,f.target)
		a=(f.target-start+Vector2(0,4.*lift)).angle()
	f.angle=lerp_angle(f.angle,a,f.ready_aim)-f.recoil*(.17 if f.id=="scatter" else .065)

static func handles_flight(held:Dictionary,m:Dictionary)->bool:
	if held.is_empty() or m.has("evolution") or m.has("mastery"):return false
	var wid:=str(m.get("weapon",""))
	if wid!=str(held.get("id","")):return false
	if held.get("coupled",false):
		return int(m.get("index",0))<(2 if wid=="repeater" else 1)
	if held.has("action"):return false
	if wid in INK_IDS or Ritual.applies(m):return false
	var style:=str(held.get("force_style",""))
	if style not in DIRECT_FORCE_STYLES:return false
	var max_idx:=2 if wid in ["twin","evo_jellyfish"] else 1
	return int(m.get("index",0))<max_idx

static func _ensure_auger_idx()->PackedInt32Array:
	if _auger_idx.is_empty():
		for i in range(1,AUGER_COLS+1):
			for j in range(1,AUGER_ROWS+1):
				var k:=i*(AUGER_ROWS+1)+j
				var prev:=k-AUGER_ROWS-1
				_auger_idx.append_array(PackedInt32Array([prev-1,prev,k-1,k-1,prev,k]))
	return _auger_idx

static func profile(slot:int,part:int,id:String,family:String,age:float,elapsed:int,rig:bool=true,disabled:String="")->Dictionary:
	var binding:=Catalog.resolve(slot,part,id,rig,disabled)
	if binding.is_empty():return {}
	var system:=mode(part)
	var side:=slot==1
	var back:=slot==4
	var life:=.44 if side else .48
	var active:=smoothstep(0.,.075,age)*(1.-smoothstep(.22,life,age))
	var stroke:=smoothstep(.045,.145,age)*(1.-smoothstep(.19,.37,age))
	var wt:=elapsed*.01
	var fstyle:=force_style(id,family)
	var kin:=_force_kinematics(fstyle,id,wt)
	var punch:=smoothstep(0.,.11,wt)*(1.-smoothstep(.14,.36,wt))
	var kick:=0.
	for j in (3 if id=="gun" else 1):
		var t:=wt-.09*j
		kick=maxf(kick,smoothstep(0.,.024,t)*(1.-smoothstep(.024,.087,t)))
	var rotor:bool=binding.visual=="rotor"
	var split:=smoothstep(0.,.095,age)*(1.-smoothstep(.51,.64,age))
	var phase:=TAU*4.*smoothstep(.055,.57,age)
	var thrown:=id=="disc" and elapsed>=Ritual.THROW and elapsed<82
	var length:=88. if family=="冷兵器" else 78.
	var offset:=Vector2(14.,-31.) if not side else Vector2(26.,16.)
	var turn:=-.12 if not side else .11
	var stow:=0.
	var scale:=1.
	var tuck:=0.
	var aim:=0.
	var pierce:=system=="vine" and id in VINE_PIERCE
	var launch:=0.
	var pull:=0.
	var tension:=0.
	var beat:=-1.
	var cover:=0.
	var growth:=0.
	var flare:=0.
	var independent:=punch*(1.-active)
	var kin_mul:=1.-active
	if system=="bio":
		tuck=smoothstep(0.,.075,age)*(1.-smoothstep(.24,life,age))
		aim=clampf(punch*(1.-tuck),0.,1.)
		stow=tuck
		independent=punch*(1.-tuck)
		kin_mul=1.-tuck
		scale=lerpf(1.,.84,tuck)
		if back:
			offset=Vector2(8.+aim*12.-tuck*18.-kick*8.,-16.+tuck*6.)
		elif side:
			offset=Vector2(14.+aim*14.-tuck*26.-kick*9.,14.+tuck*6.)
		else:
			offset=Vector2(-10.+aim*18.-tuck*34.-kick*10.,-24.-aim*8.+tuck*10.)
		if family=="盾牌":length=61.
		offset+=kin.shift*kin_mul
		turn+=-.12*tuck+kin.rot*kin_mul+.18*tuck
		if family in ["热武器","弓弩"]:turn-=(.16 if family=="热武器" else .10)*kick*kin_mul
	elif system=="vine":
		tension=smoothstep(0.,.075,age)*(1.-smoothstep(.11,.21,age))
		pull=smoothstep(.24,.44,age)*(1.-smoothstep(.46,.66,age))
		beat=clampf((age-.07)/.30,0.,1.) if (age>=.07 and age<=.42) else -1.
		if pierce:
			launch=smoothstep(.045,.17,age)*(1.-smoothstep(.30,.54,age))
		elif binding.visual=="auger":
			cover=smoothstep(0.,.10,age)*(1.-smoothstep(.48,.66,age))
			growth=smoothstep(.09,.15,age)*(1.-smoothstep(.39,.50,age))
			flare=smoothstep(.10,.18,age)*(1.-smoothstep(.34,.46,age))
			launch=smoothstep(.085,.20,age)*(1.-smoothstep(.32,.56,age))
			stow=cover
		else:
			stow=active
			scale=1.-.16*stow
		kin_mul=1.-maxf(launch,cover)
		independent=punch*kin_mul
		offset=Vector2(14.,-18.) if back else (Vector2(24.,12.) if side else Vector2(24.,-10.))
		turn=-.14 if not side else .06
		if family=="盾牌":length=61.
		offset+=kin.shift*kin_mul
		turn+=kin.rot*kin_mul
		if family in ["热武器","弓弩"]:
			turn-=(.12 if family=="热武器" else .08)*kick*kin_mul
			offset.x-=(8. if family=="热武器" else 5.)*kick*kin_mul
	else:
		var guard:=part in [2,21]
		if guard:offset=Vector2(40.,15.)
		if back:offset=Vector2(6.,-21.)
		if family=="盾牌":
			length=61.
			if guard:offset=Vector2(3.+5.*punch,0.)
		# A skill owns the pivot during contact. A coincident shot may still kick
		# on the rail, but a second full swing cannot fight the joint.
		offset+=kin.shift*kin_mul
		turn+=kin.rot*kin_mul
		if family=="冷兵器":
			if id in ["lance","hook"]:offset.x+=13.*stroke
			else:turn-=.22*active
		elif family in ["热武器","弓弩"]:
			turn-=(.12 if family=="热武器" else .085)*kick*kin_mul
			offset.x-=(10. if family=="热武器" else 5.)*kick*kin_mul
		if part in [11,15]:offset.x+=stroke*29.
		if part==0 and not rotor:offset.y-=11.+19.*stroke
		if part in [10,39]:offset.y-=10.*stroke
		if part in [12,13,16,44]:offset.x-=stroke*12.
	if back:length*=.81
	if binding.socket=="levitate":
		offset=Vector2(8.,-68.) if not side else Vector2(34.,46.)
		offset.y-=punch*11.
		turn=-.12+.18*punch
		scale=1.
		stow=0.
	elif binding.socket=="grip":
		offset+=Vector2(12.,10.+9.*tuck)
	elif system=="vine" and not pierce and binding.visual!="auger":
		offset+=Vector2(-14.,12.)*stow
	# Keep the receiver outside the organ silhouette. Solve before the muzzle,
	# so the weapon sprite, fingers, flight origin and clamp use one transform.
	if binding.socket!="levitate" and binding.visual=="":
		var pad:=18. if family=="盾牌" else (10. if family=="弓弩" or id in ["maul","scythe","evo_magma_axe"] else 0.)
		if back:
			offset.y=minf(offset.y,-38.-pad*.65)
			offset.x+=12.
		elif side:
			match part:
				2,21:
					offset=Vector2(57.+punch*7.-kick*4.,30.+pad*.5)
					if family=="盾牌":offset=Vector2(72.+punch*6.,46.)
				3,19:
					offset+=Vector2(9.+8.*stow,27.+pad)
					if part==3:
						offset.y+=7.-7.*stow
						offset.x+=6.+7.*stow
						turn-=.22*stow
				22,18:
					offset+=Vector2(16.+18.*tuck,36.+pad)
				40,44:
					offset.y+=28.+pad
				20,41,42,43:
					offset+=Vector2(11.+17.*tuck,18.+pad)
		else:
			var drive:=DiverRig._attack_curve_static(age,.48).y
			match part:
				10:
					# Track the steep upward rotation of the saw on the power stroke.
					offset=Vector2(offset.x,-36.-pad).rotated(-.93*drive)
					turn-=(.75 if family=="冷兵器" else .94)*drive
				1:
					var lift:=maxf(drive,tuck*.72)
					offset=Vector2(12.-9.*tuck,-39.-pad).rotated(-1.23*lift)
					turn-=1.24*lift
				12,13:
					offset.y-=18.+pad+12.*drive
					turn-=.23*drive
				14:
					offset+=Vector2(-16.*drive,-32.-pad-10.*stow)
					turn-=.73*drive
				17:
					offset=Vector2(21.-10.*tuck,28.+pad)
					turn+=.16
				39:
					offset.y-=28.+pad
					turn-=.12
				38:
					offset+=Vector2(6.+16.*tuck,-20.-pad)
				_:
					offset.y-=pad
	# The shoulder follows the organ. Restore only the missing local wrist travel.
	var body_mul:=kin_mul
	if binding.visual=="" and family=="冷兵器" and not pierce and binding.socket!="levitate":
		var swing:=clampf(kin.wind+kin.strike+.42*kin.rebound,0.,1.)
		turn+=kin.rot*(1.-kin_mul)
		offset+=kin.shift*(1.-kin_mul)
		kin_mul=1.
		if fstyle=="heavy_slam":
			var down:float=kin.strike
			var ext:=Vector2(44.+kin.shift.x+26.*down,-52.+kin.shift.y)
			if part==10:ext.x+=30.*down
			offset=offset.lerp(ext,swing)
			turn=lerpf(turn,-.18+kin.rot,swing)
			length*=1.+.34*swing
		elif fstyle=="reap_hook":
			var reach:=Vector2(101.+kin.shift.x,22.+kin.shift.y-14.*kin.wind)
			if not side:reach.y-=56.
			offset=offset.lerp(reach,swing)
			turn=lerpf(turn,.06+kin.rot-.22*kin.wind,swing)
			length*=1.+.35*swing
		scale=lerpf(scale,1.,swing)
	if id=="sun":
		var gather:=smoothstep(0.,.10,wt)*(1.-smoothstep(.11,.17,wt))
		var press:=smoothstep(.09,.16,wt)*(1.-smoothstep(.20,.38,wt))
		offset+=Vector2(-14.*gather+46.*press,-18.*gather-14.*press)
		turn+=.18*press-.23*gather
	elif id=="disc":
		offset+=Vector2(-18.,-16.)*kin.wind+Vector2(42.,-12.)*kin.strike
	var grip:Vector2=binding.grip
	return {"part":part,"slot":slot,"id":id,"system":system,"family":family,"age":age,
		"elapsed":elapsed,"active":active,"stroke":stroke,"kick":kick,"swing":independent,
		"rotor":rotor,"phase":phase,"split":split,"thrown":thrown,"grip":grip,"binding":binding,
		"offset":offset,"angle":turn,"length":length,"stow":stow,"scale":scale,
		"tuck":tuck,"aim":aim,"pierce":pierce,"launch":launch,"pull":pull,
		"tension":tension,"beat":beat,"cover":cover,"growth":growth,"flare":flare,
		"force_style":fstyle,"kin":kin,"wep_wind":kin.wind*kin_mul,"wep_drive":kin.strike*kin_mul,
		"wep_recoil":kin.rebound*kin_mul,"wep_weight":kin.weight,"bow_draw":kin.bow_draw*kin_mul,
		"body_mul":body_mul,"role":"primary","visual_weight":1.,"vfx_gain":1.,"depth_order":1,"hierarchy_fan":Vector2.ZERO,
		"time":0.,"target":Vector2(1050.,440.),"mild":false}

static func prepare(room,pose:Dictionary,weapons)->Dictionary:
	var frames:={}
	var target:=Vector2(1050.,440.)
	var rear_target:=target
	if room.d!=null and room.d.targets.size()>0:
		var vi:int=room.d.victim()
		if vi>=0 and vi<room.d.targets.size():target=room.point(vi)
		var ri:int=room.d.rear()
		if ri>=0 and ri<room.d.targets.size():rear_target=room.point(ri)
	for slot in [0,1,4]:
		var part:int=room.parts[slot]
		var fx:Dictionary=room.d.effects.get(slot,{})
		var id:=str(fx.get("weapon",""))
		if id=="" or not weapons.valid(id,slot,room.d.Registry.slot_of(part)):continue
		if slot==4 and room.parts[2]!=32:continue
		if slot==0 and pose.arm_detached:continue
		if room.d.locked_slots.get(slot,false):continue
		if mode(part)=="":continue
		var age:float=pose["slot"+str(slot)+"_age"]
		var cast_tick:int=room.events.get("arm_cast_tick"+str(slot),-1)
		if cast_tick>=0:age=(room.d.clock-cast_tick)*.01
		var elapsed:int=room.d.clock-room.events.get("weapon_start"+str(slot),-1000)
		var f:=profile(slot,part,id,weapons.family_of(id),age,elapsed,pose.has("hunter"),str(fx.get("visual_off","")))
		if f.is_empty():continue
		f.time=float(room.time)
		f.cast_time=cast_tick
		f.target=rear_target if id in ["repeater","rail","hook","frost"] else target
		f.mild=bool(pose.get("mild_gore",false))
		if pose.has("install"):
			f.scale*=smoothstep(.52,.86,pose.install.progress[slot])
		var lock:Dictionary=room.events.get("fusion_target"+str(slot),{})
		f.confirmed=lock.get("hit",false)
		if not lock.is_empty() and elapsed>=0 and elapsed<85:
			if not lock.get("hit",false):
				# Mirror Circuit.impacts while the primary shot is in flight.
				var index:int=lock.index if room.d.active(lock.index) else room.d.victim()
				if room.d.active(index):lock.point=room.point(index)
			f.target=lock.point
		if part==0 and slot==0:
			# Match the actuator and its chuck to the same stroke. Limit travel
			# to the processed character viewport, including crawler zoom.
			pose.thrust=f.stroke
			pose.extension=495. if pose.skeleton=="crawler" else 610.
			pose.chuck_angle=lerpf(-.19,-.034,f.stroke)
		f.coupled=f.binding.visual in COUPLED and (not pose.has("install") or pose.install.progress[slot]>=.86)
		if f.coupled:
			var w:=elapsed*.01
			var drive:=maxf(f.stroke,smoothstep(.06,.16,w)*(1.-smoothstep(.2,.4,w)))
			f.drive=drive
			if f.binding.visual=="porcelain":
				f.ward_active=room.d.porcelain_ward()>0.
				var since:int=room.d.clock-room.d.porcelain_hit_tick
				f.block_flash=1.-smoothstep(0.,36.,since) if since>=0 else 0.
			f.guard_live=room.d!=null and room.d.thorn_guards.has(slot)
			f.counter=bool(room.events.get("weapon_counter"+str(slot),false))
			if f.binding.visual=="bore":
				pose.bore=true
				pose.thrust=drive
				f.app=fx.get("appearance",{})
			elif f.binding.visual=="torch":pose.torch=true
			elif f.binding.visual=="porcelain":pose.porcelain=true
			elif f.binding.visual=="optic":pose.optic=true
		if id=="gun" and not f.get("coupled",false):
			# Use the most recent real nail, including the delayed rear payload.
			for j in range(room.d.flights.size()-1,-1,-1):
				var row=room.d.flights[j]
				if row[2]!=slot or row.size()<5 or not row[4] is Dictionary:continue
				var nail:Dictionary=row[4]
				if nail.get("weapon","")!="gun" or not nail.has("mastery") or nail.has("evolution"):continue
				var dt:int=room.d.clock-nail.start
				if dt<0:continue
				if room.d.active(row[1]):f.target=room.point(row[1])
				f.ready_aim=1.-smoothstep(10.,22.,dt)
				f.recoil=smoothstep(0.,2.,dt)*(1.-smoothstep(2.,8.,dt))
				f.offset+=Vector2(22.-(17. if nail.mastery.branch=="b" else 9.)*f.recoil,-15.)*f.ready_aim
				break
		if RANGED_RELEASE.has(id):
			f.shots=0
			for flight in room.d.flights:
				if flight[2]!=slot or not (flight[4] is Dictionary):continue
				var shot:Dictionary=flight[4]
				if shot.get("weapon","")!=id or shot.has("evolution") or shot.has("mastery"):continue
				if f.shots==0 and not Bows.COLORS.has(id):
					if room.d.active(flight[1]):f.target=room.point(flight[1])
					break
				if f.shots==0 or elapsed>=release_tick(id,shot.index):
					f.aim_index=int(shot.index)
					if room.d.active(flight[1]):f.target=room.point(flight[1])
				f.shots=maxi(f.shots,int(shot.index)+1)
			if Bows.COLORS.has(id):
				# Keep the observed count through recovery after the last flight expires.
				lock.bow_count=maxi(int(lock.get("bow_count",0)),f.shots)
				f.shots=maxi(1,lock.bow_count)
			ranged_pose(f)
		frames[slot]=f
	_assign_hierarchy(frames,pose)
	if frames.has(1) and frames[1].id=="harpoon" and frames.has(0):
		frames[1].offset.y+=34.*frames[1].ready_aim
	return frames

static func _assign_hierarchy(frames:Dictionary,pose:Dictionary):
	if frames.is_empty():return
	var active_list:Array=[]
	var heavy_styles:=["heavy_slam","heavy_cleave","lunge_thrust","reap_hook","maw_chomp","shield_ram"]
	for slot in [0,1,4]:
		if not frames.has(slot):continue
		var f:Dictionary=frames[slot]
		var w_act:float=float(f.kin.active)
		var o_act:float=maxf(float(f.active),maxf(float(f.launch),float(f.split) if f.rotor else 0.))
		var act:=maxf(w_act,o_act)
		var score:=act*100.
		if act>0.08:
			if f.binding.visual!="":score+=28.
			if str(f.force_style) in heavy_styles:score+=22.
			elif str(f.force_style)!="shield_brace":score+=12.
			else:score+=4.
		score+=6. if slot==0 else (3. if slot==1 else 0.)
		if act>0.08:
			active_list.append({"slot":slot,"score":score})
	active_list.sort_custom(func(a,b):return a.score>b.score)
	var rank_map:Dictionary={}
	for i in active_list.size():
		rank_map[active_list[i].slot]=i
	var any_active:=not active_list.is_empty()
	for slot in frames:
		var f:Dictionary=frames[slot]
		if rank_map.has(slot):
			var rk:int=rank_map[slot]
			if rk==0:
				f.role="primary"
				f.visual_weight=1.0
				f.vfx_gain=1.0
				f.depth_order=2
				f.hierarchy_fan=Vector2.ZERO
			elif rk==1:
				f.role="secondary"
				f.visual_weight=0.78
				f.vfx_gain=0.46
				f.depth_order=1
				f.hierarchy_fan=Vector2(-10.,22. if slot==1 else -24.)
			else:
				f.role="support"
				f.visual_weight=0.62
				f.vfx_gain=0.32
				f.depth_order=0
				f.hierarchy_fan=Vector2(-16.,-34.)
		else:
			f.role="idle"
			f.visual_weight=0.85 if any_active else 1.0
			f.vfx_gain=0.55 if any_active else 1.0
			f.depth_order=0 if slot==4 else 1
			f.hierarchy_fan=Vector2.ZERO
	if not active_list.is_empty():
		var primary_slot:int=active_list[0].slot
		var pf:Dictionary=frames[primary_slot]
		if primary_slot in [0,1] and pf.binding.visual!="mantis":
			pose.wep_wind=float(pf.kin.wind)*pf.body_mul
			pose.wep_drive=float(pf.kin.strike)*pf.body_mul
			pose.wep_recoil=float(pf.kin.rebound)*pf.body_mul
			pose.wep_heavy=float(pf.wep_weight) if str(pf.force_style) in heavy_styles else 0.0

static func image_frame(f:Dictionary,p:Vector2)->Transform2D:
	var a:float=f.angle
	return Transform2D(a,Vector2.ONE*maxf(.001,f.scale),0.,p)

static func dimensions(f:Dictionary)->Vector2:
	var tex:=Art.texture(f.id)
	if not tex:return Vector2.ONE
	var size:=tex.get_size()
	return size*(f.length/maxf(size.x,size.y))

# The bow atlas includes a loaded tip. Retract it from the rail during flight.
static func rail_fraction(f:Dictionary)->float:
	if Bows.CUT.has(f.id) and f.has("release") and f.elapsed>=f.release:
		var reload_at:float=f.release+f.spacing*(f.shots-1)+19.
		return lerpf(Bows.CUT[f.id],1.,smoothstep(reload_at,reload_at+14.,f.elapsed))
	if f.id!="harpoon" or f.elapsed<release_tick("harpoon",0):return 1.
	return lerpf(.815,1.,smoothstep(36.,50.,float(f.elapsed)))

# The three crow points share one atlas. Only retract the fired row.
# Preserve both metal runners when the rail's central charge is discharged.
static func draw_loaded_rows(c,f:Dictionary,tex:Texture2D,dims:Vector2,tint:Color,clip:=0.,pull:=0.)->bool:
	if not f.has("release") or f.elapsed<f.release or f.id not in ["volley","evo_rail_crossbow"]:return false
	var crow:bool=f.id=="volley"
	var edges:=[0.,.465,.535,1.] if crow else [0.,.39,.61,1.]
	var reload_at:float=f.release+f.spacing*(f.shots-1)+19.
	var reload:=smoothstep(reload_at,reload_at+14.,f.elapsed)
	for j in 3:
		var end:=1.
		if crow and j<f.shots and f.elapsed>=f.release+f.spacing*j:end=lerpf(.80,1.,reload)
		if not crow and j==1:end=lerpf(.55,1.,reload)
		if end<=clip:continue
		var uv:=Vector2(clip,edges[j])
		var span:=Vector2(end-clip,edges[j+1]-edges[j])
		var dst:=Rect2((uv-f.grip)*dims-Vector2(pull,0.),span*dims)
		c.draw_texture_rect_region(tex,dst,Rect2(uv*tex.get_size(),span*tex.get_size()),tint)
	return true

static func draw_sprite(c,f:Dictionary,xf:Transform2D,dims:Vector2,tint:=Color.WHITE):
	var tex:=Art.texture(f.id)
	if tex:
		c.draw_set_transform_matrix(xf)
		if draw_loaded_rows(c,f,tex,dims,tint):
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			return
		var fraction:=rail_fraction(f)
		if fraction<1.:
			var cut:=Vector2(fraction,1.)
			c.draw_texture_rect_region(tex,Rect2(-f.grip*dims,dims*cut),Rect2(Vector2.ZERO,tex.get_size()*cut),tint)
		else:
			c.draw_texture_rect(tex,Rect2(-f.grip*dims,dims),false,tint)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_clipped_sprite(c,f:Dictionary,xf:Transform2D,dims:Vector2,cover:float,pull_in:float,tint:=Color.WHITE):
	var clip_frac:=clampf(cover*1.08,0.,1.)
	if clip_frac>=.99:return
	var tex:=Art.texture(f.id)
	if tex==null:return
	var ts:=tex.get_size()
	var visible:=rail_fraction(f)-clip_frac
	if visible<=0.:return
	var src:=Rect2(ts.x*clip_frac,0.,ts.x*visible,ts.y)
	var dst:=Rect2((clip_frac-f.grip.x)*dims.x-pull_in,-f.grip.y*dims.y,dims.x*visible,dims.y)
	c.draw_set_transform_matrix(xf)
	if not draw_loaded_rows(c,f,tex,dims,tint,clip_frac,pull_in):
		c.draw_texture_rect_region(tex,dst,src,tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func skin(c,tex:Texture2D,path:PackedVector2Array,widths:PackedFloat32Array,repeats:float,tint:Color,lo:=.0,hi:=1.):
	if tex==null or path.size()<2:return
	var verts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var colors:=PackedColorArray()
	var n:=path.size()-1
	for i in n+1:
		var u:=float(i)/n
		var seg:Vector2=path[mini(n,i+1)]-path[maxi(0,i-1)]
		var tangent:=seg.normalized() if seg.length_squared()>1e-6 else Vector2.RIGHT
		var normal:=Vector2(-tangent.y,tangent.x)*widths[i]
		var x:=.07+.86*pingpong(u*repeats,1.)
		verts.append(path[i]-normal)
		verts.append(path[i]+normal)
		uv.append(Vector2(x,lo))
		uv.append(Vector2(x,hi))
		colors.append(tint)
		colors.append(tint.darkened(.19))
		if i>0:
			var k:=i*2
			idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,verts,colors,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

static func _bezier_path(a:Vector2,b:Vector2,d:Vector2,end:Vector2,steps:int=8)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in steps+1:
		pts.append(a.bezier_interpolate(b,d,end,float(i)/steps))
	return pts

static func _bio_tendon(c,a:Vector2,b:Vector2,d:Vector2,end:Vector2,radius:float,style:String,t_sec:float,idx:int):
	var path:=_bezier_path(a,b,d,end,8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.draw_polyline(path,Color("150b0ac0"),radius*2.1,true)
	Ribbon.draw_ribbon(c,Transform2D.IDENTITY,path,radius,style,t_sec,idx)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func outlet(f:Dictionary,xf:Transform2D,dims:Vector2)->Vector2:
	if Catalog.PORTS.has(f.id):
		var ports:=PackedVector2Array()
		for tip in Catalog.PORTS[f.id]:ports.append(xf*((tip-f.grip)*dims))
		f.ports=ports
	var tip:Vector2=f.binding.tip
	if f.id=="harpoon" or Bows.CUT.has(f.id):tip.x=minf(tip.x,rail_fraction(f))
	return xf*((tip-f.grip)*dims)

static func floating(c,f:Dictionary,origin:Vector2,dims:Vector2,opts:Dictionary={})->bool:
	if f.binding.socket!="levitate":return false
	var fan:Vector2=f.get("hierarchy_fan",Vector2.ZERO)*0.45
	var p:Vector2=origin+f.offset+fan+Vector2(0.,3.*sin(f.time*3.+f.slot))
	var xf:=image_frame(f,p)
	f.anchor=origin
	f.mount=p
	f.port=outlet(f,xf,dims)
	if f.scale>.01:
		if f.id in Ritual.Blades.IDS and f.id!="seasons" and f.elapsed>=0 and f.elapsed<58:
			var alpha:=smoothstep(42.,58.,f.elapsed)
			Art.sprite(c,f.id,p,f.angle,maxf(dims.x,dims.y)*f.scale,Color(1.,1.,1.,alpha))
		elif f.id in ["split","seasons"] and f.elapsed>=0 and f.elapsed<70:
			# The two blades share a sprite. Fade each row as its matching sword manifests.
			var tex:=Art.texture(f.id)
			c.draw_set_transform_matrix(xf)
			for j in 2:
				var age:float=f.elapsed-14.*j
				var alpha:=1.-smoothstep(0.,7.,age)+smoothstep(46.,56.,age)
				var uv:=Vector2(0.,.5*j)
				var span:=Vector2(1.,.5)
				var dst:=Rect2((uv-f.grip)*dims,dims*span)
				c.draw_texture_rect_region(tex,dst,Rect2(uv*tex.get_size(),span*tex.get_size()),Color(1.,1.,1.,alpha))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			draw_sprite(c,f,xf,dims)
		CoupledVfx.draw_force_vfx(c,f,origin,xf,dims,opts)
	return true

# The barrel and cable share a texture. Keep the end caps round when the arm recoils.
static func ram(c,a:Vector2,b:Vector2,width:float,tint:=Color.WHITE):
	var length:=a.distance_to(b)
	if length<2.:return
	if not piston_tex:piston_tex=Parts._load_png("res://art/rigs/spider/piston.png")
	if not piston_tex:
		c.piston(a,b,width*.6)
		return
	var h:=minf(width,length*.72)
	var k:=h/300.
	var head:=416.*k
	var tail:=160.*k
	var barrel:=length-head-tail
	c.draw_set_transform_matrix(Transform2D(a.angle_to_point(b),a))
	# Source pivots (84,202), (1160,202). Only the straight rail telescopes.
	if barrel<1.:
		c.draw_texture_rect(piston_tex,Rect2(-length*.078,-202.*k,length*1.165,390.*k),false,tint)
	else:
		c.draw_texture_rect_region(piston_tex,Rect2(-84.*k,-202.*k,500.*k,390.*k),Rect2(0,0,500,390),tint)
		c.draw_texture_rect_region(piston_tex,Rect2(head-.35,-202.*k,barrel+.7,390.*k),Rect2(500,0,500,390),tint)
		c.draw_texture_rect_region(piston_tex,Rect2(length-tail,-202.*k,254.*k,390.*k),Rect2(1000,0,254,390),tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func bracket(c,origin:Vector2,xf:Transform2D):
	var p:=xf.origin
	var reach:=origin.distance_to(p)
	if reach>16.:
		var normal:=(p-origin).orthogonal().normalized()
		var brace:=normal*minf(11.,reach*.27)
		ram(c,origin+brace,p+brace*.44,10.,Color(1.27,1.21,1.1))
	ram(c,origin,p,18.,Color(1.38,1.31,1.25))
	# Short saddle sits behind the weapon handle and follows its rotation.
	ram(c,xf*Vector2(-10.,0.),xf*Vector2(10.,0.),14.,Color("c6afa3"))

static func jaws(c,f:Dictionary,xf:Transform2D,dims:Vector2):
	var large:bool=f.binding.socket=="clamp"
	var reach:=.049 if large else .034
	var gap:float=clampf(dims.y*.18,3.,6.)-f.kick*.75
	var base:=Vector2(-9.,0.) if large else Vector2(-6.,0.)
	var close:=.15*float(f.active)
	Parts._blit_claw(c,xf,"claw_upper",base+Vector2.UP*gap,-.12+close,Vector2.ONE*reach,Vector2(.14,.56),Color(1.28,1.21,1.10))
	Parts._blit_claw(c,xf,"claw_lower",base+Vector2.DOWN*gap,.12-close,Vector2.ONE*reach,Vector2(.14,.42),Color(1.09,1.01,.92))
	# Cover both hinge roots with the painted bearing from the actuator cap.
	if not piston_tex:piston_tex=Parts._load_png("res://art/rigs/spider/piston.png")
	if piston_tex:
		c.draw_set_transform_matrix(xf)
		c.draw_texture_rect_region(piston_tex,Rect2(base-Vector2(5.,5.),Vector2(10.,10.)),Rect2(1076.,116.,168.,168.),Color(1.3,1.3,1.22))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _draw_bio_sheath(c,f:Dictionary,origin:Vector2,p:Vector2,mount_fwd:Vector2,xf:Transform2D,style:String,t_sec:float,bunch:float,strike:float,surge_u:float,opts:Dictionary):
	Ribbon._ensure_loaded()
	var tex:Texture2D=Ribbon._ribbons.get(style,Ribbon._ribbons.get("flesh",null))
	var spine_tex:Texture2D=Ribbon._ribbons.get("spine",null)
	var span:=p-origin
	var dist:=span.length()
	var curve:=span.orthogonal().normalized() if dist>1e-3 else Vector2.UP
	var tint:=Color("7cc2bc") if f.mild else (Color("f4e7d2") if style=="sacred" else (Color("d49a6a") if style=="insect" else Color(1.08,.76,.74)))
	if tex!=null and dist>2.:
		var steps:=16
		var mid:=PackedVector2Array()
		var ws:=PackedFloat32Array()
		var breath:=sin(t_sec*3.8+float(f.slot)*1.4)
		var arch:=(6.5+9.0*bunch-4.5*strike)*(1. if f.slot!=1 else -1.)
		for i in steps+1:
			var u:=float(i)/steps
			var bell:=sin(PI*u)
			var flex:=sin(u*5.2-t_sec*4.4+float(f.slot))*2.2*(1.0+bunch*0.9)
			var pt:=origin.lerp(p,u)+curve*(bell*arch+flex*bell)
			mid.append(pt)
			# Root bunches thick during anticipation; peristaltic contraction bulge travels toward hilt on strike.
			var root_swell:=bunch*6.5*exp(-pow((u-0.28)*3.8,2.0))
			var pulse_bulge:=strike*6.2*exp(-pow((u-surge_u)*4.8,2.0)) if surge_u>0.01 else 0.
			var base_w:=lerpf(10.5,7.2,u)+bell*(2.6+0.9*breath)+root_swell+pulse_bulge-strike*1.8*(1.0-bell)
			ws.append(maxf(3.2,base_w*minf(f.scale,1.)))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		skin(c,tex,mid,ws,1.25,tint)
		# Subcutaneous dorsal sinew ridge / chitin spine along the outer curve.
		if spine_tex!=null and style in ["flesh","insect","biomech"]:
			var ridge:=PackedVector2Array()
			var rws:=PackedFloat32Array()
			for i in steps+1:
				var u:=float(i)/steps
				ridge.append(mid[i]+curve*ws[i]*0.46*(1. if f.slot!=1 else -1.))
				rws.append(ws[i]*(0.36+0.18*bunch))
			skin(c,spine_tex,ridge,rws,1.8,tint.lightened(0.12),0.48,0.98)
		# Subtle GPU shader living subsurface surge along the tissue during active strike.
		var quiet:bool=opts.get("warning",false) or not opts.get("flash_on",true)
		if strike>0.12 and not quiet and str(f.get("role","primary"))!="support":
			var pulse_col:=Color("72e8d8") if f.mild else (Color("ffe098") if style=="sacred" else (Color("f09648") if style=="insect" else Color("ff566a")))
			var pws:=PackedFloat32Array()
			for i in steps+1:pws.append(ws[i]*0.72)
			CoupledVfx._flow_strip(c,mid,pws,CoupledVfx.MODE_BIO_SURGE,pulse_col,0.42*strike*float(f.get("vfx_gain",1.0)))
	# Secondary anchoring tendon to forward weapon seat.
	var fore_anchor:=origin+Vector2(-3.,1.)
	var bow:=5.0+6.0*bunch-2.5*strike
	_bio_tendon(c,fore_anchor,fore_anchor.lerp(mount_fwd,.38)-curve*bow,p-curve*(bow*0.75),mount_fwd,4.8+1.6*bunch,style,t_sec,3)
	# Lineage-specific organic anatomical seat at the wrist-to-hilt graft.
	var atlas:=Bone._get_atlas()
	if atlas!=null:
		var ang:float=(p-origin).angle() if dist>2. else float(f.angle)
		var sc_base:float=0.092*(1.0+0.16*bunch+0.10*strike)*minf(float(f.scale),1.)
		if style=="insect":
			# Articulating chitin carapace plates that flare on windup and lock on strike.
			for sgn in [-1.,1.]:
				var sgn_f:float=float(sgn)
				var flare:float=sgn_f*(0.24+0.26*bunch-0.18*strike)
				Bone._blit(c,atlas,"crab_shell",Transform2D.IDENTITY,p-curve*sgn_f*4.,ang+flare,Vector2(sc_base*1.15,sgn_f*sc_base*0.78),Vector2(0.32,0.5),tint.lightened(0.1))
		elif style=="sacred":
			Bone._blit(c,atlas,"porcelain_bloom",Transform2D.IDENTITY,p,ang,Vector2(sc_base*1.12,sc_base*0.95),Vector2(0.35,0.5),Color("fff7e6"))
		else:
			var sac_col:=Color("7cc2bc") if f.mild else Color("c94c5a")
			Bone._blit(c,atlas,"sac_base",Transform2D.IDENTITY,origin.lerp(p,0.68),ang,Vector2(sc_base*1.05,sc_base*(0.88+0.22*bunch)),Vector2(0.5,0.5),sac_col)
			Bone._blit(c,atlas,"toxic_veins",Transform2D.IDENTITY,origin.lerp(p,0.74),ang,Vector2(sc_base*0.92,sc_base*0.80),Vector2(0.5,0.5),Color(tint,0.76))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _draw_bio_clasp(c,f:Dictionary,xf:Transform2D,dims:Vector2,style:String,bunch:float,strike:float):
	# Organic chitin pincer or curved flesh suture clasp — NEVER mechanical steel jaws on bio organs.
	var gap:float=clampf(dims.y*.20,4.,8.)+2.5*bunch-2.0*strike
	var spread:=0.22*bunch-0.18*strike
	var tint:=Color("8ad8d0") if f.mild else (Color("e8b272") if style=="insect" else Color("e07e84"))
	var atlas:=Bone._get_atlas()
	if style=="insect":
		Parts._ensure_loaded()
		if Parts._claw_tex!=null:
			var sc:=Vector2.ONE*0.044*minf(f.scale,1.)
			Parts._blit_claw(c,xf,"pincer_body",Vector2(-8.,-gap),-0.18-spread,sc,Vector2(0.24,0.60),tint)
			Parts._blit_claw(c,xf,"pincer_lower",Vector2(-6.,gap),0.18+spread,sc*Vector2(1.0,-1.0),Vector2(0.24,0.45),tint.darkened(0.12))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			return
	if atlas!=null:
		var sc_c:=0.088*minf(f.scale,1.)
		for sgn in [-1.,1.]:
			var key:="crab_shell" if style=="insect" else "hooked_asym"
			Bone._blit(c,atlas,key,xf,Vector2(-6.,sgn*gap),sgn*(0.16+spread),Vector2(sc_c,sgn*sc_c*0.82),Vector2(0.22,0.5),tint)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_bio(c,f:Dictionary,origin:Vector2,opts:Dictionary,dims:Vector2):
	var style:="biomech" if f.mild else ("sacred" if f.part in [17,42] else ("insect" if f.part in [1,22] else "flesh"))
	var t_sec:float=f.time
	var kin:Dictionary=f.get("kin",{})
	var bunch:=clampf(float(kin.get("wind",0.))*0.9+float(f.tuck)*0.6+float(f.active)*0.4,0.,1.)
	var strike:=clampf(maxf(float(kin.get("strike",0.)),float(f.stroke)),0.,1.)
	var surge_u:=float(kin.get("surge",0.))
	if f.slot==4:
		var socket:=origin+Vector2(-38.,-78.)
		var wrist:=socket+Vector2(30.+24.*f.stroke,-20.-6.*f.active)
		_bio_tendon(c,origin,origin+Vector2(-18.,-32.),socket+Vector2(-14.,14.),socket,6.5+1.5*bunch,style,t_sec,1)
		_bio_tendon(c,socket,socket+Vector2(14.,-22.),wrist+Vector2(-12.,-6.),wrist,7.2+1.8*bunch,style,t_sec,2)
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			var turn:float=-.46-.52*f.stroke
			c.diver.projectile(c,f.part,wrist,66./maxf(box.size.x,box.size.y),turn,f.time,f.age)
		origin=wrist
	if floating(c,f,origin,dims,opts):return
	var fan:Vector2=f.get("hierarchy_fan",Vector2.ZERO)*0.35
	var p:Vector2=origin+f.offset+fan
	aim_ranged(f,p,dims)
	var xf:=image_frame(f,p)
	f.anchor=origin
	f.mount=p
	f.port=p if f.thrown else outlet(f,xf,dims)
	if f.scale<.01 or f.thrown:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var mount_fwd:Vector2=xf*Vector2(dims.x*.22,4.)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_bio_sheath(c,f,origin,p,mount_fwd,xf,style,t_sec,bunch,strike,surge_u,opts)
	draw_sprite(c,f,xf,dims)
	if f.binding.socket=="clamp":
		_draw_bio_clasp(c,f,xf,dims,style,bunch,strike)
	else:
		var fingers:=3 if f.binding.socket=="grip" else 2
		var cinch:=1.0-0.18*strike+0.12*bunch
		for j in fingers:
			var x:float=-6.+j*(5. if fingers==3 else 10.)
			var h:=clampf(dims.y*.27,4.,9.)*cinch
			var a:=xf*Vector2(x-2.,h)
			var b:=xf*Vector2(x+2.,-h)
			_bio_tendon(c,a,xf*Vector2(x+4.+2.*strike,h*.63),xf*Vector2(x+6.+2.*strike,-h*.6),b,3.6+0.8*bunch,style,t_sec,4+j)
	CoupledVfx.draw_force_vfx(c,f,origin,xf,dims,opts)

# Send individual tendrils around the back of the handle, then across the front.
# The two halves meet at the same edge under any weapon transform.
static func draw_branches(c,f:Dictionary,axis:Transform2D,dims:Vector2,flesh:Texture2D,front:bool):
	if not flesh:return
	var root:Vector2=f.anchor
	var grip:=axis.origin
	if root.distance_to(grip)>54.:root=grip+grip.direction_to(root)*46.
	var col:=Color(1.16,.82,.76)
	if f.part==14:col=Color(.97,1.20,.58)
	if f.part==19:col=Color(.53,1.05,1.32)
	if f.mild:col=Color("99dad1")
	var kin:Dictionary=f.get("kin",{})
	var w_wind:=float(kin.get("wind",0.))
	var w_stk:=float(kin.get("strike",0.))
	var h:=clampf(dims.y*.23,3.8,8.5)*(1.0-0.14*w_stk+0.10*w_wind)
	if f.family=="盾牌":h=12.*(1.0-0.10*w_stk)
	for i in 3:
		var sign_y:=-1. if i==1 else 1.
		var x:=float(i-1)*8.5
		var flex:=sin(float(f.time)*3.6+float(i)*2.1)*(1.-.8*maxf(float(f.active),w_stk))
		var lip:=axis*Vector2(x,sign_y*(h+1.5))
		var path:PackedVector2Array
		var radii:=PackedFloat32Array()
		if front:
			path=_bezier_path(lip,axis*Vector2(x+5.+flex+2.2*w_stk,sign_y*h*.7),axis*Vector2(x+6.+2.2*w_stk,-sign_y*h*.85),axis*Vector2(x+1.,-sign_y*(h+.8)),12)
		else:
			var bend:=sign_y*(h+3.+i*2.+flex*1.4+3.2*w_wind)
			var branch_root:=root.lerp(grip,.18*i)
			path=_bezier_path(branch_root,branch_root.lerp(grip,.38)+axis.y*bend*.64,axis*Vector2(x-6.,bend),lip,12)
		for j in 13:
			var u:=j/12.
			radii.append((lerpf(2.85,.95,u)+sin(PI*u)*(.65+0.45*w_wind) if front else lerpf(4.3+1.2*w_wind,2.85,u))*minf(f.scale,1.))
		skin(c,flesh,path,radii,1.,col if front else col.darkened(.12))

static func draw_mantle(c,axis:Transform2D,mantle_len:float,cover:float,growth:float,swell:float,t_sec:float,flesh:Texture2D,mild:bool):
	if flesh==null:return
	c.draw_set_transform_matrix(axis)
	var fill:=smoothstep(0.,.45,cover)
	var width:=7.5+fill*(20.-10.*growth+3.5*swell)
	var center:=Vector2(mantle_len,4.5*fill*(1.-growth))
	var path:=PackedVector2Array()
	var radii:=PackedFloat32Array()
	var steps:=20
	for j in steps+1:
		var u:=float(j)/steps
		var p:=Vector2(-14.,0.).lerp(center,u)
		p.y+=sin(PI*u)*sin(5.*u-9.*t_sec)*3.*fill
		path.append(p)
		radii.append(5.5+(width-5.5)*smoothstep(0.,.72,u))
	var base_col:=Color("7ab8b0") if mild else Color("fe9a91")
	var ring_a:=Color("98d8cf") if mild else Color("ffb39d")
	var ring_b:=Color("5d8f8a") if mild else Color("cd7979")
	var lip_col:=Color("8ed0c7") if mild else Color("fe9d82")
	skin(c,flesh,path,radii,1.15,base_col)
	for band in 3:
		var u0:float=.30+.28*band
		var idx:=clampi(roundi(u0*steps),0,steps)
		var w:=radii[idx]
		var org:=path[idx]
		var ring0:=PackedVector2Array()
		var roll:=PackedFloat32Array()
		for j in 13:
			var u:=float(j)/12.
			var x:=w*(-.34*sin(PI*u)+.21*(u-.5)) if band<2 else w*.20*sin(PI*u)
			ring0.append(org+Vector2(x,(2.*u-1.)*w*.91))
			roll.append((.14+.16*sin(PI*u))*w)
		skin(c,flesh,ring0,roll,1.,ring_a if band==2 else ring_b)
	for sign_ in [-1,1]:
		var lash:=PackedVector2Array()
		var thin:=PackedFloat32Array()
		var reach:=32.*sin(PI*cover)
		for j in 17:
			var u:=float(j)/16.
			var a:=lerpf(.42,1.,u)
			var pos:=path[clampi(roundi(a*steps),0,steps)]
			pos.x+=u*u*reach
			pos.y+=sign_*width*(.48+.41*sin(PI*u)-.39*pow(u,6.))
			lash.append(pos)
			thin.append(.4+width*.21*(1.-pow(u,3.)))
		skin(c,flesh,lash,thin,1.2,lip_col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_auger(c,axis:Transform2D,reach:float,f:Dictionary):
	if reach<3.:return
	var teeth:Texture2D=Bone._get_atlas()
	if teeth==null:return
	var idx:=_ensure_auger_idx()
	var launch:float=f.launch
	var growth:float=f.growth
	var flare:float=f.flare
	var t_sec:float=f.time
	var radius:=minf(1.,reach/52.)*(19.+5.*launch)
	var spin:=t_sec*13.+launch*3.
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var atlas_size:Vector2=teeth.get_size()
	var rims:=[PackedVector2Array(),PackedVector2Array()]
	for i in AUGER_COLS+1:
		var u:=float(i)/AUGER_COLS
		var x:=reach*u
		var taper:=pow(1.-u,.80)
		var r:=radius*taper*(.18+.82*smoothstep(0.,18.,x))
		var tx:=510.+u*235.
		var ty:=166.-60.*pow(u,2.35)
		var half_height:float=27.*pow(1.-u,.75)+2.
		for j in AUGER_ROWS+1:
			var ang:=PI*(float(j)/AUGER_ROWS-.5)
			var y:=sin(ang)
			var phase:=u*TAU*3.65+ang*1.82+spin
			var spiral:=sin(phase)
			var groove:=smoothstep(.32,.92,spiral)
			var crest:=smoothstep(.28,.99,cos(phase))
			var edge:=smoothstep(.92,.999,absf(y))
			var sc:=1.+.13*crest-.12*groove
			var point:=Vector2(x,y*r*sc)
			xy.append(point)
			if j==0:rims[0].append(point)
			if j==AUGER_ROWS:rims[1].append(point)
			uv.append(Vector2(tx,ty+y*half_height*.76)/atlas_size)
			var shine:=smoothstep(.91,.99,cos(phase-.17))
			var shade:float=(.82-.16*y+.14*crest+.23*shine-.51*groove)*(1.-.69*edge)
			tint.append(Color(shade*1.08,shade*(1.01-.34*groove),shade*(.93-.27*groove)))
	c.draw_set_transform_matrix(axis)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,tint,uv,PackedInt32Array(),PackedFloat32Array(),teeth.get_rid())
	for rim in rims:c.draw_polyline(rim,Color("3e1a18"),1.3,true)
	for j in 3:
		for sign_ in [-1,1]:
			var u:float=.32+j*.21+sign_*.022
			var h:float=radius*pow(1.-u,.80)
			var exposed:=smoothstep(.58,.96,growth)
			var size0:float=h/82.*exposed*(.73+.27*flare)
			if size0<.006:continue
			var ang_b:float=sign_*(.91-.39*flare+.075*sin(spin+j))
			var mount:=Vector2(reach*u,sign_*h*(.58+.17*flare))
			Bone._blit(c,teeth,"tooth_barbed",axis,mount,ang_b,Vector2(size0,sign_*size0),Vector2(.64,.12),Color("ffe7ca"))
	c.draw_set_transform_matrix(axis)
	c.glow(Vector2(reach-3.,0.),18.,Color(1.,.53,.15,.52*growth))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_vine(c,f:Dictionary,origin:Vector2,opts:Dictionary,dims:Vector2):
	Ribbon._ensure_loaded()
	var flesh:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
	var spine:Texture2D=Ribbon._ribbons.get("spine",null)
	var t_sec:float=f.time
	var launch:float=f.launch
	var swell:=smoothstep(0.,.52,launch)
	var cover:float=f.cover
	var growth:float=f.growth
	var pull:float=f.pull
	var tension:float=f.tension
	var beat:float=f.beat
	var trunk_col:=Color("7cc2bc") if f.mild else Color(1.06,.64,.65)
	var feeler_col:=Color("5f9b95") if f.mild else Color("bf4749")
	var coil_a:=Color("a6e8e0") if f.mild else (Color("8cf0ff") if f.part==19 else Color("ff9f83"))
	var coil_b:=Color("67aba5") if f.mild else Color("de6561")
	if not f.mild and f.part in [14,19]:
		trunk_col=Color(.91,.97,.48) if f.part==14 else Color(.45,.93,1.14)
		feeler_col=Color("948a38") if f.part==14 else Color("4390ba")
		coil_a=Color("d3e34c") if f.part==14 else Color("8cf0ff")
		coil_b=feeler_col
	var shine_col:=Color(.56,.96,.94,.55) if (f.mild or f.part==19) else Color(1.,.44,.24,.55)
	if f.slot==4:
		var socket:=origin+Vector2(-36.,-76.)
		var wrist:=socket+Vector2(28.+22.*launch,-18.-6.*swell)
		if flesh!=null:
			var stalk:=_bezier_path(origin,origin+Vector2(-24.,-30.),socket+Vector2(8.,-18.),wrist,14)
			var sw:=PackedFloat32Array()
			for i in stalk.size():sw.append(lerpf(7.5,5.2,float(i)/maxf(1.,stalk.size()-1)))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			skin(c,flesh,stalk,sw,1.4,trunk_col)
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			c.diver.projectile(c,f.part,wrist,62./maxf(box.size.x,box.size.y),-.45-.38*launch)
		origin=wrist
	if floating(c,f,origin,dims,opts):return
	var h_fan:Vector2=f.get("hierarchy_fan",Vector2.ZERO)*0.35
	var grip_rest:Vector2=origin+f.offset+h_fan
	aim_ranged(f,grip_rest,dims)
	var fan:=Vector2(28.,-14.) if f.slot==0 else (Vector2(18.,18.) if f.slot==1 else Vector2(8.,-36.))
	var goal_tip:=Vector2(clampf(f.target.x+fan.x,origin.x+120.,1480.),f.target.y+fan.y)
	var tip_len:float=(1.-f.grip.x)*dims.x*(1.+.28*launch) if f.pierce else 118.*maxf(.22,growth)
	var dir_ang:=origin.angle_to_point(goal_tip)
	var aim_blend:=smoothstep(0.,.25,maxf(launch,cover))
	var angle:=lerpf(f.angle,dir_ang,aim_blend)
	var grip_pos:Vector2=grip_rest.lerp(goal_tip-Vector2.from_angle(angle)*tip_len,launch)
	var axis:=Transform2D(angle,Vector2.ONE*maxf(.001,f.scale),0.,grip_pos)
	f.anchor=origin
	f.mount=grip_pos
	f.port=grip_pos if f.thrown else (axis*Vector2(tip_len,0.) if growth>.1 else outlet(f,axis,dims))
	if f.scale<.01:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var span:=grip_pos-origin
	var length0:=span.length()
	var side:=Vector2(-span.y,span.x).normalized() if length0>1e-3 else Vector2.UP
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if launch>.01 and flesh!=null:
		var count:=40
		var mid:=PackedVector2Array()
		var widths:=PackedFloat32Array()
		var strength:=.45*tension+swell
		var phase:=t_sec*5.+launch*2.+float(f.slot)*1.3
		var wave:=sin(launch*PI)
		for i in count+1:
			var u:=float(i)/count
			var bell:=sin(u*PI)
			var cuff:=smoothstep(-.025,.175,u)
			var curve:float=(3.5+11.*swell+8.*pull)*sin(TAU*u-phase*.65)+wave*15.*sin(TAU*u+1.3)+pull*22.*swell+tension*6.
			mid.append(origin+span*u+side*bell*curve*cuff)
			var bulge:=exp(-pow((u-beat)*6.,2.)) if (beat>=0. and beat<=1.) else 0.
			widths.append(6.5+2.5*swell+cuff*(2.5+bell*(2.5+strength*15.+bulge*9.)+strength*(3.5+7.*(1.-u))+2.*sin(12.*u-phase)*bell))
		var aura_col:=Color(.32,.86,.84,.18*swell) if f.mild else Color(.95,.06,.035,.20*swell)
		c.glow(mid[count/2],length0*.45,aura_col,.34)
		for sign_ in [-1,1]:
			var twig:=PackedVector2Array()
			var thin:=PackedFloat32Array()
			var root_i:=roundi((.66 if sign_==1 else .48)*count)
			for i in 21:
				var u:=float(i)/20.
				var flick:=sin(PI*u*.87)*(.81+.18*sin(phase+u*7.+sign_))
				twig.append(mid[root_i]+side*sign_*flick*(6.+52.*swell+18.*wave)-span*u*.40)
				thin.append((3.5+6.*swell)*(1.-u)+.4)
			skin(c,flesh,twig,thin,1.4,feeler_col)
		skin(c,flesh,mid,widths,1.+1.45*swell,trunk_col)
		if beat>0. and beat<1.:
			var pulse_pos:=mid[clampi(roundi(beat*count),0,count)]
			c.glow(pulse_pos,68.,Color(1.,.2,.075,.40*sin(beat*PI)) if not f.mild else Color(.45,.95,.9,.35*sin(beat*PI)),.72)
		if swell>.01 and spine!=null:
			var ridge:=PackedVector2Array()
			var bone_w:=PackedFloat32Array()
			for i in count+1:
				ridge.append(mid[i]-side*widths[i]*(.53+.21*swell))
				bone_w.append(widths[i]*.56*swell)
			skin(c,spine,ridge,bone_w,2.65,Color("fcb789") if not f.mild else Color("c8e2dc"),.5,.99)
		for band in 2:
			var coil:=PackedVector2Array()
			var vein:=PackedFloat32Array()
			var shine:=PackedVector2Array()
			for i in count+1:
				var u:=float(i)/count
				var theta:=u*(3.+5.*swell+band*1.1)+band*PI-phase*.57+sin(5.*u+band)*.5
				var pt:=mid[i]+side*widths[i]*sin(theta)*.82
				coil.append(pt)
				vein.append(widths[i]*(.09+.09*(.5+.5*cos(theta))))
				shine.append(pt-side*vein[i]*.5)
			skin(c,flesh,coil,vein,2.+3.*swell,coil_a if band==0 else coil_b)
			c.draw_polyline(shine,Color(shine_col.r,shine_col.g,shine_col.b,shine_col.a*strength),1.3,true)
	elif flesh!=null and length0>2.:
		var kin:Dictionary=f.get("kin",{})
		var w_wind:=float(kin.get("wind",0.))
		var w_stk:=float(kin.get("strike",0.))
		var w_surge:=float(kin.get("surge",0.))
		var tether:=PackedVector2Array()
		var tw:=PackedFloat32Array()
		for i in 15:
			var u:=float(i)/14.
			var bend:=sin(PI*u)*(3.5+6.5*w_wind-2.5*w_stk+3.*sin(t_sec*4.2+u*4.+float(f.slot)))
			tether.append(origin+span*u+side*bend)
			var bulge:=(5.2*w_stk*exp(-pow((u-w_surge)*4.5,2.0))) if w_surge>0.01 else 0.
			tw.append(lerpf(6.5+2.2*w_wind,4.8,u)+sin(PI*u)*1.4+bulge)
		skin(c,flesh,tether,tw,1.15,trunk_col)
	if f.pierce:
		if not f.thrown:
			var p_xf:=Transform2D(angle,Vector2.ONE*maxf(.001,f.scale)*(1.+.28*launch),0.,grip_pos)
			f.port=outlet(f,p_xf,dims)
			draw_branches(c,f,p_xf,dims,flesh,false)
			draw_sprite(c,f,p_xf,dims)
			draw_branches(c,f,p_xf,dims,flesh,true)
			var strength:=.45*tension+swell
			if strength>.02:
				c.draw_set_transform_matrix(p_xf)
				c.glow(Vector2((1.-f.grip.x)*dims.x,0.),24.*strength,Color(1.,.48,.18,.60*strength) if not f.mild else Color(.45,.95,.9,.55*strength))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		var pull_in:=smoothstep(.04,1.,cover)*dims.x*.48
		var front:float=cover*(dims.x*.86)-pull_in
		var mantle_len:=front*(1.-growth)+growth*22.
		if cover<.30 and not f.thrown:draw_branches(c,f,axis,dims,flesh,false)
		if cover<.99 and not f.thrown:
			draw_clipped_sprite(c,f,axis,dims,cover,pull_in)
		if growth>.005:
			draw_auger(c,axis,118.*growth,f)
		if cover>.005:
			draw_mantle(c,axis,mantle_len,cover,growth,swell,t_sec,flesh,f.mild)
		if cover<.30 and not f.thrown:
			draw_branches(c,f,axis,dims,flesh,true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if launch<=.08 and cover<=.08:
		CoupledVfx.draw_force_vfx(c,f,origin,axis,dims,opts)

static func draw_rotor(c,f:Dictionary,p:Vector2,axis:float,dims:Vector2):
	var base:=Transform2D(axis,p)
	var spread:float=f.split
	var open:=.24+spread*.83
	for front in [false,true]:
		if front:
			c.piston(p,base*Vector2(20.,0.),12.)
			c.rivet(p,7.)
		for j in [1,0]:
			if j==1 and spread<.01:continue
			var theta:float=f.phase-j*PI*spread
			if (sin(theta)>.0001 or (absf(sin(theta))<=.0001 and j==0))!=front:continue
			var radial:=Vector2(.49*sin(theta),-cos(theta))
			var hinge:Vector2=radial*(22.+9.*spread)*f.scale
			var x:=Vector2.RIGHT*cos(open)+radial*sin(open)
			var y:=Vector2.RIGHT*sin(open)-radial*cos(open)
			var leaf:=base*Transform2D(x*f.scale,y*f.scale,hinge)
			var tip:=leaf*Vector2(dims.x*.79,0.)
			c.piston(p,leaf.origin,5.)
			if absf(cos(theta))>.035:
				var shade:=.8+.22*sin(theta)
				draw_sprite(c,f,leaf,dims,Color(shade*1.09,shade,shade*.95))
			else:c.ln(leaf.origin,tip,Color("b3804f"),3.)
			c.rivet(leaf.origin,3.8)
			if spread>.02:
				c.ln(leaf*Vector2(dims.x*.23,dims.y*.32),tip,Color(1.,.68,.17,.7*spread),1.8)
				c.glow(tip,15.,Color(1.,.42,.04,.42*spread))

static func draw_mount(c,f:Dictionary,origin:Vector2,opts:Dictionary):
	var dims:=dimensions(f)
	if f.get("coupled",false):
		draw_coupled(c,f,origin,opts,dims)
		return
	if f.system=="bio":
		draw_bio(c,f,origin,opts,dims)
		return
	if f.system=="vine":
		draw_vine(c,f,origin,opts,dims)
		return
	if f.slot==4:
		var socket:=origin+Vector2(-40.,-84.)
		var wrist:=socket+Vector2(31.+28.*f.stroke,-23.-6.*f.active)
		ram(c,origin,socket,21.)
		ram(c,socket,wrist,18.)
		# The spine socket has no native arm sprite in the six-slot rig.
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			var turn:float=PI-.16 if f.part==0 else -.51-.54*f.stroke
			c.diver.projectile(c,f.part,wrist,68./maxf(box.size.x,box.size.y),turn,f.time,f.age)
			if f.part==12:f.eye_port=wrist+Vector2.from_angle(turn+.36)*48.
		origin=wrist
	if floating(c,f,origin,dims,opts):return
	var fan:Vector2=f.get("hierarchy_fan",Vector2.ZERO)*0.35
	var p:Vector2=origin+f.offset+fan
	var axis:float=opts.get("chuck_angle",-.16) if f.slot==0 else -.16
	if f.part==0 and f.slot==0:
		origin+=Vector2.from_angle(axis)*maxf(8.,f.stroke*opts.extension)*opts.zoom
		p=origin+f.offset+fan
	f.anchor=origin
	f.mount=p
	f.port=p
	if f.scale<.01:return
	if f.rotor:
		draw_rotor(c,f,origin,axis,dims)
		f.mount=origin
		f.port=origin
		return
	aim_ranged(f,p,dims)
	var xf:=image_frame(f,p)
	f.port=outlet(f,xf,dims)
	if f.thrown:
		f.port=p
		return
	# A shield carries its attachment from the reinforced rim, leaving the boss exposed.
	var seat:=origin
	if f.part in [2,21]:seat+=origin.direction_to(p)*(34. if f.part==2 else 28.)
	bracket(c,seat,xf)
	draw_sprite(c,f,xf,dims)
	if f.family!="盾牌":jaws(c,f,xf,dims)
	CoupledVfx.draw_force_vfx(c,f,origin,xf,dims,opts)

# Batch 2 (F05-F08) and Batch 3 (F09-F12) keep the native wrist solve. Long strokes render in room space.
static func draw_coupled(c,f:Dictionary,root:Vector2,opts:Dictionary,dims:Vector2):
	var w:float=f.elapsed*.01
	var d:float=f.drive
	var quiet:bool=opts.get("warning",false) or not opts.get("flash_on",true)
	var debris:bool=bool(opts.get("debris_on",true))
	var seat:=root
	var p:=root
	var tint:=Color.WHITE
	var vis:String=f.binding.visual
	f.anchor=root
	match vis:
		"bore":
			var axis:=lerpf(-.17,root.angle_to_point(f.target),d)
			var dir:=Vector2.from_angle(axis)
			var slide:=smoothstep(.08,.18,w)*(1.-smoothstep(.23,.38,w))
			var size:=.154+.086*d
			dims*=1.32+.56*slide
			var reach:=size*683.+dims.x*.73+14.*slide
			var base:=root+dir*lerpf(6.,maxf(6.,root.distance_to(f.target)-reach+23.),d)
			ram(c,root,base,26.+10.*d)
			if f.app is Dictionary and not f.app.is_empty():
				Bone.draw_drill_hybrid(c,f.app,f.time,.22+.75*d,true,Transform2D(axis,Vector2.ONE*size*3.1,0.,base+dir*size*225.))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			else:
				c.diver.projectile(c,0,base,size,axis-PI)
				if d>.05 and not quiet:Parts.draw_drill_rev(c,Transform2D.IDENTITY,base,axis,size*680.,.38*d,f.time,.3,size*2.4)
			seat=base+dir*size*502.
			p=base+dir*(size*683.+14.*slide)
			f.angle=axis
			f.mount=p
			var xf_b:=image_frame(f,p)
			f.port=outlet(f,xf_b,dims)
			bracket(c,seat,xf_b)
			draw_sprite(c,f,xf_b,dims,tint)
			jaws(c,f,xf_b,dims)
			CoupledVfx.draw_bore_vfx(c,f,base,dir,axis,slide,quiet,debris)
			return
		"torch":
			var aim:=smoothstep(.025,.12,w)*(1.-smoothstep(.26,.44,w))
			seat+=Vector2(12.,4.)
			p+=Vector2(24.+13.*aim,-32.-12.*d)
			f.angle=lerpf(-.14,p.angle_to_point(f.target)+.1,aim)
			dims*=1.19
			tint=Color.WHITE.lerp(Color(1.65,1.12,.76),aim)
			f.mount=p
			var xf_t:=image_frame(f,p)
			f.port=outlet(f,xf_t,dims)
			bracket(c,seat,xf_t)
			draw_sprite(c,f,xf_t,dims,tint)
			jaws(c,f,xf_t,dims)
			CoupledVfx.draw_torch_vfx(c,f,seat,aim,w,quiet,debris)
			return
		"press":
			var rise:=smoothstep(0.,.12,w)*(1.-smoothstep(.125,.25,w))
			var slam:=smoothstep(.125,.26,w)*(1.-smoothstep(.29,.48,w))
			var kick:=sin(PI*smoothstep(.27,.39,w))
			f.angle=-.19-1.03*rise+.84*slam-.31*kick
			seat+=Vector2(29.+32.*d,10.)
			p=seat+Vector2(18.+69.*slam-14.*kick,-42.-12.*rise-8.*kick)
			dims*=1.45+.33*slam
			ram(c,seat+Vector2(12.,-3.),p+Vector2.from_angle(f.angle)*30.,12.)
			f.mount=p
			var xf_p:=image_frame(f,p)
			f.port=outlet(f,xf_p,dims)
			bracket(c,seat,xf_p)
			draw_sprite(c,f,xf_p,dims,tint)
			jaws(c,f,xf_p,dims)
			CoupledVfx.draw_press_vfx(c,f,seat,p,rise,slam,kick,w,quiet,debris)
			return
		"carapace":
			var snap:=smoothstep(.035,.15,w)*(1.-smoothstep(.19,.38,w))
			seat+=Vector2(28.,17.-15.*d)
			p=seat+Vector2(62.+62.*snap,15.-28.*snap)
			f.angle=.23-.49*snap
			dims*=1.12+.18*snap
			var shell:float=c.flash("molt",.32)
			f.mount=p
			var xf_c:=image_frame(f,p)
			f.port=outlet(f,xf_c,dims)
			var skin_type:="biomech" if f.mild else "insect"
			for i in [-1,1]:
				var end:=xf_c*Vector2(-dims.x*.22,i*6.)
				_bio_tendon(c,seat,seat+Vector2(16.,i*16.),end+Vector2(-15.,i*11.),end,7.,skin_type,f.time,i+1)
			draw_sprite(c,f,xf_c,dims,tint)
			CoupledVfx.draw_carapace_vfx(c,f,p,dims,snap,shell,w,quiet,debris)
			return
		"volt":
			Ribbon._ensure_loaded()
			var flesh_v:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
			var whip:=smoothstep(0.,.08,f.age)*(1.-smoothstep(.24,.44,f.age))
			var aim:=smoothstep(0.,.08,w)*(1.-smoothstep(.38,.52,w))
			var k0:=smoothstep(0.,.025,w)*(1.-smoothstep(.025,.10,w))
			var k1:=smoothstep(.14,.165,w)*(1.-smoothstep(.165,.24,w))
			var recoil:=maxf(k0,k1)
			seat=root+Vector2(16.,4.)
			p=seat+Vector2(36.+12.*aim-10.*recoil-14.*whip,4.-10.*aim+12.*whip)
			var aim_ang:=p.angle_to_point(f.target)
			f.angle=lerpf(.08+.26*whip,aim_ang-.08*recoil,aim*(1.-.65*whip))
			dims*=1.16
			f.mount=p
			var xf_v:=image_frame(f,p)
			f.port=outlet(f,xf_v,dims)
			draw_branches(c,f,xf_v,dims,flesh_v,false)
			draw_sprite(c,f,xf_v,dims,tint)
			draw_branches(c,f,xf_v,dims,flesh_v,true)
			CoupledVfx.draw_volt_vfx(c,f,root,xf_v,dims,whip,aim,w,quiet,debris)
			return
		"porcelain":
			var cast_w:=smoothstep(0.,.12,w)*(1.-smoothstep(.45,.72,w))
			var cast_o:=smoothstep(0.,.10,f.age)*(1.-smoothstep(.32,.52,f.age))
			var block_f:float=float(f.get("block_flash",0.0))
			var expand:=clampf(maxf(maxf(cast_w,cast_o),block_f*.72),0.,1.)
			seat=root+Vector2(16.,8.)
			p=seat+Vector2(38.+20.*expand,6.-10.*expand)
			f.angle=.04-.10*expand
			dims*=1.06+.14*expand
			f.mount=p
			var xf_po:=image_frame(f,p)
			f.port=outlet(f,xf_po,dims)+Vector2(18.,0.)
			ram(c,root,p+Vector2(-10.,0.),14.,Color("d8d2c6"))
			# Interlocking auxiliary plates part smoothly around the porcelain organ core.
			if expand>.04:
				for sgn in [-1.,1.]:
					var wing_p:=p+Vector2(-5.*expand,sgn*14.*expand)
					var wing_xf:=Transform2D(f.angle+sgn*.14*expand,Vector2.ONE*(.88+.06*expand),0.,wing_p)
					draw_sprite(c,f,wing_xf,dims,Color(1.06,1.04,.98,.92))
			if c.diver.has_piece(21):
				var p_sc:=.145+.025*expand
				c.diver.projectile(c,21,p+Vector2(-4.*expand,0.),p_sc,f.angle-.12)
			draw_sprite(c,f,xf_po,dims,Color(1.05,1.03,.99))
			CoupledVfx.draw_porcelain_vfx(c,f,p,expand,w,quiet,debris)
			return
		"optic":
			var fire:=smoothstep(.09,.13,w)*(1.-smoothstep(.24,.38,w))
			var kick:=smoothstep(.10,.14,w)*(1.-smoothstep(.18,.34,w))
			var aim_o:=smoothstep(0.,.09,w)*(1.-smoothstep(.32,.48,w))
			seat=root+Vector2(12.,-4.)
			p=seat+Vector2(24.+8.*aim_o-13.*kick,-28.-5.*fire)
			f.angle=lerpf(-.12,p.angle_to_point(f.target),aim_o)
			dims*=1.22
			f.mount=p
			var xf_op:=image_frame(f,p)
			f.port=outlet(f,xf_op,dims)
			bracket(c,seat,xf_op)
			draw_sprite(c,f,xf_op,dims,tint)
			jaws(c,f,xf_op,dims)
			var eye_ports:=PackedVector2Array([
				seat+Vector2(26.,10.),
				seat+Vector2(42.,18.),
				seat+Vector2(56.,12.)
			])
			f.eye_port=eye_ports[1]
			CoupledVfx.draw_optic_vfx(c,f,eye_ports,w,quiet,debris)
			return
		"briar":
			Ribbon._ensure_loaded()
			var flesh_b:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
			var grab:=smoothstep(0.,.09,f.age)*(1.-smoothstep(.24,.44,f.age))
			var is_cnt:bool=bool(f.get("counter",false))
			var counter_t:=(smoothstep(0.,.07,w)*(1.-smoothstep(.24,.44,w))) if is_cnt else 0.0
			var stance_t:=(smoothstep(0.,.08,w)*(1.-smoothstep(.28,.48,w))) if not is_cnt else 0.0
			seat=root+Vector2(16.,14.)
			p=seat+Vector2(42.-20.*grab+20.*maxf(stance_t,counter_t),12.+12.*grab-10.*counter_t)
			f.angle=.12+.22*grab-.20*counter_t
			dims*=1.08+.16*counter_t+.08*stance_t
			f.mount=p
			var xf_br:=image_frame(f,p)
			f.port=outlet(f,xf_br,dims)+Vector2(16.,0.)
			draw_branches(c,f,xf_br,dims,flesh_b,false)
			draw_sprite(c,f,xf_br,dims,tint)
			CoupledVfx.draw_briar_vfx(c,f,p,dims,counter_t,stance_t,w,quiet,debris)
			return
