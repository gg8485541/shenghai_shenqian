extends "res://arena.gd"
const ArmFusion=preload("res://arm_fusion.gd")
const RoomEnemyDraw=preload("res://enemy_draw.gd")
const RoomDepthStage=preload("res://depth_stage.gd")
var arm_frames:Dictionary={}
var arm_actions=preload("res://arm_actions.gd").new()
var _room_enemy=null
var _room_stage=null
var _room_bg:Sprite2D=null
var _room_bg_mat:ShaderMaterial=null
const Circuit=preload("res://circuit.gd")
const BenchCompare=preload("res://bench_compare.gd")
const EMBER=Color("ff9742")
const ROSE=Color("ff5074")
const LIME=Color("c4ec84")
const ENEMY=Vector2(1060,659)
const HERO=Vector2(295,659)
var diver=preload("res://diver.gd").new()
const AberrationDraw=preload("res://aberration_draw.gd")
const AberrationRig=preload("res://aberration_rig.gd")
const BodyRig=preload("res://body_rig.gd")
const BodyInstall=preload("res://body_install.gd")
const STRIDE_MODEL_UNITS:=78.0/0.56
const VfxDraw=preload("res://vfx_draw.gd")
const UiChrome=preload("res://ui_chrome.gd")
var combat_rig:Node2D=null
var body_rig=null
var body_install=BodyInstall.new()
var _last_body_parts:Array=[]
var hero_move_x:float=0.0
var hero_entry_x:float=0.0
var hero_walk:float=0.0
var hero_walk_phase:float=0.0
var _hero_prev_anchor_x:float=HERO.x
var _hero_has_prev_x:bool=false
const ORDER=[5,0,4,2,1,3]
const TYPES=["主臂","副臂","躯干","头部","背部","下肢"]
const HELP=[
	["贯穿敌阵，对每个目标施加 3 层灼烧。","用肉钻破甲可触发蜂巢追击。"],
	["斩击叠加 3 层流血，达到 5 层追加全排贯穿。","达到 8 层时消耗流血，发动收割并回复生命。"],
	["获得护膜并进入反击姿态，持续 3.8 秒。","受击触发反锯，并使其他器官提前冷却。"],
	["拖拽后排，造成流血并施加 2.5 秒易伤。","回复生命，主臂冷却缩短 1.2 秒。"],
	["引爆所有敌人的灼烧，再施加 1 层灼烧。","成功引爆时，其他灼烧器官冷却缩短 2 秒。"],
	["释放 2 只血虱，流血目标死亡时储卵。","每次消耗至多 4 枚卵，每枚额外释放 1 只。"],
	["标记当前目标 4 秒，提升 50% 破韧效果。","标记期间目标受到的伤害提高 25%。"],
	["发射 6 枚追踪微弹。","每层灼烧追加 1 枚，最多发射 14 枚。"],
	["震击前排，附加 2 层灼烧。","独立出手时，主臂冷却缩短 1.5 秒。"],
	["跳向后排，施加 3 层流血并拖拽目标。","向副臂发送立即就绪的信号。"]
]
var parts=Circuit.FIRE.duplicate()
var pairs=true
var wired=true
var tags_on=true
var offset_ticks=50
var slow=false
var feed=[]
var trails=[]
var bolts=[]
var skill_vfx=[]
var frame_skills: Array = []
var hero_feet := HERO
var warning_priority := false
var damage_detail:=1

func apply_vfx_prefs(prefs):
	super.apply_vfx_prefs(prefs)
	if prefs!=null:damage_detail=prefs.damage_detail

var banner=""
var beats=[]
var training=0
var practice_session=false
var replay_pos=0
var camera=Vector2.ZERO
var accent=EMBER
var last_target=0
var ended=-1.0
var custom=false
var playback=null
var replay_end=0
var saved_time=0.0
var saved_pause=false
var saved_ended=-1.0
var focus_history=[]
var release_history={}
var lab_applied=false
var loadout={}
var lab_auto_policy={}
var lab_parts=[]
var lab_seeds:Dictionary={}
var lab_heart:String="heart_embryo"
var lab_skeleton:String="humanoid"
var lab_aberration_tier:int=0
var dev_enabled:bool=not ProjectSettings.get_setting("application/config/production_build",false)
var dev_panel:bool=false
var dev_slot:int=0
var dev_preset_idx:int=-1
var dive_saved=false
var dive_lines=[]
var bench_summary=""
var bench_dur=12

func replay():
	if playback!=null:
		finish_replay()
		return
	if d.clock<30:return
	playback=d
	saved_time=time
	saved_pause=paused
	saved_ended=ended
	replay_end=d.clock
	d=Circuit.new(parts,wired,pairs,offset_ticks,training,tags_on,playback.effects,playback.gene_seeds,playback.heart)
	_configure_training_dummies()
	time=0.0
	ended=-1
	paused=false
	bank=0
	delay=0
	clear_effects()
	while d.clock<replay_end-300:
		step_model()
	d.pulse.connect(receive)
	d.vfx_pulse.connect(receive_vfx)

func clear_effects():
	sound.stop_all()
	events.clear()
	trails.clear()
	feed.clear()
	beats.clear()
	nums.clear()
	sparks.clear()
	bolts.clear()
	skill_vfx.clear()
	shake=0

func finish_replay():
	if playback==null:return
	d=playback
	playback=null
	paused=saved_pause
	time=saved_time
	ended=saved_ended
	bank=0
	delay=0
	clear_effects()

func step_model():
	if playback==null:
		focus_history.append([d.focus,d.manual_focus])
	else:
		d.focus=focus_history[d.clock][0]
		d.manual_focus=focus_history[d.clock][1]
		if release_history.has(d.clock):d.discharge()
	d.tick()


func _setup_room_stage():
	_room_enemy=RoomEnemyDraw.new()
	_room_stage=RoomDepthStage.new()
	if DisplayServer.get_name()=="headless":
		return
	if _room_stage.load_planes(RoomDepthStage.BELL):
		_room_bg=Sprite2D.new()
		_room_bg.centered=false
		_room_bg.show_behind_parent=true
		_room_bg.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_room_bg_mat=ShaderMaterial.new()
		_room_bg_mat.shader=RoomDepthStage.SHADER
		_room_stage.bind_planes(_room_bg_mat,_room_stage.planes[0],3)
		_room_bg_mat.set_shader_parameter("grade",true)
		_room_bg_mat.set_shader_parameter("layered",false)
		_room_bg_mat.set_shader_parameter("exposure",0.88)
		_room_bg_mat.set_shader_parameter("shadow_lift",0.05)
		_room_bg_mat.set_shader_parameter("contrast",1.06)
		_room_bg_mat.set_shader_parameter("saturation",0.84)
		_room_bg_mat.set_shader_parameter("haze_color",Vector3(0.11,0.16,0.17))
		_room_bg_mat.set_shader_parameter("haze_strength",0.18)
		_room_bg_mat.set_shader_parameter("vignette",0.30)
		_room_bg_mat.set_shader_parameter("top_hud_dim",0.34)
		_room_stage.animate(_room_bg_mat,0.0,true)
		_room_bg.texture=_room_stage.planes[0]
		_room_bg.scale=Vector2(1600.0,900.0)/_room_bg.texture.get_size()
		_room_bg.material=_room_bg_mat
		add_child(_room_bg)
	else:
		var env=Vault.new()
		add_child(env)
		env.show_behind_parent=true

func _ready():
	setup_stage(false)
	_setup_room_stage()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	practice_session=get_tree().get_meta("practice",false)
	get_tree().remove_meta("practice")
	var dev_sb=get_tree().get_meta("dev_sandbox",false)
	get_tree().remove_meta("dev_sandbox")
	if practice_session:training=1
	if dev_sb:training=3
	for arg in OS.get_cmdline_user_args():
		if arg=="--blood":
			parts=Circuit.BROOD.duplicate()
			offset_ticks=0
		if arg=="--single":training=1
		if arg=="--no-sync":pairs=false
		if arg.begins_with("--shot="):
			tick_capture=int(arg.get_slice("=",1))
			sound.muted=true
	apply_lab_loadout()
	reset()
	_set_bgm_pause_duck(false)
	_play_bgm("reef",0.8,-7.5)

func apply_lab_loadout():
	var lab=Lab.new(Lab.SAVE,lab_persist())
	lab.load_save()
	use_loadout(lab)

func use_loadout(lab):
	if lab.data.organs.is_empty():return
	var want=lab.circuit_parts()
	for arg in OS.get_cmdline_user_args():
		if arg=="--blood":return
	loadout=lab.combat_effects()
	lab_auto_policy=lab.data.get("auto_policy",{}).duplicate(true)
	lab_seeds=lab.data.get("gene_seeds",{}).duplicate(true)
	lab_heart=str(lab.data.get("heart","heart_embryo"))
	lab_skeleton=lab.current_skeleton()
	lab_aberration_tier=lab.aberration_tier()
	lab_parts=want.duplicate()
	parts=want
	offset_ticks=50 if parts[0]==0 and pairs else 0
	lab_applied=true

func save_dive(won):
	if dive_saved or practice_session:return
	dive_saved=true
	var lab=Lab.new(Lab.SAVE,lab_persist())
	lab.load_save()
	lab.record_dive_end(won)
	dive_lines=lab.data.report.duplicate()

func _configure_training_dummies():
	if training==3 and d!=null and d.targets.size()>=3:
		d.targets[0].row=0
		d.targets[1].row=0
		d.targets[2].row=1
		d.targets[2].shell=80
		d.targets[2].max_shell=80

func reset():
	playback=null
	dive_saved=false
	focus_history.clear()
	release_history.clear()
	sound.stop_all()
	d=Circuit.new(parts,wired,pairs,offset_ticks,training,tags_on,loadout if lab_applied else {},lab_seeds if lab_applied else {},lab_heart if lab_applied else "heart_embryo")
	_configure_training_dummies()
	if lab_applied and not lab_auto_policy.is_empty():
		d.auto_policy=lab_auto_policy.duplicate(true)
	d.pulse.connect(receive)
	d.vfx_pulse.connect(receive_vfx)
	accent=EMBER if parts[2]==4 else (ROSE if parts[2]==5 else G)
	custom=parts!=Circuit.FIRE and parts!=Circuit.BROOD
	events.clear()
	arm_frames.clear()
	arm_actions.released=false
	sparks.clear()
	feed.clear()
	trails.clear()
	bolts.clear()
	skill_vfx.clear()
	nums.clear()
	beats.clear()
	shake=0
	delay=0
	bank=0
	time=0
	replay_pos=0
	ended=-1
	paused=false
	hero_move_x=0.0
	hero_entry_x=0.0
	hero_walk=0.0
	hero_walk_phase=0.0
	_hero_prev_anchor_x=HERO.x
	_hero_has_prev_x=false
	_sync_install_on_part_change()
	queue_redraw()

func _body_rig_active(skel:String,seeds:Dictionary)->bool:
	if body_rig==null:
		body_rig=BodyRig.new()
		body_rig.load_body()
	return body_rig.is_ready() and skel=="humanoid" and str(seeds.get("frame","")) not in ["seed_fetal_coil","seed_chitin_limb"]

func _sync_install_on_part_change(force_replay:bool=false):
	if parts.size()<6:
		return
	if _last_body_parts.size()<6 and not force_replay:
		_last_body_parts=parts.duplicate()
		for slot in 6:
			body_install.start(slot,int(parts[slot]),false,0.0,true)
		return
	var delay:=0.0
	for slot in [2,4,5,1,0,3]:
		var cur_id:=int(parts[slot])
		var prev_id:=int(_last_body_parts[slot]) if slot<_last_body_parts.size() else -1
		if force_replay or cur_id!=prev_id:
			var play:=cur_id>=0
			body_install.start(slot,cur_id,play,delay,true)
			if play:delay+=0.095
	_last_body_parts=parts.duplicate()

func play_body_install():
	_sync_install_on_part_change(true)

func preset(n):
	lab_applied=false
	parts=(Circuit.FIRE if n==0 else Circuit.BROOD).duplicate()
	offset_ticks=50 if n==0 and pairs else 0
	reset()

# 重抓从当前位移接续。每个目标有自己的起点，换波或换房不复用。
func _pull_weight(i:int)->float:
	var motion:Dictionary=events.get("pull_"+str(i),{})
	if motion.is_empty() or not is_same(motion.unit,d.targets[i]):return 0.0
	var age:float=time-motion.at
	if age<0.0 or age>=0.66:return 0.0
	var peak:=lerpf(float(motion.start),1.0,smoothstep(0.065,0.235,age))
	return peak*(1.0-smoothstep(0.29,0.66,age))

func _pull_pos(i:int,base:Vector2)->Vector2:
	var weight:=_pull_weight(i)
	if weight<=0:return base
	var back:=int(d.targets[i].get("row",1))==1
	var distance:=minf(178.0 if back else 105.0,maxf(0.0,base.x-635.0))
	return base+Vector2(-distance,38 if back else -14)*weight

func drone_pos():
	if not d.active(1):return Vector2(1370,465)
	return _pull_pos(1,Vector2(1370,498+17*sin(time*3)))

func point(i):
	if training==3 and d!=null and d.targets.size()>=3:
		if i==0:return ENEMY-Vector2(0,172)
		if i==1:return _pull_pos(1,Vector2(1215,575))
		return _pull_pos(2,Vector2(1375,455+10.0*sin(time*2.6)))
	return drone_pos() if i==1 else ENEMY-Vector2(0,172)

func callout(message,weight):
	if ago("banner")>.64 or weight>=events.get("weight",0):
		banner=message
		events.weight=weight
		events.banner=time

func damage_offset(_target,index):
	return Vector2(-90+78*index,-98-32*index)

const CultureFx=preload("res://culture_attachment.gd")

func receive_culture(action:String,slot:int,target:int,segments:int):
	CultureFx.record(self,action,slot,target,segments)

func receive(kind,src,dst,value,label):
	# The donor pods own these shots. Do not also launch a salvo from the back.
	if kind=="rocket" and src==1 and label=="追猎导弹藤":
		sound.play_at("click",hero_feet.x,-4.,1.,1)
		return
	var col=accent
	if kind=="damage":
		var k="hit"+str(dst)
		var merge_time:float=[0.56,0.36,0.22][damage_detail]
		var unit=d.targets[dst]
		if ago(k)<merge_time and events.has(k+"idx") and is_same(events[k+"idx"][7],unit):
			var old=events[k+"idx"]
			old[5]+=value
			old[1]="−"+str(old[5])
			old[4]=old[5]>=32
			old[8]=time
			return
		events[k]=time
		var where=point(dst)
		var index=int(events.get(k+"lane",0))
		events[k+"lane"]=(index+1)%3
		var offset=damage_offset(dst,index)
		var item=[where+offset,"−"+str(value),accent if src>=0 else G,time,value>=32,value,dst,unit,time]
		nums.append(item)
		events[k+"idx"]=item
		burst(where,10,col,305,.2)
		return
	if kind=="weapon":
		var target_slot:int=d.rear() if value==0 and d.effects.get(src,{}).get("weapon","") in ["rail","repeater","hook","frost"] else dst
		var target_key:="fusion_target"+str(src)
		events.erase(target_key)
		if target_slot>=0 and target_slot<d.targets.size():
			events[target_key]={"index":target_slot,"hit":value>0,"point":point(target_slot)}
		events["weapon_start"+str(src)]=d.clock
		events["weapon_flash"+str(src)]=time
		events["weapon_counter"+str(src)]=value>0
		if value==0 and src>=0 and src<d.weapon_ready.size():
			events["weapon_dur"+str(src)]=maxi(1,int(d.weapon_ready[src])-d.clock)
	if kind=="passive" and src in [0,4] and d.ids[src]==39:
		events["slot"+str(src)]=time
		events["arm_cast_tick"+str(src)]=d.clock
	if kind=="cast":
		events["slot"+str(src)]=time
		events["arm_cast_tick"+str(src)]=d.clock
		events["type"+str(src)]=dst
		var id=d.ids[src]
		if id<0:
			if src==0:
				events["use_claw"]=time
				last_target=d.victim()
				shake=maxf(shake,3.5)
				delay=maxf(delay,.025)
				sound.play("claw",-9,1.15,-0.35,1)
			return
		# A second main arm on the spine must not trigger the front arm's dash.
		if src!=4 or Circuit.Registry.slot_of(id)!=0:events["use"+str(id)]=time
		if src==0 and id in [0,1]:
			last_target=d.victim()
			shake=maxf(shake,6)
			delay=maxf(delay,.036)
		elif src==0:
			last_target=d.victim()
			shake=maxf(shake,5.2)
			delay=maxf(delay,.030)
		var cue:Dictionary=Sound.organ_cast_cue(id)
		sound.play(str(cue.key),float(cue.vol),float(cue.pitch),-0.35,1)
		return
	events[kind]=time
	if kind=="suture":events.suture_gain=d.last_suture_gain
	if kind=="growth":
		feed.push_front([label,time,LIME])
		if feed.size()>3:feed.pop_back()
		callout(label,1)
		burst(point(dst),9,LIME,240)
		if "双生" in label:
			events["twin"+str(src)]=time
			events["echo_target"+str(src)]=dst
		if "撕裂" in label:
			events.rend=time
			events.rend_target=dst
		return
	if kind in ["link","resonate","egg"]:
		var wire_color=A if kind=="link" else (LIME if kind=="egg" else EMBER)
		var index=trails.size()
		var from_time=maxf(time,events.get("next",0))
		from_time=minf(from_time,time+.39)
		events.next=from_time+.105
		trails.append([src,dst,from_time,wire_color,value])
		beats.append([from_time,1.0+.14*(index%4),"link"])
		feed.push_front([label,time,wire_color])
		if feed.size()>3:feed.pop_back()
	match kind:
		"pair","blast","reap","ignite","moon":
			if kind=="blast" and src==2:sound.play("steam_vent",-5.0,1.0,-0.35,2)
			var heavy=kind!="moon"
			callout(label,3 if kind in ["pair","blast","reap"] else 2)
			shake=maxf(shake,17 if heavy else 8)
			delay=maxf(delay,.106 if heavy else .052)
			sound.play_at("reverse" if kind in ["reap","moon"] else "pierce",_safe_target_x(dst),-5,.82 if heavy else 1.21,2 if heavy else 1)
			burst(point(0),55,col,663,.19)
		"rocket","swarm":
			var bug=kind=="swarm"
			if bug:callout(label,2)
			# 追踪齐射末两发已由 hive_heavy 绘制，保留音效节拍。
			var normal_count:int=value-2 if not bug and d.branch_is(4,"hive_seeker_salvo") else value
			for j in value:
				var start=time+j*(.053 if bug else .028)
				if j<normal_count:
					var target:int=d.rear() if not bug and j%2 and d.branch_is(4,"row_sweep") else dst
					bolts.append([d.clock*.01+start-time,bug,j,target,.38+.035*(j%4)])
				if j%2==0:beats.append([start,.96+.095*(j%5),"spore" if bug else "click"])
			events[kind+"count"]=value
		"land":
			burst(point(dst),6,accent if src==2 else H,408,.25)
			shake=maxf(shake,3.4)
			sound.play_at("claw",_safe_target_x(dst),-20,1.25+randf()*.51,0)
		"guard":
			callout("盾反  ·  锯盘回击",1)
			burst(HERO-Vector2(-92,122),32,H,463)
			sound.play_at("block",HERO.x,-7,1.0,1)
		"wound":
			shake=maxf(shake,8)
			sound.play_at("wound",HERO.x,-6,1.0,1)
			num(HERO-Vector2(0,205),"−"+str(value),R)
		"kill":
			burst(point(dst),32,ROSE,370)
			sound.play_at("break",_safe_target_x(dst),-10,1.48,2)
		"crack":
			sound.play_at("break",_safe_target_x(dst),-7,1.0,2)
			callout(label,1)
		"shield_break","ward_break":
			sound.play_at("shield_break",_safe_target_x(dst),-3.5,randf_range(0.95,1.08),2)
		"interrupt","synergy_broken":
			sound.play_at("interrupt",_safe_target_x(dst),-4.0,1.0,2)
		"synergy":
			sound.play_at("buff_chime",_safe_target_x(dst),-8.0,0.92,1)
		"suture":
			sound.play_at("heal",HERO.x,-8.0,randf_range(0.96,1.06),1)
		"repair":
			burst(point(0),9,LIME,180)
			sound.play_at("heal",_safe_target_x(dst),-8.0,randf_range(0.96,1.06),1)
		"pool","pool_burn","hot_zone","ichor_furnace":
			sound.play("pool_pulse",-7.0,randf_range(0.94,1.06),0.0,1)
		"tide","death_spore","mycelial":
			sound.play("tide_pulse",-7.0,randf_range(0.94,1.06),0.0,1)
		"frost","frost_fin","frost_rail","shatter":
			sound.play_at("frost",_safe_target_x(dst),-7.0,1.18 if kind=="shatter" else 1.0,1)
		"arc","stasis":
			sound.play_at("arc",_safe_target_x(dst),-7.5,randf_range(0.95,1.10),1)
		"swarm_release","spawn","maggot":
			sound.play_at("swarm_burst",_safe_target_x(dst),-7.0,randf_range(0.92,1.08),1)
		"enemy_shield","cocoon","shell":
			sound.play_at("ward_up",_safe_target_x(dst),-9.0,0.92,1)
		"cauterize":
			sound.play_at("pierce",_safe_target_x(dst),-6.0,1.32,2)
		"mutation","overclock":
			sound.play("buff_chime",-7.0,1.10,-0.35,1)

func _safe_target_x(dst:int) -> float:
	if d!=null and dst>=0 and dst<d.targets.size():
		return point(dst).x
	return ENEMY.x

func _warning_priority() -> bool:
	return not training and d.next_hit > d.clock and d.next_hit-d.clock <= 85

func _vfx_opts() -> Dictionary:
	return {"blood_level": blood_level, "debris_on": debris_on and not warning_priority, "flash_on": flash_on, "mild_gore": mild_gore, "warning": warning_priority, "crowded":frame_skills.size()>=5}

func receive_vfx(archetype:String, element:String, src:int, dst:int, tier:int, meta:Dictionary):
	if d==null:return
	if meta.has("weapon") and meta.has("wave") and dst>=0 and dst<d.targets.size():
		var lock:Dictionary=events.get("fusion_target"+str(src),{})
		if not lock.is_empty() and meta.weapon==d.effects.get(src,{}).get("weapon","") and int(meta.wave)==0:
			lock.hit=true
			lock.point=point(dst)
		if meta.get("ritual",false) and meta.weapon=="disc" and not lock.is_empty():
			lock["disc_turn" if meta.wave==0 else "return_from"]=point(dst)
	if archetype=="pull":
		if dst>=0 and dst<d.targets.size():
			events["pull_"+str(dst)]={"unit":d.targets[dst],"at":time,"start":_pull_weight(dst)}
		return
	if archetype=="haste_arc":
		if src>=0 and src<6 and dst>=0 and dst<6 and src!=dst:
			var from_time:float=clampf(maxf(time,float(events.get("next",0.0))),time,time+0.39)
			events.next=from_time+0.08
			trails.append([src,dst,from_time,VfxDraw.element_color(element,mild_gore or blood_level<=0),1])
		return
	var src_pos:Vector2=HERO+Vector2(36.0,-150.0)
	if meta.has("from_enemy"):
		var fe:int=int(meta.get("from_enemy",-1))
		if fe>=0 and fe<d.targets.size():
			src_pos=point(fe)
	elif src>=0 and src<diver.joints.size() and diver.joints[src].length_squared()>1.0:
		src_pos=diver.joints[src]
	var dst_positions:Array=[]
	var follow:Array=[]
	if archetype in ["ward","support"] or dst<0:
		dst_positions.append(HERO+Vector2(0.0,-145.0))
	elif bool(meta.get("all",false)):
		for tj in d.targets.size():
			if d.active(tj):
				dst_positions.append(point(tj))
				follow.append(tj)
				if dst_positions.size()>=4:break
		if dst_positions.is_empty():
			dst_positions.append(point(dst if dst>=0 and dst<d.targets.size() else d.victim()))
	elif bool(meta.get("row",false)) and dst>=0 and dst<d.targets.size():
		var r_dst:int=int(d.targets[dst].get("row",1 if dst>0 else 0))
		for tj in d.targets.size():
			if d.active(tj) and int(d.targets[tj].get("row",1 if tj>0 else 0))==r_dst:
				dst_positions.append(point(tj))
				follow.append(tj)
				if dst_positions.size()>=3:break
		if dst_positions.is_empty():
			dst_positions.append(point(dst))
	else:
		var v_i:int=dst if dst>=0 and dst<d.targets.size() else d.victim()
		dst_positions.append(point(v_i))
		follow.append(v_i)
	var dur:float=0.50 if tier>=8 else (0.38 if tier==5 else (0.24 if archetype=="impact" else 0.36))
	if meta.has("ink"):dur=0.62 if meta.ink.accent else (0.43 if meta.ink.rank>=10 else 0.28)
	if meta.get("raven",false):dur=VfxDraw.Raven.LIFE
	for idx in dst_positions.size():
		var dp:Vector2=dst_positions[idx]
		var is_secondary:bool=(archetype=="impact" or meta.has("weapon") or meta.has("evo"))
		if is_secondary:
			var win:float=0.08 if archetype=="impact" else 0.07
			var merged:bool=false
			for ex in skill_vfx:
				if meta.has("ritual") or ex.meta.has("ritual") or meta.has("bow_contact") or ex.meta.has("bow_contact") or meta.has("raven") or ex.meta.has("raven"):
					if ex.src_slot!=src or ex.meta.get("weapon")!=meta.get("weapon") or ex.meta.get("wave")!=meta.get("wave"):continue
				if ex.style!=archetype or ex.elem!=element or int(ex.tier)!=tier:continue
				if ex.meta.get("motion","")!=meta.get("motion",""):continue
				if time-float(ex.t0)>=win or ex.dst_pos.distance_to(dp)>=28.0:continue
				if ex.meta.has("ink") or meta.has("ink"):
					if not (ex.meta.has("ink") and meta.has("ink")) or ex.meta.ink.id!=meta.ink.id:continue
					# Retain the leading edge of a burst. A stronger finisher may replace it.
					if ex.meta.ink.get("surface","")!=meta.ink.get("surface",""):
						ex.meta.ink.surface=meta.ink.get("surface","")
					if meta.ink.accent and not ex.meta.ink.accent:
						ex.meta=meta
						ex.dur=dur
						ex.src_pos=src_pos
						ex.t0=time
					merged=true
					break
				ex.t0=time
				merged=true
				break
			if merged:continue
		while skill_vfx.size()>=36:
			var drop_i:int=-1
			for k in skill_vfx.size():
				if int(skill_vfx[k].get("tier",0))<8:
					drop_i=k
					break
			skill_vfx.remove_at(drop_i if drop_i>=0 else 0)
		var target_id:=int(follow[idx]) if idx<follow.size() else -1
		skill_vfx.append({
			"style":archetype,
			"elem":element,
			"src_pos":src_pos,
			"src_slot":-1 if meta.has("from_enemy") else src,
			"dst_pos":dp,
			"follow":target_id,
			"unit":d.targets[target_id] if d.active(target_id) else null,
			"t0":time+float(idx)*0.03,
			"dur":dur,
			"tier":tier,
			"meta":meta,
		})
	if tier>=8 and archetype not in ["ward","impact"]:
		shake=maxf(shake,5.5)

func _process(delta):
	mouse=get_global_mouse_position()
	if not paused and not dev_panel:
		var dt=minf(delta,.066)*(.46 if playback!=null else (.36 if slow else 1.0))
		time+=dt
		body_install.advance(dt)
		if ended<0:
			var move_dir:=0.0
			if Input.is_key_pressed(KEY_RIGHT):move_dir+=1.0
			if Input.is_key_pressed(KEY_LEFT):move_dir-=1.0
			if move_dir!=0.0:
				hero_move_x=clampf(hero_move_x+move_dir*155.0*dt,-110.0,160.0)
			if hero_entry_x<0.0:
				hero_entry_x=move_toward(hero_entry_x,0.0,165.0*dt)
		var w_run:float=sin(PI*smoothstep(0.0,0.54,ago("use9")))
		var w_rush:float=sin(PI*smoothstep(0.0,0.41,ago("use1")))
		var w_stomp:float=sin(PI*clampf(ago("use8")/.39,0,1))
		var anchor_x:float=(_hero_anchor(w_run,w_rush,w_stomp)-camera).x
		var dx:float=(anchor_x-_hero_prev_anchor_x) if _hero_has_prev_x else 0.0
		_hero_prev_anchor_x=anchor_x
		_hero_has_prev_x=true
		var grounded:bool=maxf(w_run,w_stomp)<0.15
		var h_zoom:float=0.70 if current_skeleton()=="crawler" else 0.61
		var vx:float=dx/maxf(dt,0.0001)
		if grounded and absf(dx)>0.01:
			hero_walk_phase=fposmod(hero_walk_phase+(dx/(STRIDE_MODEL_UNITS*h_zoom))*TAU,TAU)
		var target_walk:=clampf(absf(vx)/115.0,0.0,1.0) if grounded else 0.0
		hero_walk=move_toward(hero_walk,target_walk,dt*8.0)
		shake=maxf(0,shake-85*dt)
		if ended<0:arm_actions.feedback(self)
		for n in range(beats.size()-1,-1,-1):
			var b=beats[n]
			if time>=b[0]:
				sound.play(b[2],-16,b[1])
				beats.remove_at(n)
		if ended<0:
			if delay>0:delay-=dt
			else:
				bank+=dt
				while bank>=.01 and delay<=0:
					step_model()
					bank-=.01
					if playback!=null and d.clock>=replay_end:
						finish_replay()
						break
					if d.over() or (training and d.clock>=6000):
						ended=time
						if not training:save_dive(d.hp>0)
						if training and not d.over():
							sound.play("bell",-8.0,1.0,0.0,1)
						elif d.hp>0:
							sound.play("victory",-4.0,1.0,0.0,2)
						else:
							sound.play("defeat",-3.5,1.0,0.0,2)
						burst(point(0),82,accent,724)
						break
					if d.clock==tick_capture:break
		while not sparks.is_empty() and time-sparks[0][2]>1.1:sparks.pop_front()
		while not nums.is_empty() and time-nums[0][3]>1.2:nums.pop_front()
		while not bolts.is_empty() and d.clock*.01-bolts[0][0]>1.2:bolts.pop_front()
		while not trails.is_empty() and time-trails[0][2]>1.4:trails.pop_front()
		for k in range(skill_vfx.size()-1,-1,-1):
			if time-float(skill_vfx[k].get("t0",0.0))>float(skill_vfx[k].get("dur",0.4))+0.12:
				skill_vfx.remove_at(k)
	if _room_stage!=null and _room_bg_mat!=null:
		if not paused:_room_stage.follow(mouse,delta)
		_room_stage.animate(_room_bg_mat,time,true)
	queue_redraw()
	if tick_capture>=0 and d.clock>=tick_capture:
		var shot=tick_capture
		tick_capture=-1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://loop%d.png"%shot))
		get_tree().quit()

func run_action(code):
	if not dev_enabled and str(code).begins_with("dev_"):return
	if playback!=null and code not in ["mute","shake","exit","home"]:
		finish_replay()
		return
	match code:
		"replay":replay()
		"fire":preset(0)
		"blood":preset(1)
		"equipped":
			if not lab_parts.is_empty():
				lab_applied=true
				parts=lab_parts.duplicate()
				offset_ticks=50 if parts[0]==0 and pairs else 0
				reset()
		"restart":reset()
		"sync":
			pairs=not pairs
			offset_ticks=50 if parts[0]==0 and pairs else 0
			reset()
		"tags":
			tags_on=not tags_on
			reset()
		"wire":
			wired=not wired
			reset()
		"delay":
			offset_ticks=(offset_ticks+10)%60
			reset()
		"dummy":
			training=1 if training==0 else (3 if training==1 else 0)
			reset()
		"dev_toggle":
			dev_panel=not dev_panel
			if dev_panel:paused=false
			queue_redraw()
		"dev_cd_reset":
			for s in 6:
				if s<d.cd.size():d.cd[s]=0
				if s<d.weapon_ready.size():d.weapon_ready[s]=0
				if s<d.passive_cd.size():d.passive_cd[s]=0
			callout("全槽位与武器 CD 已清空",2)
		"dev_dummy_shield":
			for ti in d.targets.size():
				if d.active(ti):
					d.targets[ti].shield=float(d.targets[ti].get("shield",0.0))+200.0
					d.targets[ti].shield_end=d.clock+1500
					d.targets[ti].shell=int(d.targets[ti].get("max_shell",60))
			callout("假人 +200 护盾 · 满甲壳",2)
		"dev_dummy_low_hp":
			for ti in d.targets.size():
				if d.active(ti):
					d.targets[ti].hp=maxi(1,int(d.targets[ti].maximum*0.25))
			callout("假人已设为 25% 残血（测斩杀）",2)
		"dev_dummy_hit":
			var prev_dummy:bool=d.dummy
			d.dummy=false
			d.take_player_damage(20.0)
			d.dummy=prev_dummy
			d.hp=maxi(1,int(d.hp))
			callout("模拟敌方 20 伤害攻击",2)
		"dev_full_resource":
			d.pressure=100
			d.eggs=6
			d.ichor=maxf(d.ichor,55.0)
			callout("满压 100% · 6虫卵 · 55圣膏",2)
		"dev_part_prev":_dev_cycle_part(-1)
		"dev_part_next":_dev_cycle_part(1)
		"dev_b3":_dev_cycle_branch(3)
		"dev_b5":_dev_cycle_branch(5)
		"dev_b8":_dev_cycle_branch(8)
		"dev_wep_prev":_dev_cycle_weapon(-1)
		"dev_wep_next":_dev_cycle_weapon(1)
		"dev_wep_clear":_dev_set_weapon("")
		"dev_wevo3":_dev_cycle_weapon_evo(3)
		"dev_wevo5":_dev_cycle_weapon_evo(5)
		"dev_heart_next":_dev_cycle_heart()
		"dev_skel_next":_dev_cycle_skeleton()
		"dev_ab_next":
			lab_aberration_tier=(lab_aberration_tier+1)%4
			lab_applied=true
			queue_redraw()
		"pause":
			paused=not paused
			replay_pos=0
			_set_bgm_pause_duck(paused)
		"slow":slow=not slow
		"target":
			if not training:
				if not d.manual_focus:
					d.focus=1
					d.manual_focus=true
				elif d.focus==1:d.focus=0
				else:d.manual_focus=false
		"release":
			if ended>=0:reset()
			elif paused:
				paused=false
				_set_bgm_pause_duck(false)
			elif d.discharge():
				release_history[d.clock]=true
			else:sound.play("ui_deny",-12.0)
		"bench_cmp":
			bench_dur=45 if bench_dur==12 else 12
			var res_c:Dictionary=BenchCompare.run_compare(parts,loadout if lab_applied else {},0,"boss",bench_dur,"heart_embryo",{},lab_auto_policy,42)
			var rlist:Array=res_c.get("fail_reasons",[])
			var rnote:String=(" · "+str(rlist[0])) if not rlist.is_empty() else ""
			bench_summary="%ds主臂对照：直伤%d / 队友%+d / 挡伤%+.0f%s"%[bench_dur,int(res_c.direct_dmg),int(res_c.team_boost_dmg),float(res_c.blocked_delta),rnote]
			queue_redraw()
		"old":get_tree().change_scene_to_file("res://arena.tscn")
		"lab":get_tree().change_scene_to_file("res://lab.tscn")
		"mute":command("mute")
		"shake":command("shake")
		"older":replay_pos=mini(replay_pos+6,maxi(0,d.history.size()-1))
		"newer":replay_pos=maxi(0,replay_pos-6)
		"exit":get_tree().quit()
		"home":command("home")
		_:
			if code.begins_with("dev_preset_"):
				_dev_load_preset(int(code.substr(11)))
			elif code.begins_with("dev_slot_"):
				dev_slot=clampi(int(code.substr(9)),0,5)
				queue_redraw()
			elif code.begins_with("swap"):
				var s=int(code.substr(4))
				if parts[s]<0:
					parts[s]=Circuit.FIRE[s]
				else:
					if Circuit.FIRE[s]==Circuit.BROOD[s]:return
					parts[s]=Circuit.BROOD[s] if parts[s]==Circuit.FIRE[s] else Circuit.FIRE[s]
				offset_ticks=50 if parts[0]==0 and pairs else 0
				reset()
				paused=true

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if dev_enabled and event.keycode==KEY_F9:
			run_action("dev_toggle")
			return
		if dev_panel and event.keycode==KEY_ESCAPE:
			dev_panel=false
			queue_redraw()
			return
		if event.keycode==KEY_3:run_action("equipped")
		var keys={KEY_1:"fire",KEY_2:"blood",KEY_R:"restart",KEY_B:"replay",KEY_TAB:"target",KEY_SPACE:"release",KEY_ESCAPE:"pause",KEY_P:"pause",KEY_C:"sync",KEY_L:"wire",KEY_G:"tags",KEY_M:"mute",KEY_F:"shake",KEY_F1:"old",KEY_F2:"lab",KEY_D:"dummy",KEY_S:"slow",KEY_O:"delay",KEY_Q:"exit",KEY_T:"dev_cd_reset",KEY_H:"dev_dummy_shield",KEY_K:"dev_dummy_low_hp",KEY_J:"dev_dummy_hit",KEY_U:"dev_full_resource"}
		if event.keycode in keys:run_action(keys[event.keycode])
	if event is InputEventJoypadButton and event.pressed:
		var pad={JOY_BUTTON_A:"release",JOY_BUTTON_START:"pause",JOY_BUTTON_X:"restart",JOY_BUTTON_Y:"target",JOY_BUTTON_LEFT_SHOULDER:"fire",JOY_BUTTON_RIGHT_SHOULDER:"blood"}
		if event.button_index in pad:run_action(pad[event.button_index])
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			var p=get_global_mouse_position()
			for name_id in buttons:
				if buttons[name_id].has_point(p):
					run_action(name_id)
					return
			if not paused and not dev_panel and playback==null:
				if training==3:
					for ti in mini(3,d.targets.size()):
						if p.distance_to(point(ti))<(180 if ti==0 else 105):
							d.focus=ti
							d.manual_focus=true
							return
				elif not training:
					if p.distance_to(drone_pos())<118:
						d.focus=1
						d.manual_focus=true
					elif p.distance_to(point(0))<200:
						d.focus=0
						d.manual_focus=true
		elif paused:run_action("older" if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else "newer")
func insect(pos,r,shade,flap):
	draw_set_transform(pos,0,Vector2.ONE*r)
	for side in [-1,1]:
		for z in 3:
			var root=Vector2(0,4+z*9)
			var leg=Vector2(side*(25+flap*6),-17+z*23)
			ln(root,leg,I,7)
			ln(leg,leg+Vector2(11*side,21),G,3)
	disc_body(shade)
	draw_set_transform(U)

func disc_body(shade):
	disk(U,25,I)
	ring(U,22,BR,4)
	core(U,13,shade)
	for s in [-1,1]:
		shape([s*5,-22,s*22,-38,s*16,-8],IVORY)

func cord(a,b,height,tint,width,energy):
	var points=PackedVector2Array()
	for j in 49:
		var f=j/48.0
		points.append(a.lerp(b,f)-Vector2(0,sin(f*PI)*height))
	draw_polyline(points,I,width+3,true)
	draw_polyline(points,tint,width,true)
	if energy>=0:draw_polyline(points,tint.lightened(.52),1,true)
	if energy>=0:
		var bead=a.lerp(b,energy)-Vector2(0,sin(energy*PI)*height)
		glow(bead,34,Color(tint,.76))
		disk(bead,5,P)

# 大面积冲击波和爆炸先画，保留敌我轮廓和前景的命中反馈。
func _hero_anchor(run:float,rush:float,stomp:float)->Vector2:
	if parts[0]==1 and _slot_weapon_id(0)=="gun":rush=0.
	var brace:=1.0-smoothstep(0.36,0.64,ago("use3"))
	var step_in:=0.0
	if parts.size()>0 and parts[0] in [-1,10,11,14,15,17,39]:
		var a0:float=ago("slot0")
		if a0>=0.0 and a0<0.48:
			step_in=22.0*sin(PI*clampf(a0/0.48,0.0,1.0))
	var advance:=maxf(maxf(218.0*rush,114.0*run),step_in)*(1.0-0.66*brace)
	return HERO+camera+Vector2(advance+hero_move_x+hero_entry_x,-maxf((92.0-40.0*brace)*run,42.0*stomp))

func _suture_motion(front:bool):
	var age:float=ago("suture")
	if age<0 or age>=1.05 or warning_priority:return
	var restored:float=events.get("suture_gain",0.)
	if restored<=0.:return
	var power:float=VfxDraw.motion.envelope(age,0.,.14,.53,1.05)
	var detail:bool=debris_on and flash_on and frame_skills.size()<5
	var strength:=lerpf(.64,1.,clampf(restored/maxf(1.,float(d.max_hp)*.12),0.,1.))
	if not flash_on:strength*=.52
	if arm_frames.size()>=3 or frame_skills.size()>=5:strength*=.68
	ArmFusion.CoupledVfx.suture(self,hero_feet,age,power*strength,front,detail)

func draw_ground_fx():
	_prepare_body()
	_suture_motion(false)
	if d.get("mastery")!=null:
		preload("res://trio_ink.gd").behind(self,d,hero_feet,warning_priority or frame_skills.size()>=5)
	var g_opts:=_vfx_opts()
	g_opts["arm_frames"]=arm_frames
	VfxDraw.draw_battlefield_zones(self,d,hero_feet,diver.joints,time,"ground",g_opts)
	VfxDraw.draw_skill_fx(self,frame_skills,time,g_opts,"ground")
	var show_debris = debris_on and not warning_priority and frame_skills.size()<5
	var strength = 0.56 if warning_priority else (0.76 if frame_skills.size()>=4 else 1.0)
	var det=flash("ignite",.52)
	if det>0:
		for j in 2:
			var p=point(0)+Vector2(82*sin(j*3.1+1.0),42*cos(j*2.4))
			VfxDraw.draw_blast_burst(self,p,det,EMBER,225.0,show_debris and j==0,flash_on,strength)
	var cleave=maxf(flash("blast",.72),flash("reap",.57))
	if cleave>0:
		var p=point(0)
		var is_reap=flash("reap",.57)>=flash("blast",.72)
		VfxDraw.draw_blast_burst(self,p,cleave,ROSE if is_reap else accent,314.0,show_debris,flash_on,strength,"blood" if is_reap and blood_level>0 and not mild_gore else "fire")
	if ago("use8")<.38:
		VfxDraw.draw_ground_shock(self,HERO,ago("use8")/.38,EMBER)

	arm_actions.draw(self,_battle_pose,true)

func draw_targets():
	if _room_enemy==null:_room_enemy=RoomEnemyDraw.new()
	var loss=smoothstep(0,.91,time-ended) if ended>=0 and not training and d.hp>0 else 0
	var bosspos=ENEMY+Vector2(80,454)*loss+camera
	var high=d.targets[0]
	var main=point(0)+camera
	var lunge=flash("wound",.41)+flash("guard",.41)
	bosspos.x-=lunge*108
	main.x-=lunge*108
	var rem=d.next_hit-d.clock
	var warning=clampf(1-rem/115.0,0,1) if not training else 0
	draw_ground_fx()
	if training==3 and d.targets.size()>=3:
		for ti in [1,2]:
			if not d.active(ti):continue
			var q=point(ti)+camera
			var t_u=d.targets[ti]
			var tint=Color("7bd3d6") if ti==1 else LIME
			var hit_ti:float=flash("hit"+str(ti),.16)
			if ti==1:
				_room_enemy.draw_crab(self,t_u,q+Vector2(0,10),0.52,time,hit_ti,0.0)
			else:
				_room_enemy.draw_split_reef(self,3,t_u,q,0.54,time,hit_ti,0.0)
			draw_set_transform(Vector2.ZERO)
			if float(t_u.get("shield",0.0))>0.0:
				ring(q,76 if ti==1 else 68,Color("8ae6ff"),3.0)
			if d.focus==ti:arc(q,88,-2.4,2.4,H,3)
			VfxDraw.draw_enemy_statuses(self,d,ti,q,0.78,time,_vfx_opts())
			var hp_r=clampf(float(t_u.hp)/maxf(1.0,float(t_u.maximum)),0.0,1.0)
			var sh_r=clampf(float(t_u.shell)/maxf(1.0,float(t_u.get("max_shell",60))),0.0,1.0)
			meter(q.x-64,q.y-96,128,7,hp_r,tint)
			meter(q.x-64,q.y-85,128,4,sh_r,G)
			txt("前排副靶" if ti==1 else "后排假人",q.x,q.y-106,18,P,1)
			var mini_s=_status_tags_for(t_u)
			if not mini_s.is_empty():
				fitted(" ".join(mini_s.slice(0,3)),q.x,q.y+96,15,H,165,1)
	elif d.active(1):
		var q=drone_pos()
		if d.targets[1].shell>0 and d.targets[1].drag<=d.clock and high.shell>0:
			cord(q,main,156,Color("8da167"),4,(d.clock%400)/400.0)
		_room_enemy.draw_split_reef(self,3,d.targets[1],q,0.58,time,flash("hit1",.16),0.0)
		draw_set_transform(Vector2.ZERO)
		VfxDraw.draw_enemy_statuses(self,d,1,q,0.72,time,_vfx_opts())
		meter(q.x-68,q.y-106,136,8,d.targets[1].hp/55.0,LIME)
		txt("修复母虫",q.x,q.y-116,20,P,1)
		if d.focus==1:arc(q,91,-2.4,2.4,H,3)
		if d.targets[1].blood:txt("血 "+str(d.targets[1].blood),q.x,q.y+99,20,ROSE,1)
	var cut_recoil:=arm_actions.recoil(self)
	var hit0:float=maxf(flash("hit0",.16),cut_recoil if flash_on else 0.)
	bosspos+=Vector2(21.,6.)*cut_recoil
	_room_enemy.draw_sentinel(self,high,bosspos+Vector2(0,-176),1.24,time,hit0,warning)
	draw_set_transform(Vector2.ZERO)
	if float(high.get("shield",0.0))>0.0:
		ring(main,128,Color("8ae6ff"),3.5)
	if training==3 and d.focus==0:
		arc(main,142,-2.4,2.4,H,3)
	if high.shell<=0:
		glow(main,52,Color(R,0.28+0.14*sin(time*8.0)))
	VfxDraw.draw_enemy_statuses(self,d,0,main,1.0,time,_vfx_opts())
	if warning>0:
		ln(HERO+Vector2(22,-44),bosspos-Vector2(30,44),Color(R,warning*.7),3)
		txt("重击   %.1f"%maxf(0,rem*.01),796,595,22,R,1)
	if lunge>0:
		ln(main,HERO-Vector2(0,125),Color(R,lunge),12*lunge)

func main_arm_detached()->bool:
	return false

func current_aberration_tier()->int:
	return lab_aberration_tier if lab_applied else 0

func current_skeleton()->String:
	return lab_skeleton if lab_applied else "humanoid"

func _status_tags_for(u:Dictionary)->Array:
	var out:Array=[]
	if int(u.get("burn",0))>0:out.append("灼烧×%d"%int(u.burn))
	if int(u.get("blood",0))>0:out.append("流血×%d"%int(u.blood))
	if int(u.get("blight",0))>0:out.append("孢蚀×%d"%int(u.blight))
	if int(u.get("frost",0))>0:out.append("霜冻×%d"%int(u.frost))
	if int(u.get("freeze_end",0))>d.clock:out.append("冻结")
	if int(u.get("stasis",0))>0:out.append("麻痹×%d"%int(u.stasis))
	if int(u.get("fragile",0))>0:out.append("脆弱×%d"%int(u.fragile))
	if float(u.get("brand_judge",0.0))>0.0 and int(u.get("brand_judge_end",0))>d.clock:out.append("审判%.0f"%float(u.brand_judge))
	if float(u.get("brand_hex",0.0))>0.0 and int(u.get("brand_hex_end",0))>d.clock:out.append("血咒%.0f"%float(u.brand_hex))
	if int(u.get("marked",0))>d.clock:out.append("锁定")
	if int(u.get("weak",0))>d.clock:out.append("易伤")
	if int(u.get("mech_vuln",0))>d.clock:out.append("机巧易伤")
	if float(u.get("shield",0.0))>0.0 and int(u.get("shield_end",0))>d.clock:out.append("护盾%.0f"%float(u.shield))
	return out

func _ensure_combat_rig()->Node2D:
	if combat_rig==null:
		combat_rig=AberrationRig.new(Vector2i(1536,780),Vector2(380.0,640.0),true)
		add_child(combat_rig)
	return combat_rig

var _battle_pose:Dictionary={}

func _prepare_body():
	# 血镰、蛙足常由抓取同时触发。用同一个重心位移，避免两个冲刺相加。
	var run:=sin(PI*smoothstep(0.0,0.54,ago("use9")))
	var rush:=sin(PI*smoothstep(0.0,0.41,ago("use1")))
	var stomp:=sin(PI*clampf(ago("use8")/.39,0,1))
	if parts[0]==1 and _slot_weapon_id(0)=="gun":rush=0.
	var hero:=_hero_anchor(run,rush,stomp)
	hero_feet=hero
	var boom=flash("blast",.84)
	var extra=flash("pair",.54)
	var thrust=smoothstep(.05,.7,maxf(flash("use0",.53),boom))
	var claw_hit=flash("use_claw",.36)
	var slash=maxf(flash("use1",.47),boom)
	if parts[0]<0:slash=maxf(slash,claw_hit)
	var blocking=parts[1]==2 and d.barrier!=null and d.clock<d.shield_end
	var ab_tier:=current_aberration_tier()
	var live_press:=clampf(d.pressure*.01,0.0,1.0)
	var pose={
		"combat":true, "arm_detached":main_arm_detached(), "stride":maxf(run,rush), "stomp":stomp, "hurt":flash("wound",.36),
		"walk":hero_walk, "walk_phase":hero_walk_phase,
		"heat":1.0 if d.clock<d.until else live_press,
		"pressure":live_press,
		"skeleton":current_skeleton(),
		"aberration_tier":ab_tier,
		"mild_gore":mild_gore or blood_level<=0,
		"eggs":d.eggs, "rocket":flash("rocket",.55), "thrust":thrust,
		"extension":640+extra*250+boom*365, "slash":slash,
		"block":1.0 if blocking else flash("guard",.28),
		"counter":flash("guard",.41), "grab":0.085*sin(PI*smoothstep(0.0,0.43,ago("use3"))),
		"slot0_age":ago("slot0"), "slot1_age":ago("slot1"), "slot2_age":ago("slot2"), "slot4_age":ago("slot4"),
		"gene_seeds":d.gene_seeds, "pustules":d.pustules
	}
	if _body_rig_active(pose.skeleton,pose.gene_seeds):
		body_rig.coat=true
		body_rig.graft_ids=parts.duplicate()
		body_rig.spec=2
		body_rig.graft.install=body_install if body_install.running else null
		pose["hunter"]=body_rig
		pose["human_legs"]=parts[5]<0
		pose["human_head"]=parts[3] not in [52,53,55,56,57]
		pose["hunter_knife"]=not pose.arm_detached and parts[0]<0
		pose["grip_preview"]=null
		if body_install.running:
			pose["install"]=body_install
			pose["install_in_draw"]=true
	if d.clock<d.until:glow(hero-Vector2(0,139),276,Color(accent,.7))
	var target=point(d.victim())
	var hero_zoom:float=0.70 if pose.skeleton=="crawler" else 0.61
	arm_frames=ArmFusion.prepare(self,pose,Circuit.ArmWeapons)
	hero=arm_actions.prepare(pose,arm_frames,hero,hero_zoom)
	hero_feet=hero
	_battle_pose=pose
	pose.zoom=hero_zoom
	pose.target=target
	if pose.arm_actions.has(1) and parts[0]<0 and pose.has("hunter"):body_rig.spec=0

func draw_body():
	var pose:=_battle_pose
	var hero:=hero_feet
	var hero_zoom:float=pose.zoom
	var target:Vector2=pose.target
	var ab_tier:int=pose.aberration_tier
	var thrust:float=pose.thrust
	var slash:float=pose.slash
	var claw_hit=flash("use_claw",.36)
	if DisplayServer.get_name()!="headless":
		var rig:=_ensure_combat_rig()
		rig.configure(parts,hero_zoom,time,target-hero,pose,d.effects,AberrationDraw.shader_params_for_tier(ab_tier))
		var hurt_f:float=float(pose.hurt)*(1.0 if flash_on else 0.45)
		var hurt_tint:=Color(1.0+hurt_f*0.55,1.0-hurt_f*0.34,1.0-hurt_f*0.38,1.0) if hurt_f>0.01 else Color.WHITE
		draw_texture(rig.get_processed_texture(),hero-rig.feet_offset,hurt_tint)
		rig.sync_joints_to(diver,hero)
	else:
		diver.draw(self,parts,hero,hero_zoom,time,target,pose,d.effects)
	arm_actions.draw(self,pose,false)
	var organ=diver.joints[0]
	var mark=flash("use6",.55)
	if mark>0:
		var end_point:Vector2=point(d.victim())
		var strength:=.62 if warning_priority or not flash_on else 1.0
		VfxDraw.draw_aim_beam(self,diver.joints[3],end_point,mark,VfxDraw.motion.HOT,time,strength)
		if flash_on and not warning_priority:
			VfxDraw.motion.star(self,end_point,VfxDraw.motion.HOT,42,mark,-.8)
			if debris_on and frame_skills.size()<5:
				VfxDraw.motion.sparks(self,end_point,ago("use6"),VfxDraw.motion.FLARE,13,mark,-.4,3.4,244)
	var clear_strength := 0.63 if warning_priority else 1.0
	if not pose.arm_actions.has(0) and not pose.arm_detached and parts[0]==0 and thrust>0 and not pose.get("bore",false):
		var t_pt=point(last_target)
		var cone_mul:=.14 if arm_frames.get(0,{}).get("rotor",false) else (.26 if arm_frames.has(0) else 1.)
		VfxDraw.draw_pierce_cone(self,organ+Vector2(36,0),(t_pt-organ).angle(),thrust,clampf(organ.distance_to(t_pt)*0.68,260.0,460.0),Color("ffd8a0"),clear_strength*cone_mul)
	elif not pose.arm_actions.has(0) and not pose.arm_detached and parts[0]==1:
		var power=maxf(slash,flash("moon",.48))
		if power>0:
			var p=point(last_target)+Vector2(-68,8)
			VfxDraw.draw_tinted_slash(self,p,power,"blood",264.0,0.0,false,mild_gore or blood_level<=0,clear_strength)
			if power>0.35 and blood_level>0 and debris_on and not warning_priority:
				var sp_pow:float=float(power) if blood_level>=2 else float(power)*0.5
				var sp_sz:float=185.0 if blood_level>=2 else 140.0
				VfxDraw.draw_hit_splatter(self,point(last_target),sp_pow,Color("ff8a96"),time*1.3,sp_sz)
	elif not pose.arm_detached and parts[0]<0 and claw_hit>0 and not (pose.arm_actions.has(1) and pose.slot1_age<.5):
		VfxDraw.draw_slash(self,point(last_target)+Vector2(-52,8),claw_hit,"steel",230.0,0.05)
	var flight_opts:=_vfx_opts()
	flight_opts.arm_frames=arm_frames
	flight_opts.zoom=hero_zoom
	flight_opts.chuck_angle=pose.get("chuck_angle",-.16)
	flight_opts.extension=pose.extension
	flight_opts.detached=pose.arm_detached
	flight_opts.hero_mid=hero_feet-Vector2(0,145)
	flight_opts["crowded"]=flight_opts.crowded or warning_priority or d.flights.size()>=6
	Circuit.ArmWeapons.draw_combat(self,d,diver.joints,flight_opts)
	CultureFx.draw(self,pose,flight_opts)
	VfxDraw.draw_organ_flights(self,d,diver.joints,time,flight_opts)
	if ago("guard")<.4 and d.effects.get(1,{}).get("sub_action","")!="molt_shell":diver.projectile(self,2,diver.joints[1].lerp(point(0),ago("guard")/.4),.19,time*16)
	for s in 2:
		var age=ago("twin"+str(s))
		if age<.32:
			var pt=point(events["echo_target"+str(s)])-Vector2(0,55)
			var echo=organ.lerp(pt,.65+age)
			if s==0:diver.projectile(self,0,echo,.18,PI-.1)
			else:diver.projectile(self,2,echo,.14,time*18)
	if ago("rend")<.32:
		var pt=point(events.rend_target)
		var rf=flash("rend",.32)
		VfxDraw.draw_slash(self,pt+Vector2(-24,0),rf,"steel",210.0,0.35)
		if debris_on and blood_level>0:
			VfxDraw.draw_hit_splatter(self,pt,rf if blood_level>=2 else rf*0.5,Color("ffd89a"),1.1,160.0 if blood_level>=2 else 120.0)

func volleys():
	for z in bolts:
		var t=(d.clock*.01-z[0])/z[4]
		if t<0 or t>1.19:continue
		var goal=point(z[3] if d.active(z[3]) else 0)+Vector2(sin(z[2]*31.0)*68,cos(z[2]*21.0)*73)
		var origin=diver.joints[2 if z[1] else 4]
		var ctrl=Vector2(576+(z[2]%5)*75,125+(z[2]%4)*52)
		if z[1]:ctrl.y=665
		var p=origin.bezier_interpolate(ctrl,ctrl,goal,minf(1,t))
		if t>=1:continue
		var prev_p=origin.bezier_interpolate(ctrl,ctrl,goal,maxf(0.0,t-0.045))
		var compact:bool=warning_priority or frame_skills.size()>=5 or bolts.size()>=6
		var mild:bool=mild_gore or blood_level<=0
		VfxDraw.draw_bolt(self,p,prev_p,bool(z[1]),time,compact,mild)
		if z[1]:insect(p,.36 if compact else .44,H if mild else ROSE,sin(time*25))
	var reap=flash("reap",.57)
	if reap>0 and reap>=flash("blast",.72):
		VfxDraw.draw_tinted_slash(self,point(0)+Vector2(-32,0),reap,"blood",276.0,-0.12,false,mild_gore or blood_level<=0,0.65 if warning_priority else 1.0)
	var opts := _vfx_opts()
	opts["arm_frames"]=arm_frames
	VfxDraw.draw_battlefield_zones(self,d,hero_feet,diver.joints,time,"overlay",opts)
	opts["joints"]=diver.joints
	opts["hero_mid"]=hero_feet-Vector2(0,145)
	VfxDraw.draw_skill_fx(self,frame_skills,time,opts,"overlay")
	_suture_motion(true)
func socket_x(i):
	return 329+ORDER.find(i)*187
func emblem(id,p,c,slot:=-1):
	disk(p,29,BLACK)
	if id<0:
		if slot==0:
			glow(p,28,Color(c,.18))
			ring(p,29,Color(G,.58),1.5)
			diver.icon(self,"claw",p,46)
		else:
			ring(p,26,Color(MUTED,.45),1.5)
			txt("◇",p.x,p.y+10,24,Color(MUTED,.65),1)
		return
	glow(p,32,Color(c,.22))
	ring(p,29,Color(G,.65),1.5)
	arc(p,26,-2.9,-.25,Color(H,.5),1)
	if id==3:
		for j in 3:arc(p+Vector2(-11+j*7,-4),12,-.6,2.12,c,3)
	else:
		diver.icon(self,"helmet" if id==6 else id,p,53 if id==0 else 48)

func slot_state(j):
	if not d.slot_active(j):return "空槽"
	if d.locked_slots.get(j,false):return "已封锁"
	if d.due[j]>=0:return "等待共振"
	if flash("slot"+str(j),.44)>.22:return ["释放","重置","追击"][int(events.get("type"+str(j),0))]
	return "%.2f s"%(d.cd[j]*.01) if d.cd[j]>0 else "就绪"

func slot_detail(j):
	if parts[j]<0:
		if j==0:
			return ["素体自带短钳，单目标基础斩击并削减敌方甲壳。","破拆敌人后可借招反打，并在实验室装入新器官替换。"]
		return ["尚未接驳器官，该槽位当前未激活。","下潜获取器官并在实验室装配后开启对应技能与管路联动。"]
	var lines:Array=[]
	if parts[j]>=0 and parts[j]<HELP.size():
		lines=HELP[parts[j]].duplicate()
	else:
		var trig_lbl:=str({"active":"主动","reaction":"反应","passive":"被动","progress":"进程"}.get(Circuit.Registry.trigger_of(parts[j]),"主动"))
		lines.append("%s  ·  %s  ·  冷却 %.1f 秒"%[Circuit.Registry.name_of(parts[j]),trig_lbl,Circuit.Registry.cd_of(parts[j])])
		var rtags:Array=Circuit.Registry.tags_of(parts[j])
		if not rtags.is_empty():
			lines.append("标签："+"、".join(rtags))
		else:
			lines.append("种族："+Circuit.Registry.race_of(parts[j]))
	if parts[j]==0 and d.effects.get(j,{}).get("branch","")=="pierce_burn_3":
		lines[0]="贯穿敌阵，对每个目标施加 6 层灼烧。"
	if parts[j]==6:lines.append("标记期间破甲可重置复眼。")
	var effect=d.effect_text(j)
	if effect!="":lines.append("强化  ·  "+effect)
	var winfo:=_slot_weapon_info(j)
	if not winfo.is_empty():
		var wfx:Dictionary=d.effects.get(j,{})
		var wlvl:=int(wfx.get("weapon_level",0))
		var wqual:=str(wfx.get("weapon_quality","white"))
		var wval:float=Circuit.ArmWeapons.power(winfo.id,wqual,wlvl)
		var wcd:float=Circuit.ArmWeapons.effective_cooldown_cs(d,winfo.id)*0.01
		var wstat:String="已封锁" if winfo.locked else ("就绪" if winfo.rem<=0 else ("剩余 %.1fs"%(winfo.rem*0.01)))
		lines.append("武器  ·  %s%s  ·  %s（冷却 %.1f 秒）"%[winfo.name,(" +%d"%wlvl if wlvl>0 else ""),wstat,wcd])
		lines.append("武装效果  ·  "+Circuit.ArmWeapons.description(winfo.id,wval))
	if d.locked_slots.get(j,false):lines.append("器官已被接管，暂时无法发动。")
	return lines

func _slot_weapon_id(j:int)->String:
	if d==null or not d.slot_active(j) or not d.effects.has(j):return ""
	if j<0 or j>=d.ids.size():return ""
	var id:=int(d.ids[j])
	if id<0:return ""
	var wid:=str(d.effects[j].get("weapon",""))
	if not Circuit.ArmWeapons.LIST.has(wid):return ""
	if not Circuit.ArmWeapons.valid(wid,j,Circuit.Registry.slot_of(id)):return ""
	return wid

func _slot_weapon_info(j:int)->Dictionary:
	var wid:=_slot_weapon_id(j)
	if wid=="":return {}
	var locked:bool=bool(d.locked_slots.get(j,false))
	var rem:int=maxi(0,int(d.weapon_ready[j])-d.clock) if j<d.weapon_ready.size() else 0
	var eff_cd:int=maxi(1,Circuit.ArmWeapons.effective_cooldown_cs(d,wid))
	var dur:int=maxi(1,int(events.get("weapon_dur"+str(j),eff_cd)))
	if rem>dur:dur=rem
	var ratio:float=1.0 if rem<=0 else clampf(1.0-float(rem)/float(dur),0.0,1.0)
	var w_flash:float=flash("weapon_flash"+str(j),.44)
	var is_counter:bool=bool(events.get("weapon_counter"+str(j),false))
	var state:String
	if locked:state="封锁"
	elif w_flash>.25:state="反击" if is_counter else "发动"
	elif rem<=0:state="就绪"
	else:state="%.1fs"%(rem*.01)
	var item:Array=Circuit.ArmWeapons.LIST[wid]
	return {
		"id":wid,
		"name":str(item[1]),
		"color":Color(str(item[3])),
		"rem":rem,
		"dur":dur,
		"ratio":ratio,
		"locked":locked,
		"flash":w_flash,
		"counter":is_counter,
		"state":state,
	}

func _draw_weapon_subbar(x:float,info:Dictionary):
	var locked:bool=info.locked
	var w_col:Color=info.color
	var w_flash:float=info.flash
	rect(x-74,838,148,29,Color("071015d8"))
	if w_flash>0 and not locked:
		rect(x-74,838,148,29,Color(w_col,w_flash*.24))
	rect(x-74,838,148,1,Color(MUTED,.35) if locked else Color(w_col,.38+w_flash*.55))
	var badge_p:=Vector2(x-59,852.5)
	disk(badge_p,11.0,BLACK)
	var ring_col:Color=Color(MUTED,.45) if locked else (w_col if (info.rem<=0 or w_flash>0) else Color(w_col,.48))
	ring(badge_p,11.0,ring_col,1.4)
	Circuit.ArmWeapons.draw_icon(self,info.id,badge_p,0.36,-0.35)
	fitted(info.name,x-43,851,13,Color(MUTED,.8) if locked else P,66,0)
	var state_col:Color=MUTED if locked else (w_col.lightened(.28) if (w_flash>.25 or info.rem<=0) else P)
	txt(info.state,x+70,851,13,state_col,2)
	gauge(x-42,858,112,4,info.ratio,MUTED if locked else w_col)

func slot_color(j):
	if parts[j]<0:return G if j==0 else MUTED
	return accent if parts[j] in [0,1,4,5,8,9] else A

func hovered_slot():
	for j in 6:
		if Rect2(socket_x(j)-88,732,176,144).has_point(mouse):return j
	return -1

func show_slots():
	hud_band(696,204,Color("13262c"),Color("050c10"))
	rect(0,696,1600,2,G)
	rect(0,701,1600,1,Color(G,.34))
	var hovered=hovered_slot()
	for j in 6:
		var x=socket_x(j)
		var id=parts[j]
		var is_active=d.slot_active(j)
		var max_cd=d.slot_cd_max(j)
		var f=clampf(1.0-float(d.cd[j])/float(max_cd),0.0,1.0) if (is_active and max_cd>0) else 0.0
		var active_f=flash("slot"+str(j),.44)
		var c=slot_color(j)
		var bright=active_f>0 or hovered==j
		var winfo:=_slot_weapon_info(j)
		var card_rect:=Rect2(x-88,732,176,144)
		if UiChrome.has_ui():
			var ctint:=Color(1.20,1.14,1.02,1.0) if (bright and is_active) else (Color(0.68,0.68,0.70,0.92) if not is_active else Color.WHITE)
			UiChrome.draw_nine_slice(self,"slot_card_frame",card_rect,22.0,0.22,ctint)
			if active_f>0 and is_active:
				rect(x-76,744,152,120,Color(c,active_f*0.16))
		else:
			var edge=c if bright else (Color("423b32") if not is_active else Color("6d604b"))
			cut(x-88,732,176,144,I.lerp(c,(.01 if not is_active else .05)+active_f*.14),edge,10)
		if bright and is_active:glow(Vector2(x,798),112,Color(c,.28),.81)
		if winfo.is_empty():
			emblem(id,Vector2(x-42,779),c,j)
			txt(TYPES[j],x+6,765,16,G if is_active else Color(MUTED,.75))
			txt(d.slot_short(j) if is_active else "未接驳",x+5,796,25 if is_active else 20,P if is_active else Color(MUTED,.8))
			gauge(x-68,817,136,6,f,c)
			txt(slot_state(j),x,858,22,c if bright or f>=1 else (P if is_active else Color(MUTED,.75)),1)
		else:
			emblem(id,Vector2(x-44,773),c,j)
			txt(TYPES[j],x+4,760,15,G if is_active else Color(MUTED,.75))
			fitted(d.slot_short(j),x+4,788,23,P,76,0)
			gauge(x-68,807,136,5,f,c)
			txt(slot_state(j),x,832,17,c if bright or f>=1 else P,1)
			_draw_weapon_subbar(x,winfo)
		disk(Vector2(x,732),6,G if j in [5,0] and pairs and d.pair() else M)
	if d.pair() and pairs:
		cord(Vector2(socket_x(5),733),Vector2(socket_x(0),733),21,G,2,1-flash("pair",.6) if ago("pair")<.6 else -1)
	if wired or tags_on:
		var paths=[]
		if wired and parts[5]==8:paths.append([5,0])
		elif wired and parts[5]==9 and d.slot_active(1):paths.append([5,1])
		if wired and (parts[0]==0 or parts[2]==5) and d.slot_active(4):paths.append([0,4])
		if wired and parts[1]==3:paths.append([1,0])
		if tags_on and parts[2]==4:
			for k in [4,0,5]:
				if parts[k] in Circuit.BURN:paths.append([2,k])
		for path in paths:
			var gl=hovered==path[0]
			cord(Vector2(socket_x(path[0]),728),Vector2(socket_x(path[1]),728),26,(EMBER if path[0]==2 else A) if gl else M,2,-1)
	for j in trails:
		var life_span=(time-j[2])/.56
		if life_span<0 or life_span>1.25:continue
		var from_p=Vector2(socket_x(j[0]),727)
		var to_p=Vector2(socket_x(j[1]),727)
		cord(from_p,to_p,abs(from_p.x-to_p.x)*.048+28,j[3],4,minf(1,life_span))
		if life_span>.7:glow(to_p,96,Color(j[3],.65))
	show_slot_controls()
	if hovered>=0 and not paused and ended<0:
		var sub=TYPES[hovered]+("   /   基础冷却 %.1f 秒"%(d.slot_cd_max(hovered)*.01) if d.slot_active(hovered) else "   /   空槽")
		skill_tip(socket_x(hovered),d.slot_name(hovered),sub,slot_detail(hovered),slot_color(hovered))

func show_slot_controls():
	btn("fire",18,735,205,58,"1   灼烧锅炉",EMBER,not lab_applied and parts==Circuit.FIRE)
	btn("blood",18,811,205,58,"2   流血母巢",ROSE,not lab_applied and parts==Circuit.BROOD)
	btn("sync",1377,735,205,58,"C   共振 "+("开" if pairs else "关"),H,pairs)
	btn("wire",1377,811,205,58,"L   管路 "+("开" if wired else "关"),A,wired)

func heads_up():
	hud_band(0,134,Color("08171c"),Color("071018e3"))
	rect(0,133,1600,2,G)
	txt("圣 骸 深 潜",38,51,31,H,0,true)
	var eq_n=d.equipped_count()
	var build_name="初始素体" if eq_n==0 else ("成长组装 (%d/6)"%eq_n if eq_n<6 else ("混合组装" if custom else ("灼烧锅炉" if parts[2]==4 else "流血母巢")))
	txt("泄压肉渠  /  "+build_name,40,93,21,accent)
	if not lab_parts.is_empty():btn("equipped",254,14,182,42,"3   工坊配装",LIME,lab_applied)
	txt("铆 骨 司 闸 官" if not training else ("3 假 人 测 试 场" if training==3 else "单 靶 试 验"),800,46,32,P,1,true)
	gauge(460,65,645,14,d.targets[0].hp/float(d.targets[0].maximum),R,10)
	var dps_val=float(d.dealt)/maxf(0.1,d.clock*.01)
	txt(str(d.targets[0].hp)+" / "+str(d.targets[0].maximum) if not training else "总伤 %d   ·   DPS %.1f"%[d.dealt,dps_val],800,108,20,P,1)
	meter(461,91,122,6,d.targets[0].shell/maxf(1.0,float(d.targets[0].get("max_shell",60))),G)
	txt("甲壳" if d.targets[0].shell>0 else "已破甲",596,104,16,G)
	txt("%.2f s"%(d.clock*.01),1138,107,19,MUTED,2)
	btn("lab",1136,22,134,46,"实验室 F2",H)
	btn("pause",1282,22,137,46,"战报  Esc")
	btn("restart",1431,22,131,46,"重试  R")
	btn("slow",1282,78,137,42,"慢放  S",A if slow else MUTED,slow)
	btn("mute",1431,78,131,42,"开声  M" if sound.muted else "静音  M",MUTED)
	var focus_u=d.targets[d.focus] if d.focus>=0 and d.focus<d.targets.size() else d.targets[0]
	var tags=_status_tags_for(focus_u)
	if tags.size()>0:fitted("   ".join(tags),930,194,18,H,640,1)
	if not training:
		btn("target",1260,153,302,46,"Tab   "+(("锁定后排" if d.focus else "锁定前排") if d.manual_focus else "自动选敌"),P)
		btn("replay",1260,212,302,46,"返回实时战斗   B" if playback!=null else "回看最近 3 秒   B",H if playback!=null else MUTED,playback!=null)
		btn("tags",1260,270,302,46,"G   标签广播 "+("开" if tags_on else "关"),EMBER if tags_on else MUTED,tags_on)
	else:
		if dev_enabled:
			btn("dev_toggle",1260,150,302,44,"开发测试菜单   F9",Color("7ef2ec"),dev_panel)
			btn("dev_cd_reset",1260,202,146,36,"T 瞬发清CD",LIME)
			btn("dev_dummy_shield",1416,202,146,36,"H 假人加盾",A)
			btn("dev_dummy_low_hp",1260,244,146,36,"K 假人残血",ROSE)
			btn("dev_dummy_hit",1416,244,146,36,"J 挨打反击",EMBER)
			btn("dev_full_resource",1260,286,146,36,"U 满压满料",H)
		btn("dummy",1416,286,146,36,"D 靶场(%d靶)"%training,G)
		# Leave the exit side of a thrust visible under the training HUD.
		var compact_stats:=false
		for frame in arm_frames.values():
			if frame.has("action") and frame.system=="vine":compact_stats=true
		if compact_stats:draw_set_transform(Vector2(1368.-1260.*.73,332.-332.*.85),0.,Vector2(.73,.85))
		cut(1260,332,302,210,Color("071018e6"),M)
		txt("六槽伤害占比   ·   总 %d"%d.dealt,1274,356,16,H)
		var total_slot:float=0.0
		for si in 6:total_slot+=float(d.slot_dmg[si])
		for si in 6:
			var sy=368+si*27
			var dv:int=int(d.slot_dmg[si])
			var pct:float=(float(dv)/total_slot) if total_slot>0.0 else 0.0
			var sn:String=d.slot_short(si) if d.slot_active(si) else "空"
			fitted("%s %s"%[TYPES[si],sn],1274,sy+15,14,P if d.slot_active(si) else MUTED,112)
			meter(1390,sy+6,96,7,pct,slot_color(si))
			txt("%d (%.0f%%)"%[dv,pct*100.0],1554,sy+15,13,H if dv>0 else MUTED,2)
		if compact_stats:draw_set_transform_matrix(Transform2D.IDENTITY)
	if d.clock-d.last_hit<166:
		txt("%02d 连击    累计伤害  %d"%[d.streak,d.dealt],35,249,19,accent)
	else:txt("悬停器官查看效果",35,249,18,MUTED)
	if playback!=null:
		txt("慢 放   /   %.1f s"%((replay_end-d.clock)*.01),702,173,20,H,1)
	if ago("banner")<1.03:
		var x=700
		glow(Vector2(x,242),295,Color(I,.84),.21)
		txt(banner,x,250,33+int(6*flash("banner",.17)),H,1,true)
	elif d.clock<340:
		txt("共振预备   /   "+("地狱贯地钻" if parts[0]==0 else "跃月斩") if d.pair() and pairs else "独立冷却",707,231,24,H,1)
	for j in feed.size():
		var item=feed[j]
		if time-item[1]<3.15:
			var pos_y=272+31*j
			rect(28,pos_y,274,29,Color("071018db"))
			rect(28,pos_y,3,29,item[2])
			fitted(item[0],43,pos_y+21,17,item[2] if j==0 else P,250)
	cut(24,148,422,73,Color("071018ee"),M)
	fitted("生命 %d/%d"%[d.hp,d.max_hp],40,177,17,A,112)
	fitted("护膜 %.0f"%d.ward,227,177,16,P,70,2)
	gauge(40,192,187,10,d.hp/float(d.max_hp),A,4)
	var label="放压  Space" if d.can_discharge() else "充压中"
	if d.clock<d.until:label="暴走  %.1fs"%((d.until-d.clock)*.01)
	elif d.vent_remaining()>0:label="泄压 %.1fs"%(ceilf(d.vent_remaining()/10.0)*0.1)
	txt(label,249,177,17,H)
	txt(str(d.pressure)+"%",427,177,17,H,2)
	gauge(249,192,178,10,d.pressure*.01,accent,3)
	buttons.release=Rect2(24,148,422,73)
	if parts[2]==5:txt("储卵  %d"%d.eggs,435,249,18,LIME,2)
	show_slots()


func inspect():
	buttons.clear()
	rect(0,0,1600,900,Color("03080dda"))
	cut(141,68,1318,759,Color("0c151cfb"),G,22)
	txt("管 路 战 报" if ended<0 else ("试验完成" if training else ("闸 门 开 启" if d.hp>0 else "素 体 停 摆")),198,135,39,H,0,true)
	txt("用时 %.2f 秒     伤害 %d     最高连击 %d     同步 %d 次"%[d.clock*.01,d.dealt,d.peak,d.combos],1400,130,23,P,2)
	ln(Vector2(193,164),Vector2(1403,164),BR)
	txt("器官  /  点击替换并重开",197,215,21,H)
	txt("自然       重置       追击",798,215,20,MUTED,2)
	txt("信号记录    /    最近优先",889,215,21,H)
	for i in 6:
		var y=237+i*56
		if i in [3,4]:txt(d.slot_name(i),223,y+30,21,MUTED)
		else:btn("swap"+str(i),197,y,292,43,d.slot_name(i)+"  ⇄",accent)
		for j in 3:txt(d.stats[i][j],550+j*109,y+30,22,P,1)
		if replay_pos+i<d.history.size():
			var entry=d.history[replay_pos+i]
			txt("%.2f s"%(entry[0]*.01),889,y+30,19,MUTED)
			txt(entry[1],985,y+30,21,LIME if entry[4]=="growth" else A if entry[4]=="link" else (EMBER if entry[4]=="resonate" else P))
	if d.history.is_empty():txt("出战后在此查看触发顺序",888,288,22,MUTED)
	if lab_applied:
		for s in 2:
			var detail=d.effect_text(s)
			if detail=="":detail="无额外效果" if d.effects.has(s) else "试战补位"
			txt(TYPES[s]+"   "+detail,199,613+s*24,17,LIME)
	else:txt("切换配装、靶场或起手时间会重开本场",199,614,19,MUTED)
	for j in mini(dive_lines.size(),2):txt(dive_lines[j],197,560+j*26,18,H)
	if bench_summary!="":
		fitted(bench_summary,197,588,16,A,670)
	btn("bench_cmp",690,580,184,44,"对照切 %ds"%(45 if bench_dur==12 else 12))
	btn("replay",883,580,188,44,"回看 3 秒  B")
	btn("newer",1080,580,155,44,"较新记录")
	btn("older",1245,580,155,44,"较早记录")
	btn("delay",198,656,267,52,"主臂延后 %.1f 秒  O"%(offset_ticks*.01))
	btn("dummy",480,656,222,52,"回到实战" if training else "60 秒单靶  D")
	btn("old",719,656,228,52,"阶段 A  /  F1")
	btn("shake",964,656,200,52,"震屏  "+("开" if shake_on else "关"))
	btn("home",1183,656,213,52,"主界面")
	btn("fire",199,735,291,55,"1   灼烧锅炉",EMBER)
	btn("blood",503,735,291,55,"2   流血母巢",ROSE)
	btn("release",809,735,588,55,"再打一场   SPACE" if ended>=0 else "继续战斗   SPACE",A,true)

func _draw():
	buttons.clear()
	camera=Vector2(sin(time*192),cos(time*136))*shake*.64 if shake_on else U
	if _room_stage!=null and _room_bg_mat!=null:
		_room_stage.animate(_room_bg_mat,time,true)
	if _room_bg!=null:
		rect(0,654,1600,42,Color("0a1116c8"))
		ln(Vector2(0,654),Vector2(1600,654),Color("35271dcc"),2.0)
		ln(Vector2(0,656),Vector2(1600,656),Color("c49b5a44"),1.2)
	if debris_on:
		for i in 65:
			var p=Vector2(fposmod(i*137+sin(time+i)*11,1600),682-fposmod(i*89+time*(15+i%41),558))
			disk(p,1.6,Color(accent,.55))
	warning_priority = _warning_priority()
	for fx in skill_vfx:
		var follow:=int(fx.get("follow",-1))
		if follow>=0 and d.active(follow) and is_same(d.targets[follow],fx.unit):
			fx.dst_pos=point(follow)
	frame_skills = VfxDraw.visible_skills(skill_vfx,time,warning_priority)
	ArmFusion.CoupledVfx.begin_frame(self)
	draw_targets()
	draw_body()
	volleys()
	var spark_limit := 0 if not debris_on else (12 if warning_priority else (26 if frame_skills.size()>=5 else 54))
	for spark_idx in range(maxi(0,sparks.size()-spark_limit),sparks.size()):
		var z = sparks[spark_idx]
		var age=time-z[2]
		if age>z[3]:continue
		var pos=z[0]+z[1]*age+Vector2(0,625*age*age)
		ln(pos,pos-z[1]*.025,Color(z[4],.72*(1-age/z[3])),z[5]*.68)
	_draw_numbers()
	heads_up()
	if dev_panel:draw_dev_panel()
	elif paused or (ended>=0 and time-ended>1.18):inspect()

func _number_areas()->Array:
	return []

func _number_position(n,age:float,sz:int,occupied:Array)->Vector2:
	var p:Vector2=n[0]-Vector2(0,age*68)
	var width:=font.get_string_size(n[1],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+10.0
	var best:=p
	var cost:=INF
	for delta in [Vector2.ZERO,Vector2(0,-34),Vector2(0,34),Vector2(40,0),Vector2(-40,0),Vector2(0,66),Vector2(0,-68)]:
		var q:Vector2=p+delta
		q.x=clampf(q.x,450+width/2,1590-width/2)
		q.y=clampf(q.y,203+sz,667)
		var box:=Rect2(q-Vector2(width/2,sz),Vector2(width,sz+8))
		var score:=0.0
		for other in occupied:
			if box.intersects(other):score+=box.intersection(other).get_area()
		if score<cost:
			cost=score
			best=q
		if cost==0:break
	occupied.append(Rect2(best-Vector2(width/2,sz),Vector2(width,sz+8)))
	return best

func _draw_numbers():
	var occupied:=_number_areas()
	var seen:={}
	for idx in range(nums.size()-1,-1,-1):
		var n=nums[idx]
		var age:float=time-n[3]
		if n.size()<9:
			if age<.66:txt(n[1],n[0].x,n[0].y-age*102,32 if n[4] else 23,Color(n[2],minf(1,(.66-age)*5)),1)
			continue
		var dst:int=n[6]
		var alive:bool=d.active(dst) and is_same(d.targets[dst],n[7])
		var ttl:float=[0.62,0.58,0.66][damage_detail] if alive else 0.25
		var left:float=ttl-age
		if alive:left=maxf(left,0.25-(time-n[8]))
		if left<=0 or seen.get(dst,0)>=damage_detail+1:continue
		seen[dst]=int(seen.get(dst,0))+1
		var sz:int=([22,26,32] if n[4] else [16,18,23])[damage_detail]
		var pos:=_number_position(n,age,sz,occupied)
		txt(n[1],pos.x,pos.y,sz,Color(n[2],minf(1.0,left*7)),1)

func _dev_build_slot_effect(slot:int,pid:int,bidx:int=0,wep_id:String="")->Dictionary:
	var b3_opts:Array=Lab.branch_options(pid,3)
	var b5_opts:Array=Lab.branch_options(pid,5)
	var b8_opts:Array=Lab.branch_options(pid,8)
	var fx:Dictionary={
		"part":pid,
		"tier":10,
		"rarity":"purple",
		"branch":str(b3_opts[mini(bidx,b3_opts.size()-1)][0]) if not b3_opts.is_empty() else "",
		"branch5":str(b5_opts[mini(bidx,b5_opts.size()-1)][0]) if not b5_opts.is_empty() else "",
		"branch8":str(b8_opts[mini(bidx,b8_opts.size()-1)][0]) if not b8_opts.is_empty() else "",
		"trait":"",
		"instinct":"",
		"rare_instincts":[],
		"faction_variant":"wild",
		"relic_power":"",
		"relic_tier":0,
	}
	if wep_id!="" and Circuit.ArmWeapons.LIST.has(wep_id):
		fx["weapon"]=wep_id
		fx["weapon_quality"]="purple"
		fx["weapon_level"]=5
		fx["weapon_picks"]=Lab.dev_default_weapon_picks(wep_id)
	return fx

func _dev_ensure_loadout():
	lab_applied=true
	for s in 6:
		var pid:int=int(parts[s])
		if pid<0:
			loadout.erase(s)
		elif not loadout.has(s) or int(loadout[s].get("part",-1))!=pid:
			loadout[s]=_dev_build_slot_effect(s,pid,0)

func _dev_load_preset(idx:int):
	if idx<0 or idx>=Lab.DEV_PRESETS.size():return
	var spec:Dictionary=Lab.DEV_PRESETS[idx]
	dev_preset_idx=idx
	parts=spec.parts.duplicate()
	loadout={}
	var bidx:int=int(spec.get("branch_idx",0))
	var raw_w:Dictionary=spec.get("weapons",{})
	for s in 6:
		var pid:int=int(parts[s])
		if pid>=0:
			loadout[s]=_dev_build_slot_effect(s,pid,bidx,str(raw_w.get(str(s),"")))
	lab_heart=str(spec.get("heart","heart_embryo"))
	lab_seeds=spec.get("seeds",{}).duplicate(true)
	lab_skeleton=str(spec.get("skeleton","humanoid"))
	lab_aberration_tier=clampi(int(spec.get("aberration_tier",3)),0,3)
	lab_applied=true
	lab_parts=parts.duplicate()
	offset_ticks=50 if parts[0]==0 and pairs else 0
	reset()

func _dev_slot_candidates(slot:int)->Array:
	var out:Array=[]
	var allow_main_arm:bool=(slot==4 and int(parts[2])==32)
	for pid in Circuit.Registry.all_ids():
		var ps:int=Circuit.Registry.slot_of(int(pid))
		if ps==slot or (allow_main_arm and ps==0):
			out.append(int(pid))
	out.sort()
	return out

func _dev_cycle_part(delta:int):
	_dev_ensure_loadout()
	var cands:=_dev_slot_candidates(dev_slot)
	if cands.is_empty():return
	var cur:int=int(parts[dev_slot])
	var pos:int=cands.find(cur)
	var next_id:int=cands[posmod(pos+delta,cands.size())] if pos>=0 else cands[0]
	var keep_wep:String=str(loadout.get(dev_slot,{}).get("weapon",""))
	parts[dev_slot]=next_id
	if dev_slot==2 and next_id!=32 and int(parts[4])>=0 and Circuit.Registry.slot_of(int(parts[4]))==0:
		parts[4]=7
		loadout[4]=_dev_build_slot_effect(4,7,0)
	loadout[dev_slot]=_dev_build_slot_effect(dev_slot,next_id,0,keep_wep if _dev_can_wield(dev_slot) else "")
	dev_preset_idx=-1
	offset_ticks=50 if parts[0]==0 and pairs else 0
	reset()

func _dev_cycle_branch(tier:int):
	_dev_ensure_loadout()
	var pid:int=int(parts[dev_slot])
	if pid<0 or not loadout.has(dev_slot):return
	var opts:Array=Lab.branch_options(pid,tier)
	if opts.is_empty():return
	var key:String="branch" if tier==3 else ("branch5" if tier==5 else "branch8")
	var cur:String=str(loadout[dev_slot].get(key,""))
	var idx:int=0
	for i in opts.size():
		if str(opts[i][0])==cur:
			idx=(i+1)%opts.size()
			break
	loadout[dev_slot][key]=str(opts[idx][0])
	reset()

func _dev_can_wield(slot:int)->bool:
	if int(parts[slot])<0:return false
	return slot in [0,1] or (slot==4 and int(parts[2])==32 and Circuit.Registry.slot_of(int(parts[4]))==0)

func _dev_cycle_weapon(delta:int):
	_dev_ensure_loadout()
	if not _dev_can_wield(dev_slot):return
	var wids:Array=Circuit.ArmWeapons.LIST.keys()
	var cur:String=str(loadout[dev_slot].get("weapon",""))
	var pos:int=wids.find(cur)
	var next_w:String=str(wids[posmod(pos+delta,wids.size())]) if pos>=0 else str(wids[0])
	_dev_set_weapon(next_w)

func _dev_set_weapon(wid:String):
	_dev_ensure_loadout()
	if not loadout.has(dev_slot):return
	if wid=="":
		loadout[dev_slot].erase("weapon")
		loadout[dev_slot].erase("weapon_quality")
		loadout[dev_slot].erase("weapon_level")
		loadout[dev_slot].erase("weapon_picks")
	elif Circuit.ArmWeapons.LIST.has(wid):
		loadout[dev_slot]["weapon"]=wid
		loadout[dev_slot]["weapon_quality"]="purple"
		loadout[dev_slot]["weapon_level"]=5
		loadout[dev_slot]["weapon_picks"]=Lab.dev_default_weapon_picks(wid)
	reset()

func _dev_cycle_weapon_evo(tier:int):
	_dev_ensure_loadout()
	if not loadout.has(dev_slot):return
	var wid:String=str(loadout[dev_slot].get("weapon",""))
	if wid=="":return
	var picks:Dictionary=loadout[dev_slot].get("weapon_picks",{}).duplicate()
	var tk:String=str(tier)
	var cur:String=str(picks.get(tk,""))
	var nxt:String="a" if cur=="" else ("b" if cur=="a" else "")
	if nxt=="":picks.erase(tk)
	else:picks[tk]=nxt
	loadout[dev_slot]["weapon_picks"]=Circuit.ArmWeapons.Evolution.valid_picks(wid,5,picks)
	reset()

func _dev_cycle_heart():
	_dev_ensure_loadout()
	var keys:Array=Lab.HEARTS.keys()
	var pos:int=keys.find(lab_heart)
	lab_heart=str(keys[(pos+1)%keys.size()])
	reset()

func _dev_cycle_skeleton():
	_dev_ensure_loadout()
	var skels:Array=["humanoid","crawler","hover"]
	var pos:int=skels.find(lab_skeleton)
	lab_skeleton=str(skels[(pos+1)%skels.size()])
	queue_redraw()

func draw_dev_panel():
	buttons.clear()
	rect(0,0,1600,900,Color("03080dde"))
	cut(108,46,1384,808,Color("0a161dfb"),Color("7ef2ec"),20)
	txt("开 发 沙 盒 配 置 台   ·   F9 / Esc 关 闭",148,96,30,Color("7ef2ec"),0,true)
	var h_name:String=str(Lab.HEARTS.get(lab_heart,{}).get("short","原生心"))
	var sk_name:String=str(Circuit.Registry.SKELETON_NAMES.get(lab_skeleton,lab_skeleton))
	btn("dev_heart_next",790,62,175,40,"心脏："+h_name,ROSE)
	btn("dev_skel_next",975,62,155,40,"体架："+sk_name,A)
	btn("dev_ab_next",1140,62,155,40,"畸变：%d阶"%lab_aberration_tier,EMBER)
	btn("dummy",1305,62,155,40,"靶场：%d靶"%training,G)
	ln(Vector2(142,114),Vector2(1460,114),BR)
	txt("一 键 满 配 预 设 （全紫 +10 槽 / 全紫 +5 质变武器）",148,144,18,H)
	for pi in Lab.DEV_PRESETS.size():
		var px=148+pi*218
		var pname:String=str(Lab.DEV_PRESETS[pi].name)
		btn("dev_preset_"+str(pi),px,156,208,44,pname,Color("7ef2ec") if dev_preset_idx==pi else G,dev_preset_idx==pi)
	ln(Vector2(142,214),Vector2(1460,214),Color(BR,.55))
	txt("选 择 槽 位 自 由 换 装 （支持 72 器官 × 36 武器 × 全部质变实时试打）",148,242,18,H)
	for s in 6:
		var sx=148+s*218
		var pid:int=int(parts[s])
		var oname:String=Circuit.Registry.short_of(pid) if pid>=0 else "空槽"
		var wid:String=str(loadout.get(s,{}).get("weapon","")) if lab_applied else ""
		var wtag:String=("+"+str(Circuit.ArmWeapons.LIST[wid][1]).left(2)) if (wid!="" and Circuit.ArmWeapons.LIST.has(wid)) else ""
		btn("dev_slot_"+str(s),sx,254,208,52,"%s · %s%s"%[TYPES[s],oname,wtag],accent if dev_slot==s else P,dev_slot==s)
	cut(148,322,1310,432,Color("061016ee"),M,14)
	var spid:int=int(parts[dev_slot])
	var cands:=_dev_slot_candidates(dev_slot)
	var cpos:int=cands.find(spid)
	btn("dev_part_prev",174,342,110,42,"‹ 上一件",H)
	btn("dev_part_next",294,342,110,42,"下一件 ›",H)
	var title_s:String=("#%d  %s  （%d / %d）"%[spid,Circuit.Registry.name_of(spid),cpos+1,cands.size()]) if spid>=0 else "未接驳"
	txt(title_s,424,371,24,P)
	if spid>=0:
		txt("冷却 %.1fs  ·  %s"%[Circuit.Registry.cd_of(spid),Lab.part_brief(spid)],1432,370,17,A,2)
	var fx:Dictionary=loadout.get(dev_slot,{}) if lab_applied else {}
	var tiers_y=[404,462,520]
	var tiers_v=[3,5,8]
	var tiers_k=["branch","branch5","branch8"]
	for ti in 3:
		var tv:int=tiers_v[ti]
		var opts:Array=Lab.branch_options(spid,tv) if spid>=0 else []
		var cur_b:String=str(fx.get(tiers_k[ti],""))
		var desc_s:String="无分支"
		var b_idx:int=0
		for oi in opts.size():
			if str(opts[oi][0])==cur_b:
				desc_s=str(opts[oi][1])
				b_idx=oi+1
				break
		if desc_s=="无分支" and not opts.is_empty():
			desc_s=str(opts[0][1])
			b_idx=1
		btn("dev_b"+str(tv),174,tiers_y[ti],176,44,"+%d 分支 (%d/%d)"%[tv,b_idx,maxi(1,opts.size())],LIME if tv==8 else H)
		fitted(desc_s,372,tiers_y[ti]+29,18,Color("d8f7e4") if tv==8 else P,1060)
	ln(Vector2(174,582),Vector2(1432,582),Color(BR,.55))
	if _dev_can_wield(dev_slot):
		var cur_w:String=str(fx.get("weapon",""))
		btn("dev_wep_prev",174,598,110,42,"‹ 武器",EMBER)
		btn("dev_wep_next",294,598,110,42,"武器 ›",EMBER)
		btn("dev_wep_clear",414,598,86,42,"卸下",MUTED)
		if cur_w!="" and Circuit.ArmWeapons.LIST.has(cur_w):
			var wrow:Array=Circuit.ArmWeapons.LIST[cur_w]
			var wpow:float=Circuit.ArmWeapons.power(cur_w,"purple",5)
			var wdesc:String=Circuit.ArmWeapons.description(cur_w,wpow)
			txt("%s · %s [紫+5 · %.1fs]  —  %s"%[str(wrow[0]),str(wrow[1]),Circuit.ArmWeapons.cooldown_cs(cur_w)*0.01,wdesc],520,626,18,Color(str(wrow[3])))
			var wpicks:Dictionary=fx.get("weapon_picks",{})
			var p3:String=str(wpicks.get("3",""))
			var p5:String=str(wpicks.get("5",""))
			var e3_spec:Array=Circuit.ArmWeapons.Evolution.option(cur_w,3,p3) if p3!="" else []
			var e5_spec:Array=Circuit.ArmWeapons.Evolution.option(cur_w,5,p5) if p5!="" else []
			var e3_txt:String=(str(e3_spec[0])+" · "+Circuit.ArmWeapons.Evolution.describe(e3_spec,Circuit.ArmWeapons.Evolution.scale_from("purple",5))) if not e3_spec.is_empty() else "未启用（点击切换 A/B）"
			var e5_txt:String=(str(e5_spec[0])+" · "+Circuit.ArmWeapons.Evolution.describe(e5_spec,Circuit.ArmWeapons.Evolution.scale_from("purple",5))) if not e5_spec.is_empty() else "未启用（点击切换 A/B）"
			btn("dev_wevo3",174,654,176,40,"武器 +3：" + (p3.to_upper() if p3!="" else "关"),H,p3!="")
			fitted(e3_txt,372,681,16,P,1060)
			btn("dev_wevo5",174,702,176,40,"武器 +5：" + (p5.to_upper() if p5!="" else "关"),EMBER,p5!="")
			fitted(e5_txt,372,729,16,Color("ffe2b8"),1060)
		else:
			txt("当前未装配手臂武器（点击 ‹ 武器 / 武器 › 浏览全部 36 把紫+5质变武器）",520,626,18,MUTED)
	else:
		txt("当前槽位不可装配手臂武器（仅主臂、副臂，或装有 32 裂变脊柱时的背槽可佩武器）",174,648,18,MUTED)
	btn("dev_cd_reset",148,776,176,48,"T  清空冷却",LIME)
	btn("dev_dummy_shield",338,776,176,48,"H  假人加盾",A)
	btn("dev_dummy_low_hp",528,776,176,48,"K  假人残血",ROSE)
	btn("dev_dummy_hit",718,776,176,48,"J  挨打反击",EMBER)
	btn("dev_full_resource",908,776,176,48,"U  满压满料",H)
	btn("dev_toggle",1108,776,350,48,"关闭面板并开始测试   F9",Color("7ef2ec"),true)
