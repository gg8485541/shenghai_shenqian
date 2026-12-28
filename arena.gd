extends "res://anatomy.gd"
const Model=preload("res://duel.gd")
const Vault=preload("res://vault.gd")
const Sound=preload("res://sound.gd")
const PLAYER=Vector2(324,659)
const FOE=Vector2(1155,659)
const ARM=Vector2(1010,454)
const GUARD=Vector2(1304,506)
const SOCKET=PLAYER+Vector2(110,-206)
const MUTED=Color("9ba8a7")
var sound=Sound.new()
var d
var life=40
var automatic=true
var mode=true
var shake_on=true
var mild_gore=false
var blood_level=2
var debris_on=true
var flash_on=true
var paused=false
var time=0.0
var ready_time=2.0
var delay=0.0
var bank=0.0
var events={}
var sparks=[]
var nums=[]
var shake=0.0
var font=SystemFont.new()
var serif=SystemFont.new()
var mouse=Vector2(-100,-100)

var buttons={}


var tick_capture=-1
var last_aim=-1
const Lab=preload("res://lab_data.gd")
static func lab_persist() -> bool:
	# 无头测试脚本（--script）不读写玩家存档。
	return not ("--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args())
var lab_saved=false
var pending_lab_save=null
var result_lab=null
var arena_hunt_part:int=-1
var lab_report=[]
var lab_lines=[]
func _ready():
	setup_stage()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			tick_capture=int(arg.get_slice("=",1))
			sound.muted=true
		if arg=="--shield": last_aim=1
		if arg=="--manual": automatic=false
		if arg=="--a0": mode=false
		if arg=="--low": life=4
	reset()
	_set_bgm_pause_duck(false)
	_play_bgm("boss",0.8,-7.0)
func reset():
	sound.stop_all()
	d=Model.new(life,automatic,mode)
	lab_saved=false
	result_lab=null
	arena_hunt_part=-1
	lab_report=[]
	lab_lines=[]
	if last_aim>=0:d.target(last_aim)
	d.cue.connect(react)
	events.clear()
	nums.clear()
	sparks.clear()
	time=0
	ready_time=2
	delay=0
	bank=0
	shake=0
	paused=false

	sound.spin(-1)
	_set_bgm_pause_duck(false)
	queue_redraw()
func ago(key):
	return time-events.get(key,-500.0)
func burst(p,amt,hot,force,dir=0):
	if not debris_on:return
	var count:int=int(amt)
	if hot in [FLESH,R,BLOOD]:
		if blood_level<=0:return
		if blood_level==1:count=maxi(1,int(count/3))
	for i in count:
		var v=Vector2.from_angle(randf_range(-PI,PI))*randf_range(55,force)+Vector2(force*dir,-force*.34)
		sparks.append([p,v,time,randf_range(.24,.86),hot if i%3 else H,randf_range(1,5)])
func num(p,value,color,big=false):
	nums.append([p,value,color,time,big])
func react(key,value):
	events[key]=time
	var pt=current_gate_port(d.aim) if d.broken<0 else FOE-Vector2(0,176)
	match key:
		"claw":
			events["impact_pos"]=pt
			sound.play(key,-11,randf_range(.91,1.11),0.42,1)
			num(pt+Vector2(0,-58),"-4",P)
			burst(pt,14,G,265)
			shake=4
			delay=.034
			if d.broken<0 and d.aim==0 and d.joints[0] in [12,4]:
				sound.play("pin",-9,1.0,0.42,1)
				burst(pt+Vector2(-70,0),11,FLESH,380)
		"break":
			pt=current_gate_port(value)
			events["break_pos"]=pt
			sound.play_limb_break(pt.x,"mech","flesh")
			burst(pt,58,FLESH,610,-.34)
			burst(current_gate_port(1-value),32,H,520)
			num(pt+Vector2(-55,-108),"断 肢",H,true)
			shake=18
			delay=.136
		"attach":
			pass
		"pierce","reverse":
			sound.play(key,-1,.91 if key=="pierce" else 1.14,0.42,2)
			burst(FOE-Vector2(10,190),95,R,870,.35)
			num(Vector2(1150,340) if key=="pierce" else Vector2(1294,390),"-"+str(value),H if key=="reverse" else A,true)
			delay=.145 if key=="pierce" else .097
			shake=31
		"enemy":
			sound.play("wound",-6,0.78,0.25,1)
			shake=14
			delay=.094
		"block":
			sound.play("block",-2,1.0,-0.42,2)
			burst(SOCKET+Vector2(60,40),48,H,665)
			num(SOCKET-Vector2(44,103),"格挡",H,true)
		"saw":
			sound.play("claw",-5,1.35,-0.20,1)
			burst(FOE-Vector2(0,150),35,H,450)
			num(Vector2(1120,335),"-12",H,true)
		"wound":
			sound.play("wound",-2,1.0,-0.42,1)
			burst(PLAYER-Vector2(0,122),31,R,517)
			num(PLAYER-Vector2(38,288),"-"+str(value),R,true)
func arena_other_part() -> int:
	if d==null:return 2
	if d.broken==0:return 2
	if d.broken==1:return 0
	return 2 if d.aim==0 else 0

func save_to_lab():
	if lab_saved or d==null or not d.over():return
	lab_saved=true
	var lab=Lab.new(Lab.SAVE,lab_persist())
	lab.load_save()
	lab.record_boss(d.boss==0,d.broken)
	result_lab=lab
	arena_hunt_part=int(lab.data.hunt)
	lab_report=lab.data.report.duplicate()
	lab_lines=lab_report.duplicate()
	if lab.save_error!="":
		pending_lab_save=lab
		lab_lines=[lab.save_error,"离开或重开时将重试保存"]

func retry_lab_save() -> bool:
	if pending_lab_save==null:return true
	# 只重试写入，绝不再次调用 record_boss。
	if not pending_lab_save.save():
		lab_lines=[pending_lab_save.save_error,"离开或重开时将重试保存"]
		return false
	pending_lab_save=null
	lab_lines=lab_report.duplicate()
	return true

func update_game(delta):
	time+=delta
	shake=maxf(0,shake-delta*60)
	if ready_time>0:
		ready_time=maxf(0,ready_time-delta)
		return
	if d.over():
		if not events.has("end"):
			events.end=time
			save_to_lab()
			sound.spin(-1)
			sound.play("victory" if d.boss==0 else "defeat",-3.5,1.0,0.0,2)
			var p=FOE-Vector2(0,174) if d.boss==0 else PLAYER-Vector2(0,124)
			burst(p,111,R,820)
			shake=17
		return
	if ago("attach")>.47 and events.has("attach") and not events.has("weld"):
		sound.play("attach",-3,1.0,-0.42,2)
		burst(SOCKET,26,A if d.broken==0 else H,450)
		events.weld=time
	if d.clock>=400 and d.clock<800 and not d.fired:
		sound.spin((d.clock-400)/400.0)
	else:sound.spin(-1)
	if d.used and d.broken==0 and d.power>=24 and d.clock<=800:
		for j in 3:
			var tag="pin"+str(j)
			if d.clock>=766+12*j and not events.has(tag):
				events[tag]=time
				sound.play("pin",-7,1+j*.19)
				burst(SOCKET+Vector2(66+20*j,0),15,G,570)
	if delay>0:
		delay-=delta
		return
	var slow=ago("break")<.75 or ago("pierce")<.52
	bank+=delta*(.32 if slow else 1.0)
	while bank>=.01 and delay<=0 and not d.over():
		d.tick()
		bank-=.01
		if tick_capture==d.clock:break
func _process(delta):
	mouse=get_global_mouse_position()
	if paused: sound.spin(-1)
	if not paused:
		if automatic and not d.used and d.broken>=0:d.graft()
		update_game(minf(delta,.066))
	while not sparks.is_empty() and time-sparks[0][2]>1.3:sparks.pop_front()
	while not nums.is_empty() and time-nums[0][3]>1.3:nums.pop_front()
	queue_redraw()
	if tick_capture>=0 and d.clock>=tick_capture:
		var shot=tick_capture
		tick_capture=-1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://frame%d.png"%shot))
		print("shot: ",OS.get_user_data_dir())
		get_tree().quit()
func choose(n):
	if paused or d.over() or d.broken>=0:return
	d.target(n)
	last_aim=n
	ready_time=0
	sound.play("click")
func command(code):
	if code in ["room","lab","home","exit","again","switch","low","version","action","0","1","hunt_other"] and not retry_lab_save():return
	match code:
		"hunt_other":
			if d==null or not d.over():return
			if result_lab==null:save_to_lab()
			if result_lab==null or pending_lab_save!=null:return
			result_lab.mark_hunt(arena_other_part())
			arena_hunt_part=int(result_lab.data.hunt)
			if result_lab.save_error!="":
				pending_lab_save=result_lab
				lab_lines=[result_lab.save_error,"离开或重开时将重试保存"]
			else:
				sound.play("click",-10)
			queue_redraw()
		"room":get_tree().change_scene_to_file("res://engine_room.tscn")
		"lab":
			save_to_lab()
			if pending_lab_save!=null:return
			get_tree().change_scene_to_file("res://lab.tscn")
		"exit":get_tree().quit()
		"home":get_tree().change_scene_to_file("res://menu.tscn")
		"mute":
			var hub=get_tree().root.get_node_or_null("AudioHub") if get_tree()!=null else null
			if hub!=null and hub.has_method("toggle_mute"):
				sound.muted=hub.toggle_mute(lab_persist())
			else:
				sound.muted=not sound.muted
				if lab_persist():
					var p=preload("res://preferences.gd").new()
					p.muted=sound.muted
					p.apply_audio()
					p.save()
			if sound.muted:sound.stop_all()
		"shake":shake_on=not shake_on
		"pause":
			if not d.over():
				paused=not paused
				sound.spin(-1)
				_set_bgm_pause_duck(paused)
		"again":reset()
		"switch":
			last_aim=1-d.aim
			reset()
		"low":
			life=44-life
			last_aim=-1
			reset()
			paused=true
		"version":
			mode=not mode
			reset()
			paused=true
		"auto":
			automatic=not automatic
			d.auto=automatic
			if d.auto and not paused and not d.over(): d.graft()
		"0","1":choose(int(code))
		"action":
			if paused:command("pause")
			elif d.over():
				if events.has("end") and ago("end")>1.15:reset()
			elif ready_time>0:choose(d.aim)
			else:d.action()
func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var key={KEY_F1:"room",KEY_1:"0",KEY_2:"1",KEY_LEFT:"0",KEY_RIGHT:"1",KEY_R:"again",KEY_SPACE:"action",KEY_ENTER:"action",KEY_ESCAPE:"pause",KEY_P:"pause",KEY_M:"mute",KEY_H:"low",KEY_V:"version",KEY_T:"auto",KEY_F:"shake",KEY_U:"hunt_other",KEY_Q:"exit"}
		if event.keycode in key:command(key[event.keycode])
	if event is InputEventJoypadButton and event.pressed:
		var pad={JOY_BUTTON_A:"action",JOY_BUTTON_DPAD_LEFT:"0",JOY_BUTTON_DPAD_RIGHT:"1",JOY_BUTTON_START:"pause",JOY_BUTTON_X:"again",JOY_BUTTON_Y:"auto",JOY_BUTTON_B:"switch"}
		if event.button_index in pad:command(pad[event.button_index])
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var pos=get_global_mouse_position()
		for code in buttons:
			if buttons[code].has_point(pos):
				command(code)
				return
		if not paused and not d.over():
			if d.broken<0 and pos.distance_to(current_gate_port(1))<126:choose(1)
			elif d.broken<0 and drill_area().has_point(pos):choose(0)
			elif d.broken>=0 and pos.distance_to(Vector2(707,575))<132:command("action")
func txt(s,x,y,sz,c=P,al=0,classic=false):
	var ft=serif if classic else font
	var w=ft.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var p=Vector2(round(x-al*w*.5),round(y))
	draw_string_outline(ft,p,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color("091016bb"))
	draw_string(ft,p,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func flash(k,len_s):
	return clampf(1-ago(k)/len_s,0,1)
func moving_arm():
	if d.used:
		var a=clampf(ago("attach")/.48,0,1)
		if events["attach"]==events["break"]:a=clampf((ago("break")-.08)/.5,0,1)
		return smoothstep(0,1,a)
	return 0.0
func charge():
	return clampf((d.clock-400)/400.0,0,1)
func gate_port(part,foe,hit,cc):
	return (ARM if part==0 else GUARD)+(foe-FOE)+Vector2(0,sin(time*2.8)*4)

func gate_pose():
	var hit=flash("claw",.17)*.31+flash("pierce",.48)+flash("reverse",.4)+flash("saw",.29)
	var leap=0.0
	if d.clock>900 and d.clock%400>=374 and not d.over():leap=pow((d.clock%400-374)/26.0,3)
	if ago("enemy")<.42 and d.clock>=1200:leap=flash("enemy",.42)**2
	var foe=FOE+Vector2(-leap*539,0)
	var down=smoothstep(.05,1.04,ago("end")) if d.over() and events.has("end") else 0
	if d.boss<=0:foe+=Vector2(143,515)*down
	var hero=PLAYER+Vector2(0,265*down if d.hp<=0 else 0)
	var cc=charge() if d.clock<800 and d.broken!=0 else 0
	return [foe,hero,hit,cc]

func current_gate_port(part):
	var pose=gate_pose()
	return gate_port(part,pose[0],pose[2],pose[3])

func drill_area():
	return Rect2(current_gate_port(0)-Vector2(289,86),Vector2(357,170))

func draw_gate():
	var pose=gate_pose()
	var foe=pose[0]
	var hero=pose[1]
	var hit=pose[2]
	var cc=pose[3]
	var attack=flash("claw",.25)
	if d.clock%100>=85 and not d.over():attack=(d.clock%100-85)/15.0
	glow(foe-Vector2(0,189),400,Color("e044232c"))
	glow(hero-Vector2(0,95),205,Color("16e7e533"))
	for p in [hero,foe]:
		glow(p+Vector2(0,8),260,Color.BLACK,.14)
	warden(foe,time,hit,cc,d.broken>=0)
	hunter(hero,time,flash("wound",.37),attack)
	if d.broken>=0:
		var stump=gate_port(d.broken,foe,hit,cc)
		if blood_level>0:
			glow(stump,72,Color(BLOOD,.8 if blood_level>=2 else .38))
		else:
			glow(stump,52,Color("3b4952",.45))
		ring(stump,29,BR,7)
		ring(stump,32,G,2)
		disk(stump,25,Color("321d18"))
		core(stump,13+2*sin(time*6),BLOOD if blood_level>0 else Color("5f747d"))
	for part in [0,1]:
		var p=gate_port(part,foe,hit,cc)
		if d.broken!=part:
			if part==0:
				var enemy_hit=flash("enemy",.44) if d.clock<1200 else 0.0
				auger(p,PI-.045,244-cc*44+enemy_hit*471,1+enemy_hit*.4,time*(2+cc*3),0,false)
			else:shield(p,1.0,-.14,3,0)
			if d.broken>=0:
				var lock=p+Vector2(-33,-49)
				disk(lock,22,I)
				arc(lock-Vector2(0,3),9,PI,TAU,G,4)
				rect(lock.x-12,lock.y-4,24,16,G)
				disk(lock+Vector2(0,3),3,I)
			elif part==d.aim and not paused:
				var m=p-Vector2(115 if part==0 else 0,0)
				for j in 4:arc(m,117+sin(time*5)*3,j*PI/2+.49,j*PI/2+1.08,G,3)
	if d.broken>=0:draw_loot()
	if d.used and d.broken==0 and not d.fired and d.clock>=693:
		var primed=(d.clock-693)/107.0
		for j in 21:
			var axis=Vector2.from_angle(j*2.4+time)
			var dist=fposmod(27*j-time*296,146)+54
			ln(SOCKET+axis*dist,SOCKET+axis*(dist+23),Color(A,primed*.73),2)
		glow(SOCKET,145,Color(A,primed*.43))
	if debris_on and ago("break")<.69:
		var elapsed=ago("break")
		var st=events.get("break_pos",ARM if d.broken==0 else GUARD)
		for i in 6:
			var q=st+Vector2((i-3)*109*elapsed,-(258+i*33)*elapsed+717*elapsed*elapsed)
			gear(q,10+i,7,BR,elapsed*(6+i))
			rivet(q,4)

	if attack>0 and ago("pierce")>.43 and ago("reverse")>.3:
		var tip=events.get("impact_pos",ARM) if d.clock%100<85 else (current_gate_port(d.aim) if d.broken<0 else FOE-Vector2(0,176))
		var grafted=d.used and ((d.broken==0 and not d.fired) or (d.broken==1 and d.nails>0))
		var start=hero+(Vector2(73,-105) if grafted else Vector2(105,-193))
		var stretch=1-pow(1-attack,4)
		var end=start.lerp(tip,stretch)
		piston(start,end,13)
		claw_tip(end,attack)
		for k in [-1,1]:
			ln(start+Vector2(0,k*11),end+Vector2(-23,k*20),Color(A,.52),2)
	if ago("saw")<.29:
		shield(SOCKET.lerp(FOE-Vector2(0,180),ago("saw")/.29),.45,time*20,0,0)
func claw_tip(point,amount):
	rivet(point,13)
	for side in [-1,1]:
		var bend=point+Vector2(30,side*(18+amount*6))
		var tip=point+Vector2(57,side*5)
		ln(point,bend,I,12)
		ln(point,bend,BR,8)
		ln(point+Vector2(0,-2),bend+Vector2(0,-2),G,3)
		var mid=bend.lerp(tip,.45)+Vector2(4,side*5)
		shape([bend.x-5,bend.y,mid.x,mid.y,tip.x,tip.y,bend.x+2,bend.y-side*8],H,I,2)
		rivet(bend,6)

func draw_loot():
	var start=events.get("break_pos",ARM if d.broken==0 else GUARD)
	var s=moving_arm()
	if d.fired:s=1.0
	var raw=clampf((ago("break")-.08)/.5,0,1)
	var floor_p=Vector2(701,578)
	var origin=start.lerp(floor_p,raw)-Vector2(0,140*sin(raw*PI))
	var p=origin.lerp(SOCKET,s)-Vector2(0,94*sin(s*PI))
	if events.has("attach") and events["attach"]==events["break"]:p=start.lerp(SOCKET,s)-Vector2(0,169*sin(s*PI))
	if d.broken==0 and d.fired:
		p+=Vector2(42,0)*maxf(flash("pierce",.34),flash("reverse",.31))
	var turn=s if d.fired or (events.has("attach") and events["attach"]==events["break"]) else .5*(s+raw)
	if d.broken==0 and d.fired and ago("pierce")>1.29 and ago("reverse")>.55:return
	if d.broken==1 and d.used and d.nails==0 and ago("block")>.25:return
	if d.used:
		piston(PLAYER+Vector2(101,-193),p,17)
	if d.broken==1:
		if d.nails>0 or not d.used or ago("block")<.22:
			shield(p+Vector2(48*s,35*s),.86,turn*TAU-.1,d.nails if d.used else 3,flash("block",.41))
		return
	var r=ago("reverse")
	var a=ago("pierce")
	var extend=0.0
	if d.used and not d.fired and d.clock>=790:extend=pow((d.clock-790)*.1,3)
	if d.fired:
		extend=maxf(1-smoothstep(.19,.64,a),1-smoothstep(.15,.48,r))
		if a>1.25 and r>.55:return
	var zoom=smoothstep(.02,.72,extend)
	if extend>0:
		for i in 12:
			var y=sin(i*43.1+time*29)*100
			var x=fposmod(i*371+time*1660,750)
			ln(p+Vector2(x,y),p+Vector2(x+135,y*.9),Color(A,extend*.54),2+i%5)
		glow(p+Vector2(385,0),651,Color(A,.49*extend),.38)
		for i in 5:
			arc(p+Vector2(300+i*84,0)*extend,zoom*(115-i*8),-1.47,1.47,Color(W,extend*.66),3)
	var ripped=0
	for j in 3:
		var age=ago("pin"+str(j))
		if age<10 or d.fired:ripped+=1
		if age<.48:
			for sign_y in [-1,1]:
				var center=p+Vector2(78+j*25+age*310,sign_y*(70+age*442))
				arc(center,39,age*15,age*15+2.8,G,10)
	auger(p,PI*(1-turn),215+extend*705, .85+zoom*1.28+charge()*.18,time*(-13 if r<.55 else 7),ripped,d.used)
	if d.clock>=400 and d.clock<800:
		if s<.99:
			txt("蓄力转移  %d%%"%roundi(100*charge()),p.x,p.y-123,22,A,1)
		meter(p.x-89,p.y-108,178,9,charge(),A if d.used else G)
func _draw():
	buttons.clear()
	var jitter=Vector2(sin(time*194),cos(time*237))*shake*.65 if shake_on else U
	draw_set_transform(jitter)
	if debris_on:
		for i in 78:
			var p=Vector2(fposmod(i*233+sin(time+i)*13,1600),680-fposmod(i*96+time*(11+i%34),580))
			disk(p,1+(i%3)*.45,Color(H,.28))
	draw_gate()
	draw_set_transform(jitter)
	if d.clock>=400 and d.clock<800 and not d.fired and (d.broken!=0 or d.used):
		var taken=d.broken==0
		var col=A if taken else R
		var dir=1 if taken else -1
		for i in range(11):
			var x=545+48*i+dir*fposmod(time*140,48)
			var y=653
			shape([x,y-11,x+dir*23,y,x,y+11,x+dir*7,y],I if taken else R,col,2)
		glow(Vector2(800,653),528,Color(col,.51),.07)
	for k in ["pierce","reverse","break","block","wound"]:
		var m=flash(k,.38)
		if m<=0:continue
		var pt=FOE-Vector2(0,189) if k in ["pierce","reverse"] else SOCKET
		if k=="break":pt=events.get("break_pos",ARM if d.broken==0 else GUARD)
		var c=A if k=="pierce" else H
		ring(pt,200*(1-m*m),Color(c,m*(.6 if flash_on else .24)),(8 if flash_on else 4)*m)
		if flash_on:
			for j in 19:
				var axis=Vector2.from_angle(j*TAU/19)
				ln(pt+axis*40,pt+axis*(1-m*m)*(210+j%4*60),Color(c,m*m),4*m)
			if k in ["pierce","reverse"]:
				for j in 38:
					var ray=Vector2.from_angle(j*2.4)*Vector2(1.6,.79)
					var at=Vector2(954,464)
					ln(at+ray*(360+(j%7)*30),at+ray*1020,Color(P,m*.55),1+j%4)
			rect(-40,-40,1680,980,Color(c,m**6*.34))
	for z in sparks:
		var age=time-z[2]
		if age>z[3]:continue
		var pos=z[0]+z[1]*age+Vector2(0,575*age*age)
		ln(pos,pos-z[1]*.034,Color(z[4],1-age/z[3]),z[5])
	draw_set_transform(U)
	for n in nums:
		var age=time-n[3]
		if age<.79:
			txt(n[1],n[0].x,n[0].y-age*85,49 if n[4] else 27,Color(n[2],minf(1,(.79-age)*5)),1)
	hud()
func meter(x,y,w,h,f,c):
	rect(x-2,y-2,w+4,h+4,I)
	rect(x,y,w,h,Color("293136"))
	var l=w*clampf(f,0,1)
	rect(x,y,l,h,c)
	rect(x,y,l,2,c.lightened(.42))
func btn(key,x,y,w,h,label,col=P,active=false):
	var box=Rect2(x,y,w,h)
	var over=box.has_point(mouse)
	buttons[key]=box
	cut(x,y,w,h,I.lerp(col,.21 if over else (.105 if active else .024)),col if over or active else M,8)
	txt(label,x+w/2,y+h/2+8,21,col,1)
# 战斗界面的仪表与浮窗共用同一套铜边和刻度。
func hud_band(y,h,top,bottom):
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(1600,y),Vector2(1600,y+h),Vector2(0,y+h)]),PackedColorArray([top,top,bottom,bottom]))

func gauge(x,y,w,h,ratio,c,steps=0):
	var fill=w*clampf(ratio,0,1)
	rect(x-2,y-2,w+4,h+4,BLACK)
	rect(x,y,w,h,Color("253239"))
	if fill>0:
		rect(x,y,fill,h,c.darkened(.35))
		rect(x,y,fill,h*.72,c)
		rect(x,y,fill,1,c.lightened(.45))
		if fill>=3:rect(x+fill-2,y,2,h,c.lightened(.6))
	for j in range(1,steps):
		rect(round(x+j*w/float(steps))-1,y,2,h,Color(BLACK,.76))

func fitted(label,x,y,sz,c,width,align=0):
	var length=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	txt(label,x,y,mini(sz,floori(sz*width/maxf(1,length))),c,align)

func skill_tip(anchor,title,meta,lines,tone):
	var w=458
	var x=clampf(anchor-229,18,1582-w)
	var h=76+lines.size()*29
	var y=707-h
	cut(x,y,w,h,Color("08151afb"),tone,10)
	rect(x+19,y+52,w-38,1,Color(tone,.5))
	txt(title,x+20,y+36,23,tone)
	txt(meta,x+w-20,y+35,17,P,2)
	for i in lines.size():
		fitted(lines[i],x+20,y+81+29*i,18,P if i==0 else MUTED,w-40)
	shape([anchor-9,706,anchor+9,706,anchor,715],tone,I,0)

func hud():
	hud_band(0,150,Color("061216f5"),Color("061216ae"))
	rect(0,149,1600,2,Color(G,.65))
	txt("圣 骸 深 潜",47,57,32,H,0,true)
	btn("room",45,73,215,41,"六槽试战   F1",A)
	txt("铆 骨 司 闸 官",800,63,40,P,1,true)
	for j in [-1,1]:
		ln(Vector2(800+156*j,49),Vector2(800+330*j,49),BR,2)
		rivet(Vector2(800+175*j,49),5)
	gauge(430,86,740,16,d.boss/80.0,R,8)
	txt("%02d  /  80"%d.boss,800,130,19,P,1)
	txt("%05.2f s"%(d.clock*.01),1168,130,18,G,2)
	btn("mute",1290,37,117,46,"静音  M" if not sound.muted else "开声  M",MUTED)
	btn("pause",1420,37,135,46,"暂停  Esc")
	if d.clock>=400 and not d.over():
		var taken=d.broken==0
		var col=A if taken else R
		var msg="夺招  ·  反向贯穿" if taken else "警戒  ·  巨钻贯穿"
		var f=charge()
		if d.clock>=800:
			msg="垂死反扑  ·  肩撞"
			col=R
			f=(d.clock%400)/400.0
		if d.broken==0 and not d.used and d.clock<800:msg="已拆下  ·  等待急接"
		if d.clock>=800 or not d.fired:
			cut(572,162,456,74,Color("090f16f3"),col)
			txt(msg,595,196,23,col)
			txt("%.2f s"%(4*(1-f)),1000,196,23,P,2)
			meter(596,211,407,8,f,col)
	if ready_time>0:
		txt("选 择 破 拆 部 位",800,195,30,H,1,true)
		txt("%.1f 秒后自动进攻"%ready_time,800,230,19,P,1)
	hud_band(747,153,Color("11292cfc"),I)
	ln(Vector2(0,749),Vector2(1600,749),BR,2)
	gear(Vector2(88,819),44,16,BR,time*.12)
	core(Vector2(88,819),25,A)
	txt("素体胚胎",151,799,27,P,0,true)
	txt("%d / 40"%d.hp,443,799,22,A,2)
	gauge(151,817,293,14,d.hp/40.0,A,4)
	meter(151,847,118,6,(d.clock%100)/100.0,G)
	txt("短钳  1.0 s",291,859,17,MUTED)
	if d.armor:txt("护膜 +8",273,799,16,H)
	var call=d.window or (d.broken>=0 and not d.used)
	if call:
		var word="逆转钻头    SPACE" if d.window else "战地急接    SPACE"
		btn("action",510,772,447,91,word,H if d.window else A,true)
		if d.window:meter(532,844,401,7,(900-d.clock)*.01,H)
	else:
		btn("auto",510,786,184,58,"自动急接  T" if automatic else "手动急接  T",A if automatic else H,automatic)
		btn("version",710,786,104,58,"A1   V" if mode else "A0   V")
		btn("again",830,786,127,58,"重试  R")
		txt("对照设置  Esc     /     空格  急接或逆钻",732,875,17,MUTED,1)
	for j in 2:
		var x=1005+j*279
		var card=Rect2(x,771,258,104)
		var selected=j==d.aim
		var color=H if selected else MUTED
		if d.broken<0:
			buttons[str(j)]=card
			if card.has_point(mouse):color=P
		cut(x,771,258,104,I.lerp(color,.15 if selected else .035),color if selected else M)
		var title=["夺钻","拆盾"][j]
		var detail=["快杀   预计承伤 4","三挡   护膜 +8"][j]
		if d.broken>=0:
			detail="破拆成功" if selected else "接口已熔焊"
			if selected:detail="已接驳" if d.used else "等待急接"
			else:
				arc(Vector2(x+219,799),8,PI,TAU,MUTED,3)
				rect(x+209,800,20,14,MUTED)
		txt(str(j+1)+"    "+title,x+21,809,26,color)
		txt(detail,x+21,841,19,P if selected else MUTED)
		meter(x+20,854,214,6,d.joints[j]/float([24,12][j]),color)
	if not paused and not d.over():
		if d.broken<0:
			if buttons["0"].has_point(mouse) or drill_area().has_point(mouse):
				skill_tip(1134,"夺钻","破拆目标  1",["拆下肉钻后急接，将蓄力转到自己身上。","出现逆转提示时，再按一次空格追加 6 点伤害。" if mode else "蓄力完成后自动贯穿司闸官。"],H)
			elif buttons["1"].has_point(mouse) or mouse.distance_to(current_gate_port(1))<126:
				skill_tip(1413,"拆盾","破拆目标  2",["接驳锯盾后获得护膜，亮钉表示剩余格挡次数。","首次格挡弹出锯盘，反击造成 12 点伤害。"],A)
		elif call and buttons.action.has_point(mouse):
			skill_tip(733,"逆转钻头" if d.window else "战地急接","空格",["在窗口结束前按空格追加一击。" if d.window else "接驳已拆下的器官，夺取敌方招式。"],H)
	if d.over() and events.has("end") and ago("end")>1.02:overlay(true)
	elif paused:overlay(false)
func overlay(result):
	buttons.clear()
	rect(0,0,1600,900,Color("04080caa"))
	cut(424,179,752,538,Color("0c151cfb"),G,27)
	var win=d.boss==0
	var title="战 斗 暂 停"
	if result:title="闸 门 开 启" if win else "素 体 停 摆"
	txt(title,800,258,48,H,1,true)
	ln(Vector2(522,290),Vector2(1078,290),BR)
	if result:
		var piece=["暴胀肉钻臂","折跃锯齿盾"][d.broken] if d.broken>=0 else "无"
		txt(("本场战利品   ·   " if win else "已拆下   ·   ")+piece,800,353,30,A,1)
		txt("用时 %.2f s       生命 %d       护膜 %d       %s"%[d.clock*.01,d.hp,d.armor,"二次崩箍" if d.reversed else ("已急接" if d.used else "未急接")],800,415,22,P,1)
		save_to_lab()
		var y0=444
		for line in lab_lines.slice(0,2):
			txt(line,800,y0,19,H,1)
			y0+=26
		btn("again",493,496,190,70,"再打一场  R",P)
		btn("switch",695,496,200,70,"换拆法 · "+("拆盾" if d.aim==0 else "夺钻"),A)
		btn("lab",907,496,197,70,"返回实验室",H,true)
		btn("version",493,581,188,54,"A1  /  切 A0" if mode else "A0  /  切 A1")
		btn("low",699,581,202,54,"挑战 4 血" if life==40 else "恢复满血")
		btn("home",919,581,185,54,"主界面")
		var other_p:int=arena_other_part()
		var marked:bool=(arena_hunt_part==other_p)
		btn("hunt_other",493,646,611,52,("✓ 已标记追猎 · %s（再次点击取消）"%Lab.part_name(other_p)) if marked else ("一键标记追猎另一侧 · %s  U"%Lab.part_name(other_p)),A if marked else H,marked)
	else:
		txt("1 夺钻   ·   2 拆盾   ·   空格 急接或逆钻",800,345,24,P,1)
		txt("切换模式或初始生命会重置本场",800,388,19,MUTED,1)
		btn("low",489,424,193,60,"生命 %d   H"%life)
		btn("version",703,424,193,60,"A1  二次崩箍" if mode else "A0  基准")
		btn("shake",917,424,193,60,"震屏  "+("开" if shake_on else "关"))
		btn("auto",489,511,193,60,"自动急接" if automatic else "手动急接")
		btn("mute",703,511,193,60,"音效  "+("关" if sound.muted else "开"))
		btn("home",917,511,193,60,"主界面")
		btn("pause",489,598,621,65,"继续战斗   SPACE",A,true)

func apply_vfx_prefs(prefs):
	if prefs==null:return
	shake_on=bool(prefs.shake)
	mild_gore=bool(prefs.mild_gore)
	blood_level=clampi(int(prefs.blood_level),0,2)
	debris_on=bool(prefs.debris)
	flash_on=bool(prefs.screen_flash)

func vfx_state() -> Dictionary:
	return {"shake_on":shake_on,"mild_gore":mild_gore,"blood_level":blood_level,"debris_on":debris_on,"flash_on":flash_on}

func setup_stage(with_vault=true):
	if lab_persist():
		var prefs=preload("res://preferences.gd").new()
		prefs.apply_audio()
		automatic=prefs.auto_graft
		apply_vfx_prefs(prefs)
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","PingFang SC"])
	font.font_weight=600
	serif.font_names=PackedStringArray(["SimSun","STSong","Noto Serif CJK SC"])
	serif.font_weight=700
	if with_vault:
		var env=Vault.new()
		add_child(env)
		env.show_behind_parent=true
	add_child(sound)

func _audio_hub():
	return get_tree().root.get_node_or_null("AudioHub") if get_tree()!=null else null

func _play_bgm(track_id:String, fade:float=0.85, target_db:float=-7.0):
	var hub=_audio_hub()
	if hub!=null and hub.has_method("play_bgm_track"):
		hub.play_bgm_track(track_id,fade,target_db)

func _set_bgm_pause_duck(is_paused:bool):
	var hub=_audio_hub()
	if hub!=null and hub.has_method("set_paused_duck"):
		hub.set_paused_duck(is_paused)
