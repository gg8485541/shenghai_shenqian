extends "res://diver.gd"
# V3.5 showcase-only rig: adds analytic secondary follow-through, grounded shadow shrink,
# deterministic world-space exhaust steam & sparks, and synced furnace anchors for PointLight2D.
const DELIVERY := "res://docs/diver-layer-delivery.zip"
const GROUPS := {
	"arm": [Vector2i(177,497), "hand", "upper_arm", "forearm", "shoulder_cap"],
	"leg": [Vector2i(288,559), "thigh", "shin", "boot"],
	"head": [Vector2i(320,459), "shell", "side_cap", "visor"],
	"torso": [Vector2i(350,445), "suit_clean"]
}
const SHOULDER := Vector2(102,65)
const ELBOW := Vector2(71,230)
const WRIST := Vector2(94,348)
const HIP := Vector2(66,55)
const KNEE := Vector2(63,300)
const ANKLE := Vector2(66,437)
const SOLE := Vector2(90,538)
const NECK := Vector2(160,371)

var layers := {}
var drawn := {}
var max_seam := 0.0
var prepared := {}
var _steam_tex: GradientTexture2D = null

func load_delivery() -> bool:
	var archive := ZIPReader.new()
	if archive.open(DELIVERY) != OK: return false
	for group in GROUPS:
		for key in GROUPS[group].slice(1):
			var image := Image.new()
			if image.load_png_from_buffer(archive.read_file(group+"/"+key+".png")) != OK: return false
			if image.get_size()!=GROUPS[group][0] or image.detect_alpha()==Image.ALPHA_NONE: return false
			image.fix_alpha_edges()
			image.generate_mipmaps()
			layers[key]=ImageTexture.create_from_image(image)
	archive.close()
	_ensure_steam_tex()
	return layers.size()==11

func _ensure_steam_tex() -> void:
	if _steam_tex != null:
		return
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.75, 1.0])
	g.colors = PackedColorArray([
		Color(0.80, 0.86, 0.89, 1.0),
		Color(0.78, 0.84, 0.87, 0.56),
		Color(0.75, 0.82, 0.86, 0.16),
		Color(0.75, 0.82, 0.86, 0.0),
	])
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = g
	_steam_tex = gt

func paint(key:String, origin:Vector2, p:Vector2, r:float, scale:Vector2, tint:=Color.WHITE):
	at(p,r,scale)
	canvas.draw_texture(layers[key],-origin,tint)
	drawn[key]=true
	at()

func segment(key:String,a:Vector2,b:Vector2,u:Vector2,v:Vector2,width:float,tint:Color):
	var axis:=v-u
	var xf:=Transform2D((b-a).angle(),Vector2(a.distance_to(b)/axis.length(),width),0,a)*Transform2D(-axis.angle(),Vector2.ZERO)
	max_seam=maxf(max_seam,(xf*axis).distance_to(b))
	canvas.draw_set_transform_matrix(root*xf)
	canvas.draw_texture(layers[key],-u,tint)
	drawn[key]=true
	at()

func arm(p:Vector2, upper:float, lower:float, free:bool, near:bool, flex:float) -> Vector2:
	var tint:=Color.WHITE if near else Color("ccbeb3")
	var elbow:=p+Vector2.DOWN.rotated(upper)*65
	var wrist:=elbow+Vector2.DOWN.rotated(lower)*49
	var upper_r:=(ELBOW-SHOULDER).angle_to(elbow-p)
	var lower_r:=(WRIST-ELBOW).angle_to(wrist-elbow)
	if free:
		paint("hand",WRIST,wrist,lower_r+.09+.16*flex,Vector2.ONE*.398,tint)
	segment("upper_arm",p,elbow,SHOULDER,ELBOW,.391,tint)
	segment("forearm",elbow,wrist,ELBOW,WRIST,.40,tint)
	paint("shoulder_cap",SHOULDER,p,upper_r*.64,Vector2.ONE*.399,tint)
	return wrist

func leg(hip:Vector2,foot:Vector2,pitch:float,near:bool):
	var tint:=Color.WHITE if near else Color("aba7a0")
	var ankle:=foot+((ANKLE-SOLE)*.394).rotated(pitch)
	var delta:=ankle-hip
	var d:=maxf(.01,delta.length())
	var shin:=54.0
	var thigh:=maxf(97.0,d-shin+.6)
	var along:=(thigh*thigh-shin*shin+d*d)/(2*d)
	var bend:=sqrt(maxf(0,thigh*thigh-along*along))
	var knee:=hip+(delta*along+Vector2(delta.y,-delta.x)*bend)/d
	segment("thigh",hip,knee,HIP,KNEE,.396,tint)
	segment("shin",knee,ankle,KNEE,ANKLE,.394,tint)
	paint("boot",SOLE,foot,pitch,Vector2.ONE*.394,tint)

func head(neck:Vector2, angle:float, gaze:float, pitch:float):
	var old_root:=root
	var old_look:Vector2=look
	var xf:=Transform2D(angle,Vector2(1-.035*absf(gaze),1),0,neck)
	root=root*xf
	look=xf.affine_inverse()*look
	var shift:=Vector2(3.55*gaze,2.4*pitch)
	paint("shell",NECK,Vector2.ZERO,0,Vector2.ONE*.445)
	paint("side_cap",NECK,Vector2(2.85*gaze,1.5*pitch),0,Vector2.ONE*.445)
	paint("visor",NECK,shift,0,Vector2.ONE*.445)
	eye(Vector2(36,-50)+shift,14,0.0)
	eye(Vector2(-9,-62)+shift*.46,7,.23)
	eye(Vector2(-3,-81)+shift*.36,5,.15)
	canvas.glow(Vector2(36,-50)+shift,25,Color(.18,.98,.91,.16))
	root=old_root
	look=old_look
	at()

func pulse(u:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,u)-smoothstep(c,d,u)

func breath_at(s:float)->float:
	return sin(s*TAU*5.0/12.0)

func ring_osc(u:float, start:float, amp:float, freq:float, damp:float)->float:
	if u<=start:
		return 0.0
	var dt:=u-start
	if dt>1.8:
		return 0.0
	var onset:=smoothstep(0.0,0.04,dt)
	return onset*amp*exp(-damp*dt)*sin(dt*freq)

func _hash1(n:float)->float:
	var v:=sin(n*127.1+311.7)*43758.5453
	return v-floorf(v)

func telescopic_shaft(a:Vector2,b:Vector2):
	var distance:=a.distance_to(b)
	at(a,(b-a).angle()-PI/2)
	canvas.ln(Vector2.ZERO,Vector2.DOWN*distance,Color("281b1b"),23)
	for band in [[19,"514341"],[16,"a17a53"],[10,"dcb782"],[3,"ffe9c1"]]:
		var x:float=(band[0]-19)*.27
		canvas.ln(Vector2(x,0),Vector2(x,distance),Color(band[1]),band[0])
	var barrel:=minf(33,distance*.50)
	canvas.draw_texture_rect_region(layers.forearm,Rect2(-13,0,26,barrel),Rect2(57,287,56,39))
	canvas.draw_texture_rect_region(layers.forearm,Rect2(-10,distance-barrel*.63,20,barrel*.63),Rect2(57,287,56,39))
	for y in [barrel,distance-barrel*.63]:
		for ring in [[6,"2e1d17"],[4,"a66b37"],[1.3,"f5ce81"]]:
			canvas.ln(Vector2(-13,y),Vector2(13,y),Color(ring[1]),ring[0])
	at()

func step_at(phase:float,w:float,near:bool)->Vector3:
	var f:=fposmod(phase+(.5 if near else 0.0),1.0)
	var travel:=1.0-2.0*f/.56
	var lift:=0.0
	var angle:=0.0
	if f>.56:
		var u:=(f-.56)/.44
		travel=-1+2*smoothstep(0,1,u)
		lift=sin(PI*u)*sin(PI*u)
		angle=.27*sin(TAU*u)*lift
	var base:=-62.0 if near else 60.0
	return Vector3(lerpf(base,travel*61+(-9 if near else 9),w),(7 if near else -2)-31*lift*w,angle*w)

func _core_body_at(seconds:float, aim:float)->Dictionary:
	var strike:=seconds-2.0
	var block:=seconds-3.4
	var hurt:=seconds-5.0
	var wind:=pulse(strike,0,.18,.18,.31)
	var drive:=pulse(strike,.17,.32,.40,.93)
	var reach:=pulse(strike,.22,.32,.38,.69)
	var recoil:=pulse(strike,.60,.82,.82,1.12)
	var guard:=pulse(block,0,.27,.79,1.27)
	var impact:=pulse(block,.39,.46,.46,.72)
	var hit:=pulse(hurt,0,.09,.12,.56)
	var recover:=pulse(hurt,.21,.55,.55,.91)
	var walk:=pulse(seconds,6.2,6.61,9.19,9.6)
	var phase:=(seconds-6.2)/1.1
	var swing:=cos((phase-.03)*TAU)*walk
	var free:=seconds>=9.6
	var flex:=pulse(seconds,9.77,10.40,10.97,11.83)
	var breath:=breath_at(seconds)
	var breath_08:=breath_at(seconds-0.08)
	var breath_10:=breath_at(seconds-0.10)
	var breath_16:=breath_at(seconds-0.16)
	var gaze:=clampf(sin(seconds*PI)*.71+aim+.39*drive-.36*guard,-1,1)
	# Slightly heavier idle dip (3.2 px vs 2.4 px) while feet stay glued to the grate.
	var hip:=Vector2(
		-18*wind+36*drive-10*guard-12*hit-10*impact-5*recoil+3*swing,
		-182+3.2*breath+17*wind+13*drive+20*guard+7*impact+7*hit+9*recover+walk*(4.5*cos(2*TAU*phase)-1)
	)
	var tilt:=.052-.153*wind+.215*drive+.085*guard-.12*impact-.255*hit+.09*recover-.045*recoil+.049*walk
	var body:=Transform2D(tilt,hip)
	# Six-barrel exhaust lag (phase +0.10s + damped spring settle, clamped <= 3.4 deg)
	var exh_lag_rot:=clampf(
		-0.055*drive+0.065*wind+0.085*hit+0.024*breath_10
		+ring_osc(strike,0.34,0.045,22.0,6.5)
		+ring_osc(block,0.44,-0.042,24.0,7.0)
		+ring_osc(hurt,0.14,0.050,20.0,5.5)
		+ring_osc(hurt,0.52,-0.036,22.0,6.5),
		-0.06, 0.06
	)
	var exh_lag_y:=2.2*(breath_10-breath)+2.0*walk*cos(2.0*TAU*(phase-0.09))
	var exh_pos:Vector2=body*Vector2(-78-7*gaze,-87+exh_lag_y)
	var exh_rot:float=tilt-0.12+exh_lag_rot
	return {
		"strike":strike,"block":block,"hurt":hurt,
		"wind":wind,"drive":drive,"reach":reach,"recoil":recoil,
		"guard":guard,"impact":impact,"hit":hit,"recover":recover,
		"walk":walk,"phase":phase,"swing":swing,"free":free,"flex":flex,
		"breath":breath,"breath_08":breath_08,"breath_10":breath_10,"breath_16":breath_16,
		"gaze":gaze,"hip":hip,"tilt":tilt,"body":body,
		"exh_pos":exh_pos,"exh_rot":exh_rot,
	}

func _exhaust_mouth_local(s:float, aim:float)->Dictionary:
	var c:=_core_body_at(s,aim)
	# Centered across the 6 hexagonal copper barrel openings relative to piece(7) pivot
	var mouth_offset:=Vector2(-44.0,-56.0).rotated(float(c.exh_rot))
	return {
		"pos": Vector2(c.exh_pos)+mouth_offset,
		"rot": float(c.exh_rot),
		"drive": float(c.drive),
		"impact": float(c.impact),
	}

func _draw_scarf_v35(neck:Vector2, c:Dictionary, seconds:float)->void:
	var data=PIECES["scarf"]
	var tex:=_sheet_of(data[0])
	if tex==null:
		return
	_ensure_scarf_grid()
	var r:Rect2=data[1]
	var piv:Vector2=data[2]
	var tsz:Vector2=tex.get_size()
	var walk:float=c.walk
	var drive:float=c.drive
	var wind:float=c.wind
	var guard:float=c.guard
	var hit:float=c.hit
	var tilt:float=c.tilt
	var strike:float=c.strike
	var block:float=c.block
	var hurt:float=c.hurt
	var breath:float=c.breath
	var breath_16:float=c.breath_16
	var move:float=clampf(maxf(walk,maxf(drive,maxf(guard*0.65,hit*0.9))),0.0,1.0)
	# Soft low-damping fabric spring whip (guide: stiffness=65, damping=6.5, max 15 deg)
	var spring_whip:float=(
		ring_osc(strike,0.34,0.18,15.5,4.8)
		+ring_osc(block,0.44,-0.15,16.5,5.2)
		+ring_osc(hurt,0.12,0.24,14.0,4.5)
		+ring_osc(hurt,0.50,-0.14,15.0,5.0)
	)
	var rot_lag:float=clampf(
		0.055*breath_16-0.11*drive+0.09*wind+0.13*hit+spring_whip,
		-0.26, 0.26
	)
	var lag_y:float=clampf(3.0*(breath_16-breath)+2.5*walk*cos(2.0*TAU*(float(c.phase)-0.14)),-3.5,3.5)
	var base_rot:float=0.25+tilt*0.42+rot_lag-yaw*0.12
	at(neck+_z_off(-26.0)+Vector2(0.0,lag_y),base_rot,Vector2.ONE*0.417)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var cols:=PackedColorArray()
	pts.resize(_scarf_uv.size())
	uvs.resize(_scarf_uv.size())
	cols.resize(_scarf_uv.size())
	for i in _scarf_uv.size():
		var guv:Vector2=_scarf_uv[i]
		var px:Vector2=r.position+guv*r.size
		var p:Vector2=px-piv
		var tail:float=clampf(1.0-guv.x,0.0,1.0)
		var amp:float=pow(tail,1.35)*(1.0+move*0.88)
		# Constant base frequency (no phase jump when speed changes!) + 0.16s delayed billow
		var ph:float=(seconds-0.16)*4.2-tail*6.4+guv.y*2.1
		p.y+=amp*(32.0*sin(ph)+10.0*sin(ph*1.85+guv.y*3.0)+spring_whip*76.0)
		p.x+=amp*(12.0*cos(ph)-34.0*move-22.0*drive+18.0*sin(yaw))
		pts[i]=p
		uvs[i]=px/tsz
		var shade:float=1.0+amp*0.13*cos(ph)
		cols[i]=Color(shade,shade*0.98,shade*0.96,1.0)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_scarf_indices,pts,cols,uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	at()

func _draw_exhaust_particles(seconds:float, aim:float, surge:float, c:Dictionary)->void:
	_ensure_steam_tex()
	var is_closeup:bool=seconds>=9.6
	var cur_rot:float=c.exh_rot
	# 1. Steam Emitter: 12 deterministic world-space trailing puffs (1.20s lifetime = 10 cycles in 12s)
	var steam_life:=1.20
	var steam_count:=12
	for i in steam_count:
		var raw_u:=seconds/steam_life+float(i)/float(steam_count)
		var cyc:=floorf(raw_u)
		var age:=raw_u-cyc
		var dt:=age*steam_life
		var t_emit:=seconds-dt
		if is_closeup and t_emit<9.6:
			continue
		var h1:=_hash1(float(i)*13.7+cyc*31.3)
		var h2:=_hash1(float(i)*29.1+cyc*17.9+4.2)
		var h3:=_hash1(float(i)*47.3+cyc*11.1+9.7)
		var em:=_exhaust_mouth_local(t_emit,aim)
		var em_rot:float=em.rot
		# Box spread across the 6 barrel openings (~28 x 12 local px)
		var box_off:=Vector2(lerpf(-15.0,15.0,h1),lerpf(-7.0,7.0,h2)).rotated(em_rot-0.45)
		var p0:Vector2=Vector2(em.pos)+box_off
		var base_dir:=Vector2(-0.38,-0.92).normalized()
		var spread_ang:=deg_to_rad(lerpf(-18.0,18.0,h3))
		var v0:=base_dir.rotated(spread_ang)*lerpf(42.0,76.0,h2)
		var drag:=1.25
		var drag_t:=(1.0-exp(-drag*dt))/drag
		var curl:=Vector2(sin(dt*4.5+float(i)*1.7)*6.5*age,0.0)
		var pos:=p0+v0*drag_t+Vector2(0.0,-26.0)*0.5*dt*dt+curl
		var emit_surge:float=float(em.drive)
		var rad:=lerpf(13.0,46.0,age)*(1.0+0.22*emit_surge)
		var a:float
		if age<0.25:
			a=smoothstep(0.0,0.25,age)*0.30
		else:
			a=(1.0-smoothstep(0.25,1.0,age))*0.30
		a=clampf(a*(1.0+0.34*emit_surge),0.0,0.38)
		if a<=0.008:
			continue
		var sz:=Vector2(rad,rad)
		canvas.draw_texture_rect(_steam_tex,Rect2(pos-sz,sz*2.0),false,Color(0.82,0.88,0.90,a))

	# 2. Continuous Spark Emitter: 10 particles (idle ~45% active, thrust 100%)
	var spark_life:=0.48
	var spark_count:=10
	for i in spark_count:
		var raw_u:=seconds/spark_life+float(i)*0.173+0.11
		var cyc:=floorf(raw_u)
		var age:=raw_u-cyc
		var dt:=age*spark_life
		var t_emit:=seconds-dt
		if is_closeup and t_emit<9.6:
			continue
		var em:=_exhaust_mouth_local(t_emit,aim)
		var active_ratio:float=clampf(0.45+0.55*maxf(float(em.drive),float(em.impact)),0.45,1.0)
		var slot_p:=_hash1(float(i)*7.3+cyc*19.1)
		if slot_p>active_ratio:
			continue
		_draw_single_spark(em,dt,age,float(i)*23.1+cyc*41.7,1.0+0.35*float(em.drive))

	# 3. Dedicated Thrust & Impact Burst Sparks (strong visual contrast on drill_thrust!)
	var burst_events:=[
		{"t0":2.20,"count":12,"strength":1.25}, # drill thrust发力帧 burst
		{"t0":2.32,"count":8,"strength":1.05},  # sustained thrust sparks
		{"t0":3.84,"count":6,"strength":0.85},  # shield impact flare
		{"t0":5.08,"count":6,"strength":0.80},  # hurt shock flare
	]
	for ev in burst_events:
		var t0:float=ev.t0
		var dt:=seconds-t0
		if dt<=0.0 or dt>=0.52:
			continue
		var age:=dt/0.52
		var em:=_exhaust_mouth_local(t0,aim)
		for k in int(ev.count):
			var k_delay:=_hash1(float(k)*11.3+t0*17.0)*0.08
			var k_dt:=dt-k_delay
			if k_dt<=0.0 or k_dt>=0.46:
				continue
			var k_age:=k_dt/0.46
			_draw_single_spark(em,k_dt,k_age,float(k)*37.9+t0*53.1,float(ev.strength))
	var _unused:=cur_rot+surge

func _draw_single_spark(em:Dictionary, dt:float, age:float, seed_v:float, power:float)->void:
	var h1:=_hash1(seed_v+1.1)
	var h2:=_hash1(seed_v+2.7)
	var h3:=_hash1(seed_v+5.3)
	var em_rot:float=em.rot
	var box_off:=Vector2(lerpf(-15.0,15.0,h1),lerpf(-7.0,7.0,h2)).rotated(em_rot-0.45)
	var p0:Vector2=Vector2(em.pos)+box_off
	var base_dir:=Vector2(-0.40,-0.92).normalized()
	var spread:=deg_to_rad(lerpf(-30.0,30.0,h3))
	var spd:=lerpf(95.0,175.0,h2)*power
	var v0:=base_dir.rotated(spread)*spd
	var damp:=2.6
	var drag_t:=(1.0-exp(-damp*dt))/damp
	var g:=Vector2(0.0,88.0)
	var pos:=p0+v0*drag_t+0.5*g*dt*dt
	var vel:=v0*exp(-damp*dt)+g*dt
	var col:Color
	if age<0.35:
		col=Color("#fff5c8").lerp(Color("#ff7a1c"),age/0.35)
	else:
		col=Color("#ff7a1c").lerp(Color(1.0,0.20,0.0,0.0),(age-0.35)/0.65)
	var alpha:=clampf(1.0-age*age,0.0,1.0)
	col.a=alpha
	var sz:=lerpf(2.8,0.8,age)*clampf(power,0.85,1.25)
	var tail_dir:=vel.normalized() if vel.length()>1.0 else base_dir
	var tail_len:=clampf(vel.length()*0.055,3.0,12.0)*lerpf(1.0,0.35,age)
	canvas.glow(pos,sz*4.2,Color(1.0,0.52,0.12,alpha*0.42))
	canvas.ln(pos-tail_dir*tail_len,pos,col,sz)
	canvas.disk(pos,sz*0.62,Color(1.0,0.97,0.84,alpha))

func prepare_pose(seconds:float, feet:Vector2, zoom:float, aim:float=0.0, mirror:bool=false)->Dictionary:
	var r:=Transform2D(0,Vector2(-zoom if mirror else zoom,zoom),0,feet)
	var c:=_core_body_at(seconds,aim)
	var body:Transform2D=c.body
	var gaze:float=c.gaze
	var core:Vector2=body*Vector2(19+9*gaze,-81)
	var core_world:Vector2=r*(core+Vector2(0.0,8.0))
	var surge:float=clampf(0.40*float(c.wind)+1.15*float(c.drive)+0.32*float(c.impact),0.0,1.35)
	prepared={
		"seconds":seconds,"feet":feet,"zoom":zoom,"aim":aim,"mirror":mirror,
		"root":r,"c":c,"core":core,"core_world":core_world,"surge":surge,
	}
	return {
		"core_world":core_world,
		"surge":surge,
		"guard":float(c.guard),
		"breath":float(c.breath),
		"zoom":zoom,
		"seconds":seconds,
	}

func draw_prepared(host)->void:
	if prepared.is_empty():
		return
	canvas=host
	var seconds:float=prepared.seconds
	var aim:float=prepared.aim
	var c:Dictionary=prepared.c
	t=seconds
	root=prepared.root
	at()
	var strike:float=c.strike
	var block:float=c.block
	var hurt:float=c.hurt
	var wind:float=c.wind
	var drive:float=c.drive
	var reach:float=c.reach
	var guard:float=c.guard
	var impact:float=c.impact
	var hit:float=c.hit
	var walk:float=c.walk
	var phase:float=c.phase
	var swing:float=c.swing
	var free:bool=c.free
	var flex:float=c.flex
	var breath:float=c.breath
	var breath_08:float=c.breath_08
	var gaze:float=c.gaze
	var hip:Vector2=c.hip
	var tilt:float=c.tilt
	var body:Transform2D=c.body
	var core:Vector2=prepared.core
	var surge:float=prepared.surge
	yaw=gaze*.43
	look=Vector2(320+gaze*270,-364+53*cos(seconds*PI))
	state={"walk":walk,"thrust":drive,"block":guard}

	var front:=step_at(phase,walk,false)
	var back:=step_at(phase,walk,true)
	# Overall shadow + independent per-foot grounded contact shadows (shrink & fade when lifted)
	canvas.glow(Vector2(15,5),185,Color(0,0,0,.95),.125)
	for foot in [front,back]:
		var ground_y:=7.0 if foot==back else -2.0
		var lift_ratio:=clampf((ground_y-foot.y)/31.0,0.0,1.0)
		var sh_rad:=78.0*(1.0-0.24*lift_ratio)
		var sh_alpha:=clampf(0.88*(1.0-0.72*lift_ratio),0.16,0.88)
		canvas.glow(Vector2(foot.x+20,ground_y),sh_rad,Color(0,0,0,sh_alpha),.128)

	leg(body*Vector2(27-5*gaze,-4),Vector2(front.x,front.y),front.z,false)
	leg(body*Vector2(-27+5*gaze,-4),Vector2(back.x,back.y),back.z,true)

	var neck:=body*Vector2(3+5*gaze,-158)
	_draw_scarf_v35(neck,c,seconds)
	piece(7,Vector2(c.exh_pos),.367,float(c.exh_rot))
	# Draw exhaust steam & sparks right behind torso/head so they never obscure helmet visor or core!
	_draw_exhaust_particles(seconds,aim,surge,c)

	var shoulder:=body*Vector2(49-8*gaze,-122)
	var hand:=arm(shoulder,-.46-1.05*drive+.38*wind+.28*guard+.18*hit+.28*swing,
		-1.24-.32*drive+.70*guard+.18*hit+.055*breath+.19*swing-.47*wind,free,false,flex)
	if not free:
		# Meat drill secondary follow-through (max +/-4.5 deg = 0.078 rad + tiny axial overshoot)
		var drill_lag_rot:=clampf(
			0.020*(breath_08-breath)
			+ring_osc(strike,0.32,0.062,28.0,9.5)
			+ring_osc(hurt,0.14,0.050,22.0,8.0),
			-0.078, 0.078
		)
		var drill_axial:=5.5*ring_osc(strike,0.32,1.0,26.0,9.5)
		var dir:=-.31+.27*drive+.56*guard-.14*wind-.32*hit+.028*breath+.055*swing+drill_lag_rot
		var base:=hand+Vector2.from_angle(dir)*maxf(6.0,10.0+70.0*reach+drill_axial)
		telescopic_shaft(hand,base)
		piece(0,base,.343,dir-PI)

	paint("suit_clean",Vector2(171,405),hip,tilt,Vector2.ONE*.427)
	piece(4,core,.257,tilt)
	# Restrained inner furnace glow harmonized with PointLight2D + CoreHalo (peaks on drive surge)
	var flicker:=(sin(seconds*23.0)*0.6+sin(seconds*41.0)*0.4)*0.035
	canvas.glow(core+Vector2.DOWN*9,36,Color(1,.50,.08,clampf(.22+.10*breath+flicker+.24*surge,0.08,0.68)),1.32)

	for band in [[32,"301919",5],[25,"8d261b",5],[5,"c64729",1]]:
		canvas.ln(neck+Vector2(-41,band[2]).rotated(tilt),neck+Vector2(36,band[2]+1).rotated(tilt),Color(band[1]),band[0])
	head(neck,.034+.042*breath+.097*gaze+.14*wind+.071*drive-.24*hit+.098*guard-.08*flex,gaze,wind+guard-hit)

	var near:=body*Vector2(-44+9*gaze,-120)
	var wrist:=arm(near,.46+.57*drive-.48*wind-1.60*guard-.24*hit+.026*breath-.32*swing-.58*flex,
		-.26+.54*drive-.42*wind-1.67*guard-.58*hit-.33*swing-1.78*flex,free,true,flex)
	if not free:
		# Saw shield secondary follow-through (max +/-4.0 deg = 0.070 rad + heavy settle)
		var shield_lag_y:=1.8*(breath_08-breath)
		var shield_lag_rot:=clampf(
			ring_osc(block,0.28,0.052,24.0,8.0)
			+ring_osc(block,0.45,-0.065,28.0,8.5)
			+ring_osc(hurt,0.14,0.042,20.0,7.5),
			-0.070, 0.070
		)
		var shield_recoil_x:=-3.5*ring_osc(block,0.45,1.0,26.0,9.0)
		var shield:=wrist+Vector2(3+84*guard-16*impact+shield_recoil_x,-5-9*guard+shield_lag_y)
		if guard>.035: canvas.piston(wrist,shield,21)
		var spin:=.09*sin(seconds*PI*.666667)+TAU*smoothstep(.09,1.15,block)+shield_lag_rot
		var saved:=root
		root=root*Transform2D(0,Vector2(.955-.16*guard+.035*gaze,1),0,shield)
		piece(2,Vector2.ZERO,.331+.05*guard,spin)
		root=saved
		at()
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
