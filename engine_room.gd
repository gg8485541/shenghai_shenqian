extends "res://arena.gd"
const Circuit=preload("res://circuit.gd")
const EMBER=Color("ff9742")
const ROSE=Color("ff5074")
const LIME=Color("c4ec84")
const ENEMY=Vector2(1060,659)
const HERO=Vector2(295,659)
var diver=preload("res://diver.gd").new()
const AberrationDraw=preload("res://aberration_draw.gd")
const AberrationRig=preload("res://aberration_rig.gd")
const VfxDraw=preload("res://vfx_draw.gd")
const UiChrome=preload("res://ui_chrome.gd")
var combat_rig:Node2D=null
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
var dive_saved=false
var dive_lines=[]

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
	d=Circuit.new(parts,wired,pairs,offset_ticks,training,tags_on,playback.effects)
	time=0.0
	ended=-1
	paused=false
	bank=0
	delay=0
	clear_effects()
	while d.clock<replay_end-300:
		step_model()
	d.pulse.connect(receive)

func clear_effects():
	sound.stop_all()
	events.clear()
	trails.clear()
	feed.clear()
	beats.clear()
	nums.clear()
	sparks.clear()
	bolts.clear()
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


func _ready():
	setup_stage()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	practice_session=get_tree().get_meta("practice",false)
	get_tree().remove_meta("practice")
	if practice_session:training=1
	for arg in OS.get_cmdline_user_args():
		if arg=="--blood":
			parts=Circuit.BROOD.duplicate()
			offset_ticks=0
		if arg=="--single":training=1
		if arg=="--no-sync":pairs=false
		if arg.begins_with("--shot="):
			tick_capture=int(arg.get_slice("=",1))
			sound.muted=true
	sound.synth("link",.28,448,.01,1344,8)
	sound.synth("spore",.16,193,.28,286,352)
	apply_lab_loadout()
	reset()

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

func reset():
	playback=null
	dive_saved=false
	focus_history.clear()
	release_history.clear()
	sound.stop_all()
	d=Circuit.new(parts,wired,pairs,offset_ticks,training,tags_on,loadout if lab_applied else {})
	if lab_applied and not lab_auto_policy.is_empty():
		d.auto_policy=lab_auto_policy.duplicate(true)
	d.pulse.connect(receive)
	accent=EMBER if parts[2]==4 else (ROSE if parts[2]==5 else G)
	custom=parts!=Circuit.FIRE and parts!=Circuit.BROOD
	events.clear()
	sparks.clear()
	feed.clear()
	trails.clear()
	bolts.clear()
	nums.clear()
	beats.clear()
	shake=0
	delay=0
	bank=0
	time=0
	replay_pos=0
	ended=-1
	paused=false
	queue_redraw()

func preset(n):
	lab_applied=false
	parts=(Circuit.FIRE if n==0 else Circuit.BROOD).duplicate()
	offset_ticks=50 if n==0 and pairs else 0
	reset()

func drone_pos():
	if not d.active(1):return Vector2(1370,465)
	var move=clampf((d.targets[1].drag-d.clock)/32.0,0,1)*smoothstep(0,.24,ago("drag"))
	return Vector2(1370,498+17*sin(time*3)).lerp(Vector2(823,545),move)

func point(i):
	return drone_pos() if i==1 else ENEMY-Vector2(0,172)

func callout(message,weight):
	if ago("banner")>.64 or weight>=events.get("weight",0):
		banner=message
		events.weight=weight
		events.banner=time

func damage_offset(_target,index):
	return Vector2(-90+78*index,-98-32*index)

func receive(kind,src,dst,value,label):
	var col=accent
	if kind=="damage":
		var k="hit"+str(dst)
		if ago(k)<.13 and events.has(k+"idx"):
			var old=events[k+"idx"]
			old[5]+=value
			old[1]="−"+str(old[5])
			old[4]=old[5]>=32
			return
		events[k]=time
		var where=point(dst)
		var index=nums.size()%3
		var offset=damage_offset(dst,index)
		var item=[where+offset,"−"+str(value),accent if src>=0 else G,time,value>=32,value]
		nums.append(item)
		events[k+"idx"]=item
		burst(where,10,col,305,.2)
		return
	if kind=="cast":
		events["slot"+str(src)]=time
		events["type"+str(src)]=dst
		var id=d.ids[src]
		if id<0:
			if src==0:
				events["use_claw"]=time
				last_target=d.victim()
				shake=maxf(shake,3.5)
				delay=maxf(delay,.025)
				sound.play("claw",-9,1.15)
			return
		events["use"+str(id)]=time
		if id==3 or id==9:events.drag=time
		if id in [0,1]:
			last_target=d.victim()
			shake=maxf(shake,6)
			delay=maxf(delay,.036)
			sound.play("pierce" if id==0 else "claw",-9,1.34)
		elif src==0:
			last_target=d.victim()
			shake=maxf(shake,5.2)
			delay=maxf(delay,.030)
			sound.play("pierce" if id in [11,15,12,13,16] else "claw",-9,1.18)
		elif id in [8,9]:sound.play("wound",-8,.81)
		elif id==3:sound.play("spore",-10,.79)
		elif id==6:sound.play("pin",-14,1.43)
		elif id==2:sound.play("attach",-15,1.5)
		return
	events[kind]=time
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
			var heavy=kind!="moon"
			callout(label,3 if kind in ["pair","blast","reap"] else 2)
			shake=maxf(shake,17 if heavy else 8)
			delay=maxf(delay,.106 if heavy else .052)
			sound.play("reverse" if kind in ["reap","moon"] else "pierce",-5,.82 if heavy else 1.21)
			burst(point(0),55,col,663,.19)
		"rocket","swarm":
			var bug=kind=="swarm"
			if bug:callout(label,2)
			for j in value:
				var start=time+j*(.053 if bug else .028)
				bolts.append([d.clock*.01+start-time,bug,j,dst,.38+.035*(j%4)])
				if j%2==0:beats.append([start,.96+.095*(j%5),"spore" if bug else "click"])
			events[kind+"count"]=value
		"land":
			burst(point(dst),6,accent if src==2 else H,408,.25)
			shake=maxf(shake,3.4)
			sound.play("claw",-20,1.25+randf()*.51)
		"guard":
			callout("盾反  ·  锯盘回击",1)
			burst(HERO-Vector2(-92,122),32,H,463)
			sound.play("block",-7)
		"wound":
			shake=maxf(shake,8)
			sound.play("wound",-6)
			num(HERO-Vector2(0,205),"−"+str(value),R)
		"kill":
			burst(point(dst),32,ROSE,370)
			sound.play("break",-10,1.48)
		"crack":
			sound.play("break",-7)
			callout(label,1)
		"repair":burst(point(0),9,LIME,180)

func _process(delta):
	mouse=get_global_mouse_position()
	if not paused:
		var dt=minf(delta,.066)*(.46 if playback!=null else (.36 if slow else 1.0))
		time+=dt
		shake=maxf(0,shake-85*dt)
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
						sound.play("death",-5)
						burst(point(0),82,accent,724)
						break
					if d.clock==tick_capture:break
		while not sparks.is_empty() and time-sparks[0][2]>1.1:sparks.pop_front()
		while not nums.is_empty() and time-nums[0][3]>1.2:nums.pop_front()
		while not bolts.is_empty() and d.clock*.01-bolts[0][0]>1.2:bolts.pop_front()
		while not trails.is_empty() and time-trails[0][2]>1.4:trails.pop_front()
	queue_redraw()
	if tick_capture>=0 and d.clock>=tick_capture:
		var shot=tick_capture
		tick_capture=-1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://loop%d.png"%shot))
		get_tree().quit()

func run_action(code):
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
			training=1-training
			reset()
		"pause":
			paused=not paused
			replay_pos=0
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
			elif paused:paused=false
			elif d.pressure>=33:
				release_history[d.clock]=true
				d.discharge()
		"old":get_tree().change_scene_to_file("res://arena.tscn")
		"lab":get_tree().change_scene_to_file("res://lab.tscn")
		"mute":command("mute")
		"shake":command("shake")
		"older":replay_pos=mini(replay_pos+6,maxi(0,d.history.size()-1))
		"newer":replay_pos=maxi(0,replay_pos-6)
		"exit":get_tree().quit()
		"home":command("home")
		_:
			if code.begins_with("swap"):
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
		if event.keycode==KEY_3:run_action("equipped")
		var keys={KEY_1:"fire",KEY_2:"blood",KEY_R:"restart",KEY_B:"replay",KEY_TAB:"target",KEY_SPACE:"release",KEY_ESCAPE:"pause",KEY_P:"pause",KEY_C:"sync",KEY_L:"wire",KEY_G:"tags",KEY_M:"mute",KEY_F:"shake",KEY_F1:"old",KEY_F2:"lab",KEY_D:"dummy",KEY_S:"slow",KEY_O:"delay",KEY_Q:"exit"}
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
			if not paused and not training and playback==null:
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

func draw_targets():
	var loss=smoothstep(0,.91,time-ended) if ended>=0 and not training and d.hp>0 else 0
	var bosspos=ENEMY+Vector2(80,454)*loss+camera
	var high=d.targets[0]
	var main=point(0)+camera
	var lunge=flash("wound",.41)+flash("guard",.41)
	bosspos.x-=lunge*108
	main.x-=lunge*108
	var rem=d.next_hit-d.clock
	var warning=clampf(1-rem/115.0,0,1) if not training else 0
	if d.active(1):
		var q=drone_pos()
		if d.targets[1].shell>0 and d.targets[1].drag<=d.clock and high.shell>0:
			cord(q,main,156,Color("8da167"),4,(d.clock%400)/400.0)
		insect(q,2.05,LIME,sin(time*13))
		meter(q.x-68,q.y-106,136,8,d.targets[1].hp/55.0,LIME)
		txt("修复母虫",q.x,q.y-116,20,P,1)
		if d.focus==1:arc(q,91,-2.4,2.4,H,3)
		if d.targets[1].blood:txt("血 "+str(d.targets[1].blood),q.x,q.y+99,20,ROSE,1)
	glow(bosspos-Vector2(0,27),237,Color.BLACK,.19)
	warden(bosspos,time,.7*flash("hit0",.14),warning,high.shell==0)
	if high.shell>0:shield(bosspos+Vector2(-159,-144),.78,-.16,ceili(high.shell/20.0),flash("repair",.55))
	else:core(bosspos+Vector2(-141,-242),22,R)
	if high.marked>d.clock:
		for j in 4:arc(main,85,1.571*j+.24,1.571*j+.98,A,4)
		ring(main,72,Color(A,.48),1)
	if high.burn>0:
		for j in high.burn*3:
			var f=fposmod(time*1.33+j*.178,1.0)
			var pt=main+Vector2(177*sin(j*13.39),145-f*245)
			glow(pt,56,Color(EMBER,.54*(1-f)),1.84)
			ln(pt,pt-Vector2(5,27),Color(H,1-f),3)
	if high.blood>0:
		for j in high.blood:
			var pt=main+Vector2(170*sin(j*3.75),-18+fposmod(j*37+time*180,180))
			ln(pt,pt-Vector2(0,33),ROSE,4)
			disk(pt,6,BLOOD)
	if warning>0:
		ln(HERO+Vector2(22,-44),bosspos-Vector2(30,44),Color(R,warning*.7),3)
		txt("重击   %.1f"%maxf(0,rem*.01),796,595,22,R,1)
	if lunge>0:
		ln(main,HERO-Vector2(0,125),Color(R,lunge),12*lunge)

func main_arm_detached()->bool:
	return false

func current_aberration_tier()->int:
	return 0

func current_skeleton()->String:
	return "humanoid"

func _ensure_combat_rig()->Node2D:
	if combat_rig==null:
		combat_rig=AberrationRig.new(Vector2i(960,780),Vector2(380.0,640.0),true)
		add_child(combat_rig)
	return combat_rig

func draw_body():
	var run=sin(PI*clampf(ago("use9")/.48,0,1))
	var rush=sin(PI*clampf(ago("use1")/.33,0,1))
	var stomp=sin(PI*clampf(ago("use8")/.39,0,1))
	var hero=HERO+camera+Vector2(443*rush+360*run,-148*run-42*stomp)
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
		"heat":1.0 if d.clock<d.until else live_press,
		"pressure":live_press,
		"skeleton":current_skeleton(),
		"aberration_tier":ab_tier,
		"mild_gore":mild_gore,
		"eggs":d.eggs, "rocket":flash("rocket",.55), "thrust":thrust,
		"extension":640+extra*250+boom*365, "slash":slash,
		"block":1.0 if blocking else flash("guard",.28),
		"counter":flash("guard",.41), "grab":smoothstep(.1,.59,flash("use3",.56)),
		"slot0_age":ago("slot0"), "slot1_age":ago("slot1"), "slot2_age":ago("slot2"), "slot4_age":ago("slot4"),
		"gene_seeds":d.gene_seeds, "pustules":d.pustules
	}
	if d.clock<d.until:glow(hero-Vector2(0,139),276,Color(accent,.7))
	var target=point(d.rear() if pose.grab>0 else d.victim())
	var hero_zoom:float=0.70 if pose.skeleton=="crawler" else 0.61
	if DisplayServer.get_name()!="headless":
		var rig:=_ensure_combat_rig()
		rig.configure(parts,hero_zoom,time,target-hero,pose,d.effects,AberrationDraw.shader_params_for_tier(ab_tier,live_press))
		draw_texture(rig.get_processed_texture(),hero-rig.feet_offset)
		rig.sync_joints_to(diver,hero)
	else:
		diver.draw(self,parts,hero,hero_zoom,time,target,pose,d.effects)
	var organ=diver.joints[0]
	var mark=flash("use6",.55)
	if mark>0:
		VfxDraw.draw_aim_beam(self,diver.joints[3],point(d.victim()),mark,A,time)
	var slot0_f=flash("slot0",.44)
	if not pose.arm_detached and parts[0]==0 and thrust>0:
		var t_pt=point(last_target)
		VfxDraw.draw_pierce_cone(self,organ+Vector2(36,0),(t_pt-organ).angle(),thrust,clampf(organ.distance_to(t_pt)*0.68,260.0,460.0),Color("ffd8a0"))
	elif not pose.arm_detached and parts[0]==1:
		var power=maxf(slash,flash("moon",.48))
		if power>0:
			var p=point(last_target)+Vector2(-68,8)
			VfxDraw.draw_slash(self,p,power,"blood",360.0,0.0)
			if power>0.35:VfxDraw.draw_hit_splatter(self,point(last_target),power,Color("ff8a96"),time*1.3,185.0)
	elif not pose.arm_detached and parts[0] in [10,17,39] and slot0_f>0:
		VfxDraw.draw_slash(self,point(last_target)+Vector2(-64,6),slot0_f,"steel",310.0,-0.08)
	elif not pose.arm_detached and parts[0] in [11,15,12,13,16,14] and slot0_f>0:
		var t_pt=point(last_target)
		var c_tint:=Color("7de6ff") if parts[0]==13 else (Color("8cf7eb") if parts[0]==15 else Color("ffd494"))
		VfxDraw.draw_pierce_cone(self,organ+Vector2(28,0),(t_pt-organ).angle(),slot0_f,320.0,c_tint)
	elif not pose.arm_detached and parts[0]<0 and claw_hit>0:
		VfxDraw.draw_slash(self,point(last_target)+Vector2(-52,8),claw_hit,"steel",230.0,0.05)
	if ago("guard")<.4:diver.projectile(self,2,diver.joints[1].lerp(point(0),ago("guard")/.4),.19,time*16)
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
		VfxDraw.draw_hit_splatter(self,pt,rf,Color("ffd89a"),1.1,160.0)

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
		VfxDraw.draw_bolt(self,p,prev_p,bool(z[1]),time)
		if z[1]:insect(p,.44,ROSE,sin(time*25))
	var det=flash("ignite",.65)
	if det>0:
		for j in 2:
			var p=point(0)+Vector2(82*sin(j*3.1+1.0),42*cos(j*2.4))
			VfxDraw.draw_blast_burst(self,p,det,EMBER,330.0)
	var cleave=maxf(flash("blast",.72),flash("reap",.57))
	if cleave>0:
		var p=point(0)
		var is_reap=flash("reap",.57)>=flash("blast",.72)
		VfxDraw.draw_blast_burst(self,p,cleave,ROSE if is_reap else accent,420.0)
		if is_reap:
			VfxDraw.draw_slash(self,p+Vector2(-32,0),cleave,"blood",380.0,-0.12)
	if ago("use8")<.38:
		VfxDraw.draw_ground_shock(self,HERO,ago("use8")/.38,EMBER)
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
	if flash("slot"+str(j),.44)>.22:return ["释放","重置","追击"][events["type"+str(j)]]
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
	if d.locked_slots.get(j,false):lines.append("器官已被接管，暂时无法发动。")
	return lines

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
		emblem(id,Vector2(x-42,779),c,j)
		txt(TYPES[j],x+6,765,16,G if is_active else Color(MUTED,.75))
		txt(d.slot_short(j) if is_active else "未接驳",x+5,796,25 if is_active else 20,P if is_active else Color(MUTED,.8))
		gauge(x-68,817,136,6,f,c)
		txt(slot_state(j),x,858,22,c if bright or f>=1 else (P if is_active else Color(MUTED,.75)),1)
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
	txt("铆 骨 司 闸 官" if not training else "单 靶 试 验",800,46,32,P,1,true)
	gauge(460,65,645,14,d.targets[0].hp/float(d.targets[0].maximum),R,10)
	txt(str(d.targets[0].hp)+" / "+str(d.targets[0].maximum) if not training else "伤害  "+str(d.dealt),800,108,20,P,1)
	meter(461,91,122,6,d.targets[0].shell/60.0,G)
	txt("甲壳" if d.targets[0].shell>0 else "已破甲",596,104,16,G)
	txt("%.2f s"%(d.clock*.01),1138,107,19,MUTED,2)
	btn("lab",1136,22,134,46,"实验室 F2",H)
	btn("pause",1282,22,137,46,"战报  Esc")
	btn("restart",1431,22,131,46,"重试  R")
	btn("slow",1282,78,137,42,"慢放  S",A if slow else MUTED,slow)
	btn("mute",1431,78,131,42,"开声  M" if sound.muted else "静音  M",MUTED)
	var status=d.targets[0]
	var tags=[]
	if status.burn>0:tags.append("灼烧 ×%d"%status.burn)
	if status.blood>0:tags.append("流血 ×%d"%status.blood)
	if status.marked>d.clock:tags.append("锁定")
	if status.weak>d.clock:tags.append("易伤")
	if tags.size()>0:txt("    ".join(tags),1060,196,21,H,1)
	if not training:
		btn("target",1260,153,302,46,"Tab   "+(("锁定后排" if d.focus else "锁定前排") if d.manual_focus else "自动选敌"),P)
	btn("tags",1260,270,302,46,"G   标签广播 "+("开" if tags_on else "关"),EMBER if tags_on else MUTED,tags_on)
	btn("replay",1260,212,302,46,"返回实时战斗   B" if playback!=null else "回看最近 3 秒   B",H if playback!=null else MUTED,playback!=null)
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
	var label="放压  Space" if d.pressure>=33 else "充压中"
	if d.clock<d.until:label="暴走  %.1fs"%((d.until-d.clock)*.01)
	elif d.until>0 and d.clock<d.until+250:label="泄压"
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
	for i in 65:
		var p=Vector2(fposmod(i*137+sin(time+i)*11,1600),682-fposmod(i*89+time*(15+i%41),558))
		disk(p,1.6,Color(accent,.55))
	draw_targets()
	draw_body()
	volleys()
	for z in sparks:
		var age=time-z[2]
		if age>z[3]:continue
		var pos=z[0]+z[1]*age+Vector2(0,625*age*age)
		ln(pos,pos-z[1]*.036,Color(z[4],1-age/z[3]),z[5])
	for n in nums:
		var age=time-n[3]
		if age<.66:txt(n[1],n[0].x,n[0].y-age*102,38 if n[4] else 24,Color(n[2],minf(1,(.66-age)*5)),1)
	heads_up()
	if paused or (ended>=0 and time-ended>1.18):inspect()

