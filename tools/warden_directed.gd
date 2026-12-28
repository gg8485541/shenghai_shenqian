extends "res://tools/warden_fixture.gd"
# Presentation-only variant, driven by the same fight and clock as the reference take.
const ICE=Color("61ffe9")
const PEARL=Color("d9fff8")
const FIRE=Color("ff8833")
const CATCH=0.69
const FLIGHT=23.0
const CORE=Vector2(1140,467)
var wall:=0.0
var pull:= -1.0
var impact:= -1.0
var arm_start:=Vector2.ZERO
var sever_point:=Vector2.ZERO
var cable_start:=Vector2.ZERO
var arm_angle:=0.0
var muzzle:=Vector2.ZERO
var fired:=false
var lens:ShaderMaterial
var focus_weight:=0.0
var rush_sound:AudioStreamPlayer2D

func _ready():
	super._ready()
	var post:=ColorRect.new()
	post.mouse_filter=Control.MOUSE_FILTER_IGNORE
	post.top_level=true
	post.z_index=40
	post.size=Vector2(1600,900)
	lens=ShaderMaterial.new()
	lens.shader=preload("res://tools/warden_lens.gdshader")
	post.material=lens
	add_child(post)
	# Start, length, amplitude, frequency sweep, noise, LP, attack, decay.
	sound.synth_layers("clutch",0.75,[
		[0,.32,.78,164,43,.33,.66,.002,4],[.035,.18,.65,1250,540,.52,.92,.001,4],
		[.091,.59,.49,2300,1960,.1,1,.001,6],[.092,.6,.4,350,80,.29,.5,.004,4]],36,.2)
	sound.synth_layers("lance",.54,[
		[0,.48,.8,135,720,.87,.44,.21,.7],[.16,.35,.65,220,46,.48,.32,.04,1],
		[.04,.32,.19,840,2150,.11,1,.16,1]],18,.24)
	sound.synth_layers("breach",1.55,[
		[0,.17,.85,270,43,.64,.86,.001,4],[.004,1.28,.73,89,26,.16,.38,.003,2.9],
		[.016,1.44,1.12,188,37,.94,.075,.013,3],[.082,.86,.38,1800,418,.82,.72,.003,4],
		[.155,.77,.39,91,37,.45,.36,.02,3]],79,.34)
	sound.synth_layers("wreck",.71,[
		[0,.64,.83,112,36,.71,.22,.004,3],[.034,.24,.39,1540,930,.78,.9,.001,5],
		[.125,.57,.65,202,45,.85,.24,.01,3],[.245,.35,.25,1250,820,.35,.7,.002,4]],56,.24)
	rush_sound=AudioStreamPlayer2D.new()
	rush_sound.bus=&"SFX"
	rush_sound.position=Vector2(930,450)
	rush_sound.max_distance=5000
	add_child(rush_sound)
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=24000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=24000
	var data:=PackedByteArray()
	data.resize(48000)
	var rng:=RandomNumberGenerator.new()
	rng.seed=921
	var hiss:=0.0
	for i in 24000:
		var phi:=TAU*i/24000.0
		hiss=lerpf(hiss,rng.randf_range(-1,1),.45)
		var gear:=sin(phi*76)*.28+sin(phi*152)*.15+sin(phi*611+sin(phi*38)*3)*.053
		var grind:float=(.18+.82*pow(abs(sin(phi*11)),6))*(.42*hiss+sin(phi*301)*.14)
		data.encode_s16(i*2,int((gear+grind)*23100))
	wav.data=data
	rush_sound.stream=wav
	rush_sound.volume_db=-36
	rush_sound.play()

func receive(kind,src,dst,value,label):
	if kind=="windup" and dst==0:
		sound.play_at("clutch",955,-7,.66,2)
		return
	if kind=="limb_break" and value==4:
		var pose:=machine_pose(false)
		arm_angle=pose.angle+.04*sin(time*4)
		sever_point=pose.root
		arm_start=pose.root+Vector2(-323,0).rotated(arm_angle)*(.44+pose.wind*.06)
		pull=0
	super.receive(kind,src,dst,value,label)
	if kind=="limb_break":
		flying_limbs.clear()
		sound.play_at("wreck",960,-5.8,1.45,2)

func _on_moment(key:String,idx:int,part:int):
	super._on_moment(key,idx,part)
	if key=="reversal":
		impact=0
		sound.play_at("breach",1130,-4.6,1.0,2)

func spool()->float:
	if pull>=0 or d.targets[0].windup<=0:return 0
	return smoothstep(0,215,250.0-d.targets[0].windup)

func pressure_up()->float:
	if pull<CATCH or impact>=0:return 0
	return smoothstep(CATCH,2.96,pull)

func flight()->float:
	if impact>=0:return 1.0
	if not _counter_charging():return 0
	return clampf(1.0-(d.reversed_at-d.clock)/FLIGHT,0,1)

func take_frame(frame:int,dt:float):
	wall+=dt
	if pull>=0:
		pull+=dt
		if pull>=CATCH and pull-dt<CATCH:sound.play_at("clutch",435,-4,1,2)
	if impact>=0:
		impact+=dt
		if rush_sound.playing:rush_sound.stop()
		if impact>=.78 and impact-dt<.78:sound.play_at("wreck",1280,-5,.89,2)
		if impact>=1.58 and impact-dt<1.58:sound.stop_all()
	super.take_frame(frame,dt)
	var w:=spool()
	var p:=pressure_up()
	var f:=flight()
	if f>0 and not fired:
		fired=true
		rush_sound.stop()
		rush_sound.stream=null
		sound.play_at("lance",590,-3,1,2)
	rush_sound.position.x=950 if pull<0 else 470
	rush_sound.pitch_scale=.61+1.12*w+1.43*p
	rush_sound.volume_db=(-31+20*w) if pull<0 else (-54 if pull<CATCH or f>0 else -23+14*p)
	# Animate the world transform. The HUD is drawn in inverse coordinates below.
	var lean:=w if pull<0 else 1.0-smoothstep(.03,.65,pull)
	var catch_zoom:=smoothstep(.14,.94,pull)*(1.0-smoothstep(0,.9,f))
	var kick:=0.0 if impact<0 else 1.0-smoothstep(.11,1.2,impact)
	var zoom:=1.0+.197*lean+(.145+.11*p)*catch_zoom+.141*f*(1.0-smoothstep(.26,1.36,impact))+.056*kick
	var center:=Vector2(800+29*lean-82*catch_zoom+44*f*(1.0-smoothstep(.25,1.36,impact)),563)
	scale=Vector2.ONE*zoom
	position=Vector2(800,563)-center*zoom
	var pulse:=maxf(lean,catch_zoom)
	focus_weight=pulse
	lens.set_shader_parameter("focus",pulse)
	lens.set_shader_parameter("tint",catch_zoom)
	lens.set_shader_parameter("age",impact)
	lens.set_shader_parameter("strike",(transform*CORE)/Vector2(1600,900))
	lens.set_shader_parameter("power",maxf(0,sin(f*PI)))

func _set_bg_layer(tex:Texture2D,box:Rect2,zone_key:String,for_map:bool=false):
	super._set_bg_layer(tex,box,zone_key,for_map)
	if bg_mat:
		var kick:=0.0 if impact<0 else 1.0-smoothstep(.10,.8,impact)
		bg_mat.set_shader_parameter("exposure",.62-.16*focus_weight-.21*kick)
		bg_mat.set_shader_parameter("saturation",.78-.15*focus_weight-.30*kick)

func machine_pose(bell:bool)->Dictionary:
	if bell:return super.machine_pose(true)
	var w:=spool()
	var recoil:=0.0 if pull<0 else sin(PI*clampf(pull/.52,0,1))
	var slump:=smoothstep(.33,.81,impact)
	var slam:=sin(PI*smoothstep(.8,1.03,impact))
	var feet:=Vector2(1140+27*w+39*recoil+65*smoothstep(.08,.52,impact),655+76*slump-11*slam)
	var angle:float=.018*sin(time*2.6)-.086*w+.12*recoil+.115*smoothstep(.045,.4,impact)-.26*slump
	var xf:=Transform2D(angle,Vector2.ONE*.74,0,feet)
	var socket:=xf*EnemyDraw.warden_port(4,time,w)
	return {"feet":feet,"wind":w,"lunge":0.0,"angle":angle,"root":socket,
		"plate":xf*EnemyDraw.warden_port(5,time,w),"aim":socket+Vector2(-145,0).rotated(angle)}

func draw_warden_boss():
	var pose:=machine_pose(false)
	var w:=spool()
	var sock:Vector2=pose.root+camera
	if w>0:
		glow(sock+Vector2(-145,0),340,Color(FIRE,.46*w),.56)
		glow(Vector2(949,651),380,Color(FIRE,.43*w),.11)
	if impact>=0:
		glow(CORE,380,Color(ICE,.62*(1.0-smoothstep(.1,.72,impact))))
		var drop:=smoothstep(.17,.86,impact)
		enemy_flash[0]*=1.0-drop
	if impact<.14:
		super.draw_warden_boss()
	else:
		collapse(pose)
	if w>0:
		var tip:=sock+Vector2(-680*(.44+.06*w),0).rotated(pose.angle+.04*sin(time*4))
		glow(tip,130,Color(FIRE,.7*w),.58)
		for i in 34:
			var t:=fposmod(i*.618+wall*(.72+i%5*.09),1.0)
			var s:=Vector2.from_angle(i*2.4+wall*1.3)*Vector2(265,154)
			var a:=tip+s*(1.0-t)
			ln(a,a+s*.055,Color(H,w*sin(PI*t)*.9),1.6)
		spiral(sock,tip,48,w,FIRE)
		glow(tip,19,Color(W,.87*w))
	if pull>=0 and pull<.76:
		fragments(arm_start+Vector2(151,-8),pull,1.0)
	if impact>=0:
		var k:=smoothstep(.05,.54,impact)
		glow(pose.feet+Vector2(0,-167),199,Color(BLACK,.62*k),.85)
		if impact>.7:
			var t:=impact-.7
			for i in 34:
				var a:=fposmod(i*.637,1.0)
				var q:=Vector2(1195+(a-.5)*(274+499*sqrt(t)),660-t*(38+i%6*19))
				glow(q,45+t*48,Color(Color("b39068"),.4*(1.0-smoothstep(.1,.94,t))),.54)

func joint_piece(tex:Texture2D,region:Rect2,pivot:Vector2,base:Transform2D,roll:float,tone:Color):
	var xf:=base*Transform2D(roll,pivot-EnemyDraw.WARDEN_PIVOT)
	draw_set_transform_matrix(xf)
	draw_texture_rect_region(tex,Rect2(region.position-pivot,region.size),region,tone)
	draw_set_transform(Vector2.ZERO)

func collapse(pose:Dictionary):
	# Rotate the front and rear claws independently as the heavy shell lands.
	var layers:=enemy_draw._load_boss_layers(EnemyDraw.WARDEN_LAYERS,Vector2(752,511))
	if layers.size()!=3:
		super.draw_warden_boss()
		return
	var k:=smoothstep(.29,.8,impact)
	var base:=Transform2D(pose.angle,Vector2.ONE*.74,0,pose.feet+camera)
	var offset:=EnemyDraw.WARDEN_PIVOT
	var lit:=1.0-smoothstep(.135,.31,impact)
	var tone:=Color.WHITE.lerp(Color("7a7e78"),k)+Color(.62,.54,.28,0)*lit
	glow(Vector2(pose.feet.x,661),347,Color(BLACK,.89),.094)
	joint_piece(layers[0],Rect2(0,0,752,298),offset,base,0,tone)
	joint_piece(layers[0],Rect2(0,298,446,213),Vector2(343,337),base,.82*k,tone)
	joint_piece(layers[0],Rect2(446,298,306,213),Vector2(570,336),base,-.40*k,tone)
	joint_piece(layers[1],Rect2(0,0,752,511),offset,base,0,tone)
	joint_piece(layers[2],Rect2(156,132,196,182),offset,base,0,tone)
	joint_piece(layers[2],Rect2(0,314,355,197),Vector2(238,341),base,.94*k,tone)
	joint_piece(layers[2],Rect2(355,280,182,231),Vector2(440,344),base,-1.09*k,tone)
	var drop:=smoothstep(.22,.81,impact)
	var plate:Vector2=pose.plate+camera+Vector2(80*drop,83*drop-37*sin(PI*drop))
	draw_set_transform(plate,time*.45+drop*2.7,Vector2(.40,.40-.24*drop))
	draw_texture_rect_region(boss_tex,Rect2(WARDEN_SHIELD.position-Vector2(1153,757),WARDEN_SHIELD.size),WARDEN_SHIELD,tone)
	draw_set_transform(Vector2.ZERO)
	for i in 14:
		var age:=impact-.17-.063*i
		if age<=0 or age>.84:continue
		var q:Vector2=pose.root+Vector2(-age*(126+40*cos(i*3.8)), -age*158+sin(i*3.1+age*6)*24)
		glow(q,16+64*age,Color(Color("c0d0bc"),.49*(1.0-age/.84)))

func spiral(a:Vector2,b:Vector2,r:float,intensity:float,col:Color):
	var ax:=(b-a).normalized()
	var normal:=ax.orthogonal()
	for i in 3:
		var prev:=a
		for j in range(1,54):
			var t:=j/53.0
			var phi:=t*11.4-wall*17+i*TAU/3
			var x:=r*(1.0-t)*sin(phi)
			var pt:=a.lerp(b,t)+normal*x+ax*(r*.19*cos(phi))
			var opacity:=intensity*(.5+.5*cos(phi))*sin(PI*t)
			ln(prev,pt,Color(col,opacity*.48),5.8)
			ln(prev,pt,Color(PEARL.lerp(col,.38),opacity),1.55)
			prev=pt

func fragments(origin:Vector2,t:float,power:float):
	if t<0 or t>1.15:return
	for i in 84:
		var a:=i*2.399
		var direction:=Vector2(cos(a),sin(a)*.79)
		var speed:float=(180+fposmod(i*174.37,550))*power
		var u:=t/(.36+.62*fposmod(i*.79,1.0))
		if u>=1:continue
		var pos:=origin+direction*speed*(t-.37*t*t)+Vector2(0,367*t*t-113*t)
		var fade:=1.0-smoothstep(.18,1.0,u)
		if i%5==0:
			draw_set_transform(pos,a+6*t)
			var size:float=(4+i%6)*power
			draw_colored_polygon(PackedVector2Array([Vector2(-size,0),Vector2(0,-size*.7),Vector2(size*1.8,0),Vector2(0,size*.27)]),Color(BR,fade))
			ln(Vector2(-size,0),Vector2(0,-size*.7),Color(H,fade),2)
			draw_set_transform(Vector2.ZERO)
		else:
			var end:=pos-direction*(5+i%17)*fade
			ln(pos,end,Color(FIRE,.42*fade),4.7)
			ln(pos,end,Color(W,fade),1.6)
			glow(pos,8,Color(FIRE,.63*fade))

func drill(center:Vector2,angle:float,sc:float):
	draw_set_transform(center,angle,Vector2.ONE*sc)
	draw_texture_rect_region(boss_tex,Rect2(-WARDEN_DRILL.size*.5,WARDEN_DRILL.size),WARDEN_DRILL,Color(1.18,1.18,1.13))
	draw_set_transform(Vector2.ZERO)

func _draw_counter_mount(hand:Vector2):
	var p:=pressure_up()
	var f:=flight()
	var socket:=hand+Vector2(13,-1)
	var hub:=socket+Vector2(89-23*p,-12)
	var dir:=(CORE-hub).normalized()
	if pull<CATCH:
		var u:=smoothstep(.035,CATCH,pull)
		var center:=arm_start.lerp(hub,u)-Vector2(0,143*sin(PI*u))
		var angle:=lerpf(arm_angle,PI+dir.angle(),smoothstep(.13,.88,u))
		glow(center,149,Color(ICE,.39),.64)
		for line in 3:
			var prev:=center
			for i in range(1,30):
				var v:=i/29.0
				var pt:=center.lerp(socket,v)+Vector2(0,sin(v*PI)*(46-31*line+18*sin(wall*13+line)))
				ln(prev,pt,Color(ICE,(.28+.4*line/2)*sin(PI*u)),2.6-line*.5)
				prev=pt
		drill(center,angle,lerpf(.50,.285,u))
		return
	if f<=0:
		muzzle=hub
		glow(hub,139+39*p,Color(ICE,.32+.29*p),.62)
		glow(Vector2(410,650),235,Color(ICE,.37*p),.14)
		ln(socket,hub,BLACK,19)
		ln(socket,hub,G,8)
		drill(hub,PI+dir.angle(),.285)
		var tip:=hub+dir*99
		spiral(socket,tip,44,.57+.43*p,ICE)
		for i in 24:
			var v:=fposmod(i*.63+wall*(.8+i%4*.14),1)
			var pt:=tip+Vector2.from_angle(i*2.4)*Vector2(154,98)*(1-v)
			disk(pt,1.8,Color(PEARL,p*sin(v*PI)))
		glow(tip,49,Color(ICE,.75*p))
		coupling(socket,p)
	else:
		lance(f)

func coupling(socket:Vector2,p:float):
	var t:=clampf((pull-CATCH)/.38,0,1)
	for i in 2:
		var turn:=i*PI+wall*2.5
		arc(socket,21+46*sqrt(t),turn,turn+2.7,Color(ICE,1-t),3)
	disk(socket,15,BLACK)
	ring(socket,13,G,3)
	arc(socket,18,-PI/2,-PI/2+.01+TAU*p,ICE,2.5)
	disk(socket,6,PEARL)
	glow(socket,28,Color(ICE,.64))

func lance(f:float):
	var u:=f*f*.53+f*.47
	var dir:=(CORE-muzzle).normalized()
	var center:=muzzle.lerp(CORE-dir*108,u)
	if impact>=0:center+=dir*680*smoothstep(.025,.38,impact)
	var fade:=1.0-smoothstep(.07,.44,impact)
	var start:=muzzle.lerp(center,smoothstep(.04,.45,impact))
	if fade<=0:return
	glow(center,205,Color(ICE,.8*fade),.42)
	for j in 17:
		var a:=fposmod(j*.619+wall*3,1)
		var pt:=start.lerp(center,a)+dir.orthogonal()*sin(j*23.4)*51
		ln(pt,pt-dir*minf(95,start.distance_to(center)*.23),Color(ICE,.36*fade),1.7)
	for w in [54,26,11,4]:
		ln(start,center,Color(ICE if w>4 else PEARL,fade*(.10 if w>11 else .84)),w)
	if start.distance_to(center)>20:spiral(start,center,67,fade,ICE)
	drill(center,PI+dir.angle(),.285+.079*u)
	spiral(center-dir*138,center+dir*128,51,fade,ICE)
	for j in 4:
		var k:=clampf((u-j*.19)*2.5,0,1)
		if k<=0 or k>=1:continue
		var at:=muzzle.lerp(CORE,.19*j)
		draw_set_transform(at,dir.angle(),Vector2(.27,1))
		ring(Vector2.ZERO,23+79*sqrt(k),Color(ICE,(1-k)*.9),5)
		draw_set_transform(Vector2.ZERO)

func blast_fx():
	var t:=impact
	if t<.44:lance(1)
	var v:=clampf(t/.53,0,1)
	if v<1:
		var rad:=20+243*sqrt(v)
		glow(CORE,275,Color(ICE,.9*(1-v)),.68)
		glow(CORE,154,Color(PEARL,1-v))
		for i in 9:
			var angle:=i*TAU/9+v*.64
			arc(CORE,rad,angle,angle+.55,Color(ICE,.77*(1-v)),1+4*(1-v))
			var axis:=Vector2.from_angle(angle)
			var reach:=rad*(.88+.33*sin(i*31))
			ln(CORE+axis*reach*v,CORE+axis*reach,Color(W,1-v),2+3*(1-v))
		var along:=Vector2(1,-.09)
		ln(CORE-along*620,CORE+along*620,Color(PEARL,.85*(1-v)),1+8*(1-v))
	fragments(CORE,t,1.47)
	if t>.77:fragments(Vector2(1190,676),t-.77,.68)

func sever():
	# A brief arcing pressure blade follows the active claw's actual cooldown.
	var lead:float=float(d.cd[0])
	if pull>=.29 or (pull<0 and lead>17):return
	var u:=1.0 if pull>=0 else pow(clampf(1.0-lead/17,0,1),1.42)
	if pull<0:
		cable_start=diver.joints[0]+Vector2(64,0)
		sever_point=machine_pose(false).root
	var cut_at:=sever_point
	var fade:=1.0-smoothstep(.025,.21,pull)
	var tail:=maxf(0,u-.46)+.48*smoothstep(0,.19,pull)
	var pt:=cable_start
	for j in 26:
		var k:=j/25.0
		var f:=lerpf(tail,u,k)
		var next:=cable_start.lerp(cut_at,f)+Vector2(0,-67*sin(f*PI))
		if j>0:
			ln(pt,next,Color(ICE,.18*k*fade),14*k+.5)
			ln(pt,next,Color(PEARL,k*fade),3*k+.5)
		pt=next
	if pull<0:
		glow(cable_start,52,Color(ICE,.68*(1-u)))
		glow(pt,48,Color(ICE,.76))
		for side in [-1,1]:
			var offset:=Vector2(0,26*side).rotated(.19)
			ln(pt-offset-Vector2(31,6),pt,Color(PEARL,.94),3)
	else:
		var axis:=Vector2(.57,-.82)
		var extent:=116.0+62*smoothstep(0,.24,pull)
		glow(cut_at,134,Color(PEARL,fade*.84))
		for side in [-1,1]:
			var dir:Vector2=axis*side
			draw_colored_polygon(PackedVector2Array([cut_at+dir.orthogonal()*7,cut_at+dir*extent,cut_at-dir.orthogonal()*7]),Color(PEARL,fade))

func heads_up():
	sever()
	if impact>=0:blast_fx()
	draw_set_transform_matrix(transform.affine_inverse())
	reef_hud()
	if pull>=0 and pull<CATCH:
		var a:=1.0-smoothstep(.31,.61,pull)
		txt("打断",1048,342-48*pull,23,Color(H,a),1)
	if pull>=CATCH and impact<0:
		seal("完美夺招","肉钻  ·  已接驳",ICE,pull-CATCH,1.36)
	if impact>=.14:
		seal("夺招反杀","逆转钻头  ·  贯穿",H,impact-.14,1.66)
	draw_set_transform(Vector2.ZERO)

func seal(title:String,sub:String,col:Color,age:float,life:float):
	var a:=smoothstep(0,.09,age)*(1-smoothstep(life-.24,life,age))
	if a<=0:return
	var pos:=Vector2(775,317+13*(1-smoothstep(0,.21,age)))
	glow(pos,267,Color(BLACK,.94*a),.47)
	glow(pos,195,Color(BLACK,.75*a),.39)
	var ext:=smoothstep(0,.32,age)
	for side in [-1,1]:
		var p:=pos+Vector2(side*112,0)
		var q:=p+Vector2(side*120*ext,0)
		ln(p,q,Color(col,.82*a),1.5)
		glow(p,19,Color(col,.53*a))
		for i in 3:
			var x:=p+Vector2(side*i*10,0)
			ln(x-Vector2(2,4-i),x+Vector2(2,4-i),Color(col,a),1.8)
	for item in [[title,serif,48,15,col],[sub,font,19,51,P]]:
		var face:Font=item[1]
		var size:int=item[2]
		var pt:=pos+Vector2(-face.get_string_size(item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,item[3])
		draw_string_outline(face,pt,item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color(BLACK,a*.87))
		draw_string(face,pt,item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(item[4],a))
