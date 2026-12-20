extends "res://engine_room.gd"
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const TRIALS=["血镰螺旋钻","换壳闸盾","雾囊跳足"]
const TRACK={"A":Vector2(155,345),"B":Vector2(397,240),"C":Vector2(397,450),"D":Vector2(640,345),"E":Vector2(876,240),"F":Vector2(876,450),"G":Vector2(1120,345),"H":Vector2(1405,345)}
const ENEMY_BODY=[
	Rect2(23,57,301,302),
	Rect2(345,139,318,207),
	Rect2(682,95,315,263),
	Rect2(1034,44,288,309),
]
const ENEMY_LIMB=[
	Rect2(29,453,286,256),
	Rect2(352,471,306,195),
	Rect2(711,454,260,240),
	Rect2(1071,433,221,282),
]
const WARDEN_BODY=Rect2(784,0,752,511)
const WARDEN_DRILL=Rect2(0,600,766,302)
const WARDEN_SHIELD=Rect2(898,515,510,494)
var store=Lab.new(Lab.SAVE,lab_persist())
var journey
var trip
var page=""
var elapsed=0.0
var demo=-1
var chain=0
var timeout=-1.0
var log_offset=0
var locked=false
var back_page=""
var curtain
var enemy_tex:Texture2D
var boss_tex:Texture2D
var dispatch=""
var current_speed=0.6
var enemy_flash=[0.0,0.0]
var hitstop=0.0
var fx_particles=[]
var flying_limbs=[]
var last_torn_count=0

func _ready():
	setup_stage()
	sound.synth("link",.28,448,.01,1344,8)
	sound.synth("spore",.16,193,.28,286,352)
	store.load_save()
	journey=Run.new(store)
	trip=journey.r
	demo=int(get_tree().get_meta("reef_demo",-1))
	get_tree().remove_meta("reef_demo")
	curtain=Image.new()
	if curtain.load("res://art/gate/canal.png")==OK:curtain=ImageTexture.create_from_image(curtain)
	else:curtain=null
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	enemy_tex=_load_tex("res://art/reef/enemies.png")
	boss_tex=_load_tex("res://art/gate/parts.png")
	if demo>=0:
		trip=trip.duplicate(true)
		trip.room="H"
		fight()
	elif trip.phase=="fight":fight()
	else:show_page(trip.phase)

func show_page(key):
	page=key
	log_offset=0
	elapsed=0
	timeout=-1
	buttons.clear()
	paused=false
	if key in ["D","G","H"]:timeout=1.65
	if key in ["fork","rest"] and trip.route>0:timeout=3
	if key=="bell" and chain>0 and trip.depth==1:
		if trip.hp<50:trip.stop="生命不足 50%"
		if store.growth_active() and (chain<2 or "jealous" in store.species_instincts(store.organ(int(store.data.growth.uid)).part)):
			trip.stop="请确认活性槽风险"
		if trip.stop=="":timeout=5
		else:chain=0
	queue_redraw()

func enter_room(key):
	journey.start_room(key)
	fight()

func _load_tex(p:String)->Texture2D:
	if not FileAccess.file_exists(p):return null
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(p))!=OK:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _spawn_burst(pos:Vector2,color:Color,count:=10,speed:=260.0):
	for _k in count:
		var ang=randf()*TAU
		var spd=randf_range(speed*.35,speed)
		fx_particles.append({"p":pos,"v":Vector2.from_angle(ang)*spd+Vector2(0,-60),"c":color,"r":randf_range(2.5,6.2),"life":randf_range(.28,.62),"max":.62})

func fight():
	parts=store.circuit_parts()
	loadout=store.combat_effects()
	enemy_flash=[0.0,0.0]
	hitstop=0.0
	fx_particles.clear()
	flying_limbs.clear()
	last_torn_count=0
	if demo>=0:
		parts=Circuit.FIRE.duplicate()
		if demo==2:parts[5]=9
		loadout={}
	lab_applied=true
	reset()
	d=Fight.new(parts,true,true,50 if parts[0]==0 else 0,0,true,loadout)
	d.enter(trip)
	if d.room=="G" and trip.goal==3:d.focus=1
	dispatch={"A":"破拆螳臂 · 可借逆斩","B":"蟹壳保护后排 · 优先破甲","C":"毒蟾藏在后排 · 拆囊抑毒","D":"护膜护送" if trip.path=="B" else "毒液侵蚀","F":"蜕壳巢 · 额外猎获","G":"拆腺阻止修复","H":"拆钻反打 · 拆盾得护膜"}[d.room]
	d.assisted=automatic
	d.sample=demo
	if demo>=0:
		d.targets[0].hp=100000
		d.targets[0].maximum=100000
		d.next_hit=490
		d.targets[0].shell=100000
		d.toughness[0]=100000
	d.pulse.connect(receive)
	show_page("fight")

func receive(kind,src,dst,value,label):
	if kind=="graft":
		callout(label,5)
		sound.play("link",-9)
		if d!=null and d.torn.size()>last_torn_count:
			last_torn_count=d.torn.size()
			var broken_part=d.torn.back()
			var origin=point(0) if d.room=="H" or broken_part==d.creatures[0] else point(1)
			hitstop=0.045
			_spawn_burst(origin,ROSE,16,340.0)
			_spawn_burst(origin,H,10,280.0)
			flying_limbs.append({"part":broken_part,"p":origin,"v":Vector2(randf_range(-90,140),-340),"rot":0.0,"spin":randf_range(-9.0,9.0),"life":0.95})
	else:
		if kind in ["hit","blast","burn","bleed","guard"] and dst>=0 and dst<2:
			enemy_flash[dst]=1.0
			var col=EMBER if kind=="burn" else (ROSE if kind=="bleed" else (H if kind=="blast" else Color("f6dfc0")))
			_spawn_burst(point(dst)+Vector2(randf_range(-28,28),randf_range(-34,18)),col,7 if kind=="hit" else 12,240.0)
		super.receive(kind,src,dst,value,label)

func save_dive(_won):
	if demo<0:journey.settle(d)

func auto_room():
	if page=="fork":return "C" if (trip.route==2 and trip.goal==2) or ((trip.route==1 or trip.goal not in [1,2]) and 3 in store.circuit_parts()) else "B"
	if page=="rest":
		var sp=1 if trip.path=="B" else 2
		return "F" if trip.route==2 and trip.goal==sp and trip.hp>=50 and not store.data.genes.has(str(sp)) else "E"
	if page=="bell":return "deeper"
	return page

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		chain=0
		timeout=-1
		if page=="fight":paused=true

func _process(delta):
	if locked:return
	mouse=get_global_mouse_position()
	elapsed+=delta
	if page=="fight":
		for i in 2:enemy_flash[i]=maxf(0.0,enemy_flash[i]-delta*6.2)
		var next_p=[]
		for pt in fx_particles:
			pt.life-=delta
			if pt.life>0:
				pt.v.y+=560.0*delta
				pt.p+=pt.v*delta
				next_p.append(pt)
		fx_particles=next_p
		var next_f=[]
		for fl in flying_limbs:
			fl.life-=delta
			if fl.life>0:
				fl.v.y+=920.0*delta
				fl.p+=fl.v*delta
				fl.rot+=fl.spin*delta
				next_f.append(fl)
		flying_limbs=next_f
		if hitstop>0.0:
			hitstop=maxf(0.0,hitstop-delta)
			queue_redraw()
			return
		super._process(delta*current_speed)
		if demo>=0 and d.clock>=1200:show_page("demo")
		elif ended>=0 and time-ended>.78:show_page(trip.phase)
	else:
		if timeout>=0:
			timeout-=delta
			if timeout<=0:act(auto_room())
		queue_redraw()

func leave(scene):
	locked=true
	get_tree().change_scene_to_file("res://"+scene+".tscn")

func act(key):
	key=key.trim_prefix("pick")
	if locked:return
	buttons.clear()
	sound.play("click",-15)
	if key=="menu":
		leave("menu")
	elif key=="lab":
		if demo>=0:get_tree().set_meta("reef_back",true)
		leave("lab")
	elif key=="again":fight()
	elif key=="cancel":
		chain=0
		timeout=-1
	elif key=="route":trip.route=(int(trip.route)+1)%3
	elif key=="goal":trip.goal={-1:1,1:2,2:3,3:-1}[int(trip.goal)]
	elif key=="prev":log_offset=maxi(0,log_offset-7)
	elif key=="next":log_offset+=7
	elif key=="chain":chain=(chain+1)%3
	elif key=="side":trip.side=9-int(trip.side)
	elif key=="deeper":
		chain=0
		journey.deeper()
		fight()
	elif key=="finish" or key.begins_with("take_"):
		journey.finish(key.trim_prefix("take_") if key!="finish" else "")
		leave("lab")
	elif key=="kit":
		back_page=page
		chain=0
		show_page("kit")
	elif key=="back":show_page(back_page)
	elif key.begins_with("wear"):
		store.wear_work(int(key.substr(4)))
		show_page(back_page)
	elif key.begins_with("slot"):
		var idx=int(key.substr(4))
		var uid=store.slot_uid(int(store.data.active_preset),idx)
		if uid>=0 and not store.growth_active():store.put_growth(uid)
	elif key=="abort":show_page("confirm")
	elif key=="resume":
		page="fight"
		paused=false
	elif key=="lose":
		d.hp=0
		journey.settle(d)
		show_page("lost")
	elif key in Run.ROOMS:enter_room(key)
	elif page=="fight" and ended<0:
		match key:
			"pause":paused=not paused
			"speed":current_speed=1.0 if current_speed<1 else .6
			"assist":
				automatic=not automatic
				d.assisted=automatic
			"target":
				if d.room=="H":
					if d.torn.is_empty():d.side=9-d.side
				else:
					if d.active(1-d.focus):d.focus=1-d.focus
					d.manual_focus=true
			"borrow":d.borrow()
			"release":d.discharge()

func _input(event):
	if locked:return
	if event is InputEventMouseButton and event.button_index==1 and event.pressed:
		var pos=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(pos):
				act(key)
				return
		if page=="fight" and not paused and ended<0 and d.room=="H" and d.torn.is_empty():
			if pos.distance_to(point(0))<230:d.side=4 if pos.x<1030 else 5
		if page=="fight" and not paused and ended<0 and d.room!="H":
			for i in d.creatures.size():
				if pos.distance_to(point(i))<135:
					d.focus=i
					d.manual_focus=true
	if event is InputEventKey and event.pressed and not event.echo:
		if page=="fight":
			if paused:
				if event.keycode==KEY_ESCAPE:act("pause")
				return
			var keys={KEY_ESCAPE:"pause",KEY_SPACE:"release",KEY_TAB:"target",KEY_E:"borrow",KEY_T:"assist"}
			if event.keycode in keys:act(keys[event.keycode])
		elif event.keycode==KEY_ESCAPE and timeout>0:act("cancel")
		elif event.keycode in [KEY_1,KEY_2,KEY_ENTER]:
			var choices={"start":["A","A"],"fork":["B","C"],"rest":["E","F"],"D":["D","D"],"H":["H","H"],"G":["G","G"]}
			if choices.has(page):act(choices[page][1 if event.keycode==KEY_2 else 0])

func inspect():pass

func cut(x,y,w,h,fill,border=M,corner=10):
	var c=minf(corner,minf(w,h)*.32)
	var sh=PackedVector2Array([Vector2(x+c+2,y+4),Vector2(x+w-c+2,y+4),Vector2(x+w+2,y+c+4),Vector2(x+w+2,y+h-c+4),Vector2(x+w-c+2,y+h+4),Vector2(x+c+2,y+h+4),Vector2(x+2,y+h-c+4),Vector2(x+2,y+c+4)])
	draw_colored_polygon(sh,Color(0,0,0,.42))
	var pts=PackedVector2Array([Vector2(x+c,y),Vector2(x+w-c,y),Vector2(x+w,y+c),Vector2(x+w,y+h-c),Vector2(x+w-c,y+h),Vector2(x+c,y+h),Vector2(x,y+h-c),Vector2(x,y+c)])
	var top_c=fill.lightened(.09)
	var bot_c=fill.darkened(.16)
	draw_polygon(pts,PackedColorArray([top_c,top_c,top_c.lerp(bot_c,.22),bot_c,bot_c,bot_c,bot_c,top_c.lerp(bot_c,.22)]))
	var out=pts.duplicate()
	out.append(pts[0])
	draw_polyline(out,border,2.2,true)
	if w>90 and h>42:
		var m=3.5
		var ci=maxf(2.0,c-2.0)
		var inn=PackedVector2Array([Vector2(x+m+ci,y+m),Vector2(x+w-m-ci,y+m),Vector2(x+w-m,y+m+ci),Vector2(x+w-m,y+h-m-ci),Vector2(x+w-m-ci,y+h-m),Vector2(x+m+ci,y+h-m),Vector2(x+m,y+h-m-ci),Vector2(x+m,y+m+ci),Vector2(x+m+ci,y+m)])
		draw_polyline(inn,Color(border.r,border.g,border.b,.34),1.1,true)
		var rv=Color("c99858") if border==M else border
		for rp in [Vector2(x+10,y+10),Vector2(x+w-10,y+10),Vector2(x+10,y+h-10),Vector2(x+w-10,y+h-10)]:
			disk(rp,2.8,I)
			disk(rp,1.6,rv)

func meter(x,y,w,h,ratio,color):
	var r=clampf(ratio,0.0,1.0)
	rect(x-1,y-1,w+2,h+2,Color("050b0fd8"))
	rect(x,y,w,h,Color("111e26"))
	if r>0.002:
		var fw=w*r
		rect(x,y,fw,h,color)
		rect(x,y,fw,maxf(2.0,h*.36),color.lightened(.35))
		if fw>6:glow(Vector2(x+fw,y+h*.5),h*2.2,Color(color,.55))
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("7a5b3895"),false,1.2)

func creature(sp,p,scale_by,damaged=false,hit_f=0.0,wind=0.0):
	if enemy_tex==null or sp<0 or sp>3:
		return
	var tone=[Color("cf5362"),Color("c98950"),Color("b3c659"),A][sp]
	var wave=sin(time*3.6+p.x*.04)
	var sx=scale_by*(1.0+0.025*wave+wind*.09-hit_f*.10)
	var sy=scale_by*(1.0-0.024*wave-wind*.08+hit_f*.09)
	var rot=hit_f*.14-wind*.07+0.015*wave
	var tint=Color(1.0+hit_f*1.45,1.0+hit_f*.85-wind*.12,1.0+hit_f*.65-wind*.18,1.0)
	# 脚底柔和接触阴影与环境微光
	glow(p+Vector2(0,82*scale_by),142*scale_by,Color(0,.04,.04,.72),.16)
	if wind>0.05:glow(p,155*scale_by,Color(R,.42*wind),.7)

	# 1. 手绘怪物本体（全部朝左面向主角）
	var br:Rect2=ENEMY_BODY[sp]
	var b_sc=[0.84,0.88,0.86,0.82][sp]
	draw_set_transform(p,rot,Vector2(sx,sy)*b_sc)
	draw_texture_rect_region(enemy_tex,Rect2(-br.size*.5,br.size),br,tint)

	# 2. 手绘可破拆器官分层（完好时随呼吸微动，破拆后露出渗血缺口）
	var lr:Rect2=ENEMY_LIMB[sp]
	var mount=[Vector2(-62,14),Vector2(4,-62),Vector2(28,-58),Vector2(18,8)][sp]
	if not damaged:
		var l_sc=[0.56,0.78,0.62,0.56][sp]
		var l_rot=[-.18+wave*.12-wind*.28,wave*.03,wave*.05,-wave*.06][sp]
		var pulse=1.0+0.05*sin(time*5.0+sp) if sp in [2,3] else 1.0
		if sp in [2,3]:
			glow(mount,64,Color(tone,.32+.12*wave))
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,rot+l_rot,Vector2(sx,sy)*b_sc*l_sc*pulse)
		draw_texture_rect_region(enemy_tex,Rect2(-lr.size*.5,lr.size),lr,tint)
	else:
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,0,Vector2(sx,sy)*b_sc)
		glow(Vector2.ZERO,36,Color(R,.65+.2*wave))
		disk(Vector2.ZERO,10,BLOOD)
	draw_set_transform(Vector2.ZERO)

func draw_warden_boss():
	var high=d.targets[0]
	var loss=smoothstep(0,.91,time-ended) if ended>=0 and d.hp>0 else 0.0
	var bosspos=Vector2(1140,655)+Vector2(80,380)*loss+camera
	var hit_f=enemy_flash[0]
	var rem=d.next_hit-d.clock
	var wind=clampf(1.0-rem/115.0,0.0,1.0)
	var lunge=flash("wound",.41)+flash("guard",.41)
	bosspos.x+=wind*24.0-lunge*118.0
	var angle=hit_f*.09+.015*sin(time*2.6)-wind*.05
	var tint=Color(1.0+hit_f*1.3,1.0+hit_f*.75-wind*.1,1.0+hit_f*.55-wind*.15,1.0)
	glow(bosspos+Vector2(0,-12),280,Color(0,.05,.05,.88),.13)
	if wind>0:glow(bosspos+Vector2(-40,-160),190,Color(R,.45*wind))
	if boss_tex:
		draw_set_transform(bosspos,angle,Vector2.ONE*.74)
		draw_texture_rect_region(boss_tex,Rect2(WARDEN_BODY.position-Vector2(1130,500),WARDEN_BODY.size),WARDEN_BODY,tint)
		# 左手：铆骨肉钻（未拆钻时绘制手绘巨钻）
		var drill_broken=4 in d.torn
		var drill_p=bosspos+Vector2(-155,-165).rotated(angle)
		if not drill_broken:
			var d_tint=tint*(1.15 if d.side==4 else 0.92)
			draw_set_transform(drill_p,angle+.04*sin(time*4),Vector2.ONE*(.44+wind*.06))
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_DRILL.position-Vector2(707,752),WARDEN_DRILL.size),WARDEN_DRILL,d_tint)
			if d.side==4:
				draw_set_transform(Vector2.ZERO)
				arc(drill_p+Vector2(-90,0),92,2.1,4.2,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(drill_p,52,Color(R,.7))
		# 右手：折跃锯齿盾（未拆盾时绘制手绘锯盾 + 3 颗亮钉）
		var shield_broken=5 in d.torn
		var shield_p=bosspos+Vector2(-115,-120).rotated(angle)
		if not shield_broken:
			var s_sc=.40
			draw_set_transform(shield_p,angle+time*.08,Vector2.ONE*s_sc)
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_SHIELD.position-Vector2(1153,757),WARDEN_SHIELD.size),WARDEN_SHIELD,tint)
			var nails=ceili(float(high.shell)/maxf(1.0,float(d.toughness[0])/3.0))
			for ni in 3:
				var np=[Vector2(-119,-106),Vector2(127,-106),Vector2(0,148)][ni]
				if ni<nails:
					glow(np,54,Color(1,.72,.22,.78))
					disk(np,13,Color("fffac6"))
			if d.side==5:
				draw_set_transform(Vector2.ZERO)
				arc(shield_p,106,-.8,1.8,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(shield_p,48,Color(R,.65))
		draw_set_transform(Vector2.ZERO)
	else:
		super.draw_targets()
	# 状态粒子（灼烧/流血/锁定）
	var main=bosspos+Vector2(-40,-150)
	if high.marked>d.clock:
		for j in 4:arc(main,88,1.571*j+.24,1.571*j+.98,A,4)
	if high.burn>0:
		for j in mini(12,high.burn*2):
			var f=fposmod(time*1.33+j*.178,1.0)
			var pt=main+Vector2(150*sin(j*13.39),120-f*220)
			glow(pt,44,Color(EMBER,.48*(1-f)))
	if high.blood>0:
		for j in mini(8,high.blood):
			var pt=main+Vector2(140*sin(j*3.75),-10+fposmod(j*37+time*170,160))
			disk(pt,5,BLOOD)
	if lunge>0:
		ln(main,HERO-Vector2(0,125),Color(R,lunge),10*lunge)

func draw_targets():
	if curtain:
		draw_texture_rect(curtain,Rect2(0,0,1600,900),false,Color(.82,.81,.76,.88))
		rect(0,0,1600,694,Color("06141944"))
	var fog={"A":A,"B":EMBER,"C":LIME,"D":A,"F":ROSE,"G":LIME,"H":R}[d.room]
	# 左上柔和丁达尔光束与环境漂浮孢子
	glow(Vector2(760,90),620,Color(1,.92,.72,.11+.04*sin(time*.8)),.55)
	glow(Vector2(1176,540),650,Color(fog,.20),.44)
	for i in 30:
		var a=fposmod(i*.37+time*.24,1.0)
		var air=Vector2(60+i*51+16*sin(time*1.6+i),670-a*460)
		glow(air,9+i%5,Color(fog,sin(a*PI)*.28))
		disk(air,1.8,Color(H,sin(a*PI)*.65))
	for x in [403,1060]:
		glow(Vector2(x,654),196,Color(BLACK,.88),.09)
	if d.room=="H":
		draw_warden_boss()
	else:
		if d.room=="G" and d.active(1) and d.active(0) and d.targets[1].shell>0:
			cord(point(1),point(0),135,LIME,5,(d.clock%400)/400.)
		for i in d.creatures.size():
			if not d.active(i):continue
			var p=point(i)+camera+Vector2(0,6*sin(time*3+i))
			var lunge=flash("wound",.4)+flash("guard",.4)
			var wind=clampf(1.-(d.next_hit-d.clock)/100.,0.,1.)
			p.x+=wind*28-lunge*118+enemy_flash[i]*16.0
			if lunge>0:
				ln(p,HERO-Vector2(0,127),Color(ROSE,lunge),lunge*9)
				arc(HERO-Vector2(0,127),131+54*lunge,-.89,1.13,Color(H,lunge),lunge*6)
			creature(d.creatures[i],p,1.18 if i==0 else .88,d.targets[i].shell<=0,enemy_flash[i],wind)
			if d.victim()==i:arc(p,142 if i==0 else 108,.35,2.75,H,3.5)
	# 飞脱的可破拆器官与打击粒子
	for fl in flying_limbs:
		var alpha=clampf(fl.life*1.4,0.0,1.0)
		var bp=int(fl.part)
		if bp>=0 and bp<4 and enemy_tex:
			var lr:Rect2=ENEMY_LIMB[bp]
			draw_set_transform(fl.p,fl.rot,Vector2.ONE*.55)
			draw_texture_rect_region(enemy_tex,Rect2(-lr.size*.5,lr.size),lr,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
		elif bp in [4,5] and boss_tex:
			var r=WARDEN_DRILL if bp==4 else WARDEN_SHIELD
			draw_set_transform(fl.p,fl.rot,Vector2.ONE*.34)
			draw_texture_rect_region(boss_tex,Rect2(-r.size*.5,r.size),r,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
	for pt in fx_particles:
		var al=clampf(pt.life/pt.max,0.0,1.0)
		glow(pt.p,pt.r*2.8,Color(pt.c.r,pt.c.g,pt.c.b,al*.5))
		disk(pt.p,pt.r*al,Color(pt.c.r,pt.c.g,pt.c.b,al))

func draw_body():
	super.draw_body()
	var base=diver.joints[0]
	if d.reversed_at>=0:
		auger(base+Vector2(44,0),-.14,280,.7,time*3,0,true)
		meter(340,324,303,12,1.0-(d.reversed_at-d.clock)/350.,A)
		txt("逆钻蓄力   %.1f 秒"%((d.reversed_at-d.clock)*.01),340,310,23,A)
	if demo==0:
		for j in 3:arc(base+Vector2(57+22*j,-3),45,-1.6,1.1,ROSE,6)
	if d.molted:
		for j in 6:arc(HERO-Vector2(0,128),174+j*3,-1.22+j*.4,-.86+j*.4,H,10)
	if d.ward>0:arc(HERO-Vector2(0,128),186,-1.42,1.42,Color(A,.65),5)
	if demo==2 and d.targets[0].weak>d.clock:
		for i in 13:glow(ENEMY+Vector2(127*sin(i*17),-104+38*sin(time*3+i)),94,Color(LIME,.28),.53)
	if d.clock-d.flash_tick<52 and d.flash_part in [0,2]:
		arc(point(0),100+(d.clock-d.flash_tick)*2,2.1,4.1,ROSE if d.flash_part==0 else LIME,9)

func heads_up():
	reef_hud()

func reef_hud():
	show_slots()
	# 顶部柔和渐变暗幕 + 古铜装饰细边（取代生硬纯黑矩形）
	var top_a=Color("071218f4")
	var top_b=Color("071218a8")
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1600,0),Vector2(1600,148),Vector2(0,148)]),PackedColorArray([top_a,top_a,top_b,top_b]))
	ln(Vector2(0,148),Vector2(1600,148),Color("8c6639aa"),2.0)
	ln(Vector2(0,151),Vector2(1600,151),Color(0,0,0,.45),2.0)
	txt("泄 压 肉 渠",40,52,30,H,0,true)
	txt(("常压" if trip.depth==1 else "加压")+"   /   "+Run.ROOMS[d.room] if demo<0 else TRIALS[demo]+" · 试样",40,101,23,A)
	for i in d.creatures.size():
		var t=d.targets[i]
		var x=353+421*i
		var tint=H if d.victim()==i else P
		txt(Fight.SPECIES[d.creatures[i]]+"   /   "+Fight.LIMBS[d.part_at(i)],x,43,23,tint)
		txt(str(t.hp),x+372,43,20,P,2)
		meter(x,60,372,11,float(t.hp)/t.maximum,R)
		meter(x,83,372,6,float(t.shell)/d.toughness[i],G)
		txt("已破拆" if t.shell<=0 else ("锁定破拆" if d.victim()==i else "韧性 %d"%t.shell),x,121,18,tint)
		txt("灼烧 %d   流血 %d"%[t.burn,t.blood],x+372,121,18,MUTED,2)
	if d.room=="H" and demo<0:
		txt("每两击震荡穿盾 · 护膜可抵挡",794,72,21,G)
	btn("target",1204,20,219,47,"Tab  切换部位" if d.room=="H" else "Tab  切换目标",H)
	btn("pause",1434,20,135,47,"暂停 Esc")
	btn("assist",1204,80,219,47,"T  自动接驳 "+("开" if automatic else "关"),A)
	btn("speed",1434,80,135,47,"常速" if current_speed<1 else "快进")
	cut(32,510,237,151,I,M)
	txt("生命 %d   膜 %.1f"%[d.hp,d.ward],50,553,21,P)
	meter(50,568,196,11,d.hp*.01,A)
	txt("压力 %d"%d.pressure,50,613,21,H)
	meter(50,628,196,9,d.pressure*.01,EMBER)
	btn("release",19,746,201,63,"空格  放压",H)
	btn("borrow",1384,746,194,63,"E  借招",A if d.grafts.size() else MUTED)
	if d.reversed_at<0:
		var warning="震荡  " if d.room=="H" and d.counter%2==1 and demo<0 else "来袭  "
		txt(warning+"%.1f 秒"%maxf(0,(d.next_hit-d.clock)*.01),800,182,21,R,1)
	if not d.grafts.is_empty() and not d.assisted:txt("按 E 夺招  %.1f 秒"%((d.grafts[0][1]-d.clock)*.01),800,651,24,H,1)
	if d.room=="G" and d.active(1) and d.targets[1].shell>0:txt("母虫修复  %.1f 秒"%((d.next_heal-d.clock)*.01),1240,192,21,LIME)
	if ago("banner")<1.3:txt(banner,800,254,34,H,1,true)
	elif d.clock<320 and demo<0:txt(dispatch,800,242,23,P,1)
	for j in d.messages.size():txt(d.messages[j],36,205+35*j,19,P if j==0 else MUTED)
	if demo>=0:
		btn("lab",40,338,230,55,"退出试样 · %.1f"%((1200-d.clock)*.01),H)
	if paused:
		buttons.clear()
		rect(0,0,1600,900,Color("050d16df"))
		txt("战 斗 暂 停",800,304,42,H,1,true)
		btn("pause",570,370,460,67,"继续战斗",A)
		if demo<0:
			btn("menu",570,455,460,67,"回主界面 · 从本波起点续玩")
			btn("abort",570,540,460,67,"放弃本趟",R)
		else:btn("lab",570,455,460,67,"返回工坊")

func map_draw():
	for edge in ["AB","AC","BD","CD","DE","DF","EG","FG","GH"]:
		var a=TRACK[edge[0]]
		var b=TRACK[edge[1]]
		var done=edge[0] in trip.visited and edge[1] in trip.visited
		ln(a,b,I,16)
		ln(a,b,A if done else BR,6)
		ln(a,b,H,1)
		if edge[1] in options():disk(a.lerp(b,fposmod(elapsed*.5,1.)),6,H)
	for key in TRACK:
		var p=TRACK[key]
		var active=key in options()
		var tint=H if active else (A if key in trip.visited else MUTED)
		if active:glow(p,125,G,.78)
		disk(p,65,I)
		ring(p,63,tint,3)
		ring(p,56,BR,1)
		if key=="E":
			rect(p.x-6,p.y-29,12,58,LIME)
			rect(p.x-29,p.y-6,58,12,LIME)
		elif key=="H":
			if boss_tex:
				draw_set_transform(p+Vector2(2,6),0,Vector2.ONE*.145)
				draw_texture_rect_region(boss_tex,Rect2(-WARDEN_BODY.size*.5,WARDEN_BODY.size),WARDEN_BODY,Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			else:auger(p+Vector2(40,0),PI,87,.42,elapsed,0,false)
		else:creature({"A":0,"B":1,"C":2,"D":0,"F":2 if trip.path=="C" else 1,"G":3}[key],p,.34,key in trip.visited)
		txt(Run.ROOMS[key],p.x,p.y+95,23,tint,1,true)
		if active:buttons[key]=Rect2(p-Vector2(77,72),Vector2(154,177))
		if key in trip.visited:txt("✓",p.x+45,p.y-43,25,A)
		if trip.goal=={"B":1,"C":2,"G":3}.get(key,-2):txt("追猎",p.x+80,p.y-44,19,H)

func options():
	return {"start":["A"],"fork":["B","C"],"rest":["E","F"]}.get(page,[page])

func card(key,x,title,subtitle,tone):
	var area=Rect2(x,611,698,130)
	var selected=area.has_point(mouse) or (timeout>0 and auto_room()==key)
	cut(x,611,698,130,I.lerp(tone,.16 if selected else .04),tone if selected else M,14)
	rect(x+17,639,4,72,tone)
	txt(title,x+48,664,30,tone,0,true)
	txt(subtitle,x+48,710,21,P)
	txt("›",x+652,696,49,tone,1)
	buttons["pick"+key]=area

func _draw():
	if page=="":return
	if page=="fight":
		super._draw()
		return
	buttons.clear()
	if curtain:draw_texture_rect(curtain,Rect2(0,0,1600,900),false)
	rect(0,0,1600,900,Color("07151ace"))
	rect(0,0,1600,129,Color("081015e9"))
	txt("泄 压 肉 渠",68,67,40,H,0,true)
	txt("常压   /   01" if trip.depth==1 else "加压   /   02",72,106,19,G)
	txt("生命    %d / 100"%trip.hp,410,61,23,P)
	meter(410,83,265,10,trip.hp*.01,A)
	var growing=store.growth_active()
	var info="活性槽为空"
	if growing:
		var o=store.organ(int(store.data.growth.uid))
		info=Lab.NAMES[o.part]+"    生长 %d / 2"%store.data.growth.steps
	txt(info,751,74,22,LIME)
	if page not in ["demo","confirm"]:btn("menu" if page!="start" else "lab",1314,38,219,56,"保存并离开" if page!="start" else "返回实验室",G)
	if page in ["start","fork","rest","D","G","H"]:
		map_draw()
		rect(0,579,1600,321,Color("081015ee"))
		if page=="start":
			card("A",80,"01   开闸下潜","当前六槽配装  ·  自动战斗，Tab 锁定，空格放压",A)
			card("kit",822,"02   整备身体","切换收藏或从已装实物选择活性目标",H)
			btn("route",80,780,295,60,"选路 · "+["手动","保命","追猎"][int(trip.route)],P)
			btn("goal",395,780,300,60,"登记目标 · "+("无" if trip.goal<0 else Fight.LIMBS[int(trip.goal)]),LIME)
			btn("side",715,780,290,60,"首领 · 拆"+Fight.LIMBS[int(trip.side)],H)
			if store.data.deep_clear:btn("chain",1025,780,495,60,["潜钟停留","自动再潜一段 · 不押生长","自动再潜一段 · 允许押注 ≥50%"][chain],G)
			else:txt("通过加压后可预约自动再潜",1264,818,21,MUTED,1)
		elif page=="fork":
			card("B",80,"01   剥壳浅滩","前排拆蟹壳 → 换壳闸盾   /   汇流井获得护膜",H)
			card("C",822,"02   毒囊池","后排拆毒囊 → 雾囊跳足   /   汇流井释放毒液",LIME)
		elif page=="rest":
			card("E",80,"01   止血龛","恢复至 %d%%   /   精英战护膜 +%.1f"%[mini(100,trip.hp+25),maxf(0,(trip.hp-75)*.5)],A)
			card("F",822,"02   蜕壳巢","放弃治疗，再猎"+("清理蟹" if trip.path=="B" else "毒蟾")+"   /   额外一波掉落",H)
		else:
			btn(page,318,637,964,74,"前进   /   "+Run.ROOMS[page]+"    ·    "+{"D":"猎场效果生效","G":"首次修复 %d 秒 · 先拆后排腺体"%(3 if trip.depth==2 else 4),"H":"锁定"+Fight.LIMBS[int(trip.side)]+" · Tab 切换"}[page],A)
		if page!="start" and trip.log.size():txt("最近收获    "+trip.log[0],85,826,22,P)
	else:draw_result()
	if timeout>0:btn("cancel",975,795,545,55,"%.1f 秒后自动%s    /    点击取消"%[timeout,"下潜" if page=="bell" else "前进"],H)

func draw_result():
	cut(105,172,1390,593,Color("09151cf7"),BR,20)
	if page=="kit":
		txt("六 席 整 备    /    载入后保留生命与生长",180,245,30,H)
		for j in 6:
			var x=179+(j%3)*423
			var y=283+int(j/3)*86
			var label=store.work_label(j)
			if label!="":btn("wear"+str(j),x,y,396,66,label,P)
			else:txt("第 %d 席   ·   未收藏"%(j+1),x+193,y+42,22,MUTED,1)
		txt("选择一件已装实物放入活性槽" if not store.growth_active() else "本趟已绑定活性目标",180,510,24,A)
		if not store.growth_active():
			for j in 6:
				var uid=store.slot_uid(int(store.data.active_preset),j)
				if uid>=0:btn("slot"+str(j),180+202*j,542,190,56,Lab.NAMES[store.organ(uid).part],H)
		btn("back",565,656,470,65,"返回航线",G)
		return
	if page=="confirm" or page=="demo":
		txt("放弃会清空本趟未固化生长，已得实物保留" if page=="confirm" else "试样结束   ·   12 秒伤害  %d"%d.dealt,800,388,32,H,1)
		btn("resume" if page=="confirm" else "again",375,481,390,69,"继续战斗" if page=="confirm" else "再试一次",A)
		btn("lose" if page=="confirm" else "lab",835,481,390,69,"确认放弃" if page=="confirm" else "返回工坊",P)
		return
	var lost=page=="lost"
	txt("潜 钟   /   "+("战败撤离" if lost else "段尾整备"),166,254,42,R if lost else H,0,true)
	txt("永久入库   ·   营养液 +%d    /    已胜 %d 段"%[trip.amount,trip.wins],168,315,24,A)
	for i in mini(7,trip.log.size()-log_offset):txt(trip.log[i+log_offset],169,362+i*43,22,P)
	if log_offset>0:btn("prev",167,658,193,47,"较新收获",G)
	if log_offset+7<trip.log.size():btn("next",393,658,193,47,"更早收获",G)
	ln(Vector2(675,220),Vector2(675,708),M,2)
	if lost:
		txt("未固化生长已清零，实物和样本保留",745,353,28,P)
		btn("finish",746,548,642,71,"返回实验室",A)
		return
	var opts=journey.candidates()
	txt("返航   /   选择一条本能固化",741,251,29,H)
	if opts.is_empty():btn("finish",742,288,645,64,"安全返航  ·  暂无新候选",A)
	for i in opts.size():
		btn("take_"+opts[i],743+i*329,288,313,64,"固化"+Lab.INSTINCTS[opts[i]][0]+"并返航",A)
	if trip.depth==1:
		txt("加压肉渠   ·   母虫首次修复提前至第 3 秒",745,436,24,H)
		txt("再败会失去未固化生长" if store.growth_active() and not opts.is_empty() else "生命与伤势延续，永久收获不受影响",745,486,22,P)
		if store.growth_active():
			var part=store.organ(int(store.data.growth.uid)).part
			if "jealous" not in store.species_instincts(part):txt("再胜一段可选「嫉妒」",745,529,21,LIME)
		btn("kit",742,570,262,65,"整备换身",P)
		btn("deeper",1026,570,360,65,"继续下潜   ↓",H)
		txt(trip.stop,746,695,21,G)
	else:txt("加压已通过   ·   本趟抵达最深处",745,509,27,LIME)
