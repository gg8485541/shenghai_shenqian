extends "res://tools/vine_lance/preview.gd"

const Mantis=preload("res://tools/vine_lance/mantis.gd")
const FLIGHT:=.075
const CUT:=Mantis.SLICE
const ZOOM:=1.31
const TARGET:=Vector2(1080.,400.)
var shots:Array[Dictionary]=[]
var trail:=PackedVector2Array()

func configure_loadout():
	hunter=Mantis.new()
	title="圣骸深潜    /    血镰 · 三联铆钉铳"
	duration=3.9
	cues=[[.33,"attach",-11.,1.30,-.5],[1.34,"pin",-9.,.87,-.48],
		[1.77,"whip",-9.,1.04,-.3],[1.94,"claw",-8.,.90,.05],
		[CUT,"limb_break_mech",-4.,.85,.39],[2.04+STOP,"footstep",-6.,.76,.1],
		[2.6+STOP,"reverse",-14.,1.37,-.1],[2.9+STOP,"footstep",-9.,.86,-.46],[3.+STOP,"pin",-12.,1.2,-.54]]
	for i in 3:
		cues.append([Mantis.SHOTS[i],"gunshot",-7.+i*.7,1.22-.13*i,-.24])
		cues.append([Mantis.SHOTS[i]+FLIGHT,"block",-10.,1.61-.15*i,.37])

func action_time()->float:
	return elapsed-clampf(elapsed-CUT,0.,STOP)

func _ready():
	super._ready()
	# Cache the three launch poses and sweep path for deterministic scrubbing.
	for i in 3:
		var t:float=Mantis.SHOTS[i]
		var pose:=solve(t)
		var frame:Transform2D=hunter.gun_frame(pose.root*pose.main_arm.wrist)
		var start:Vector2=frame*(Mantis.PORTS[i]-Mantis.GUN_ROOT)
		var end:=start+frame.x*((1050.-start.x)/frame.x.x)
		shots.append({"start":start,"end":end,"breech":frame*Vector2(85,-52)})
	for j in 121:
		var pose:=solve(1.78+j/240.)
		trail.append(hunter.blade_frame(pose.main_arm,pose.root)*(Mantis.SICKLE_TIP-Mantis.SICKLE_CENTER))

func solve(t:float)->Dictionary:
	return hero.compute_pose(EMPTY,feet(t),ZOOM,idle_time(t),TARGET,actor_pose(t),{})

func feet(t:float)->Vector2:
	var advance:=smoothstep(1.77,2.04,t)
	var retreat:=smoothstep(2.42,2.90,t)
	return Vector2(236.+291.*(advance-retreat),736.-56.*sin(PI*advance)-72.*sin(PI*retreat))

func actor_pose(t:float)->Dictionary:
	hunter.t=t
	var age:=-1.
	if t>1.41 and t<2.56:
		age=.043*smoothstep(1.41,1.76,t)+.101*smoothstep(1.76,CUT,t)+.336*smoothstep(CUT,2.56,t)
	var hop:=sin(PI*smoothstep(1.77,2.04,t))+sin(PI*smoothstep(2.42,2.90,t))
	var crouch:=Mantis.pulse(t-1.5,.24,.35)+Mantis.pulse(t-2.03,.12,.36)+Mantis.pulse(t-2.87,.09,.24)
	return {"hunter":hunter,"human_head":true,"human_legs":true,"hunter_knife":true,
		"grip_preview":null,"combat":true,"slot0_age":age,"depth_25d":true,"walk":hop,
		"walk_phase":TAU*(.31 if t<2.4 else .81),"stomp":crouch}

func reaction(t:float)->float:
	var hit:=0.
	for shot in Mantis.SHOTS:
		hit+=.42*Mantis.pulse(t-shot-FLIGHT,.018,.17)
	if t>=CUT:hit+=1.-smoothstep(CUT,CUT+.19,t)
	return hit

func _draw():
	var t:=action_time()
	var p:=feet(t)
	var close:=smoothstep(1.64,2.03,t)-smoothstep(2.31,2.87,t)
	var zoom:=1.027+.112*close
	var hit:=reaction(t)
	var shake:=Vector2(cos((t-CUT)*105.),sin((t-CUT)*158.))*11.*hit if camera_fx else Vector2.ZERO
	position=Vector2(800,450)*(1.-zoom)+shake-Vector2(48.*close,0.)
	scale=Vector2.ONE*zoom
	backdrop(t,close,p.x)
	if t>1.86 and t<2.45:draw_sweep(t)
	hero.draw(self,EMPTY,p,ZOOM,idle_time(t),TARGET,actor_pose(t),{})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var stagger:=smoothstep(CUT,CUT+.16,t)-smoothstep(2.37,2.84,t)
	guard.position=Vector2(1103.+43.*stagger+14.*hit,742.-51.*stagger-11.*sin(PI*stagger))
	guard.rotation=.285*stagger+.047*hit
	guard.queue_redraw()
	sparks.queue_redraw()

func draw_guard():
	var t:=action_time()
	enemy.draw_sentinel(guard,{"shell":10},Vector2(0,-290),1.51,idle_time(t),reaction(t),0.)

func draw_sweep(t:float):
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var faces:=PackedInt32Array()
	var anchor:=Vector2(759.,349.)
	for j in trail.size():
		var age:=t-(1.78+j/240.)
		if age<0. or age>.195:continue
		var strength:=sin(PI*age/.195)*smoothstep(1.86,1.945,t-age)*smoothstep(1.90,2.00,t)*(1.-smoothstep(2.15,2.39,t))
		var k:=points.size()
		var ray:=trail[j]-anchor
		points.append_array(PackedVector2Array([trail[j],trail[j]-ray*.032,trail[j]-ray*.34]))
		colors.append_array(PackedColorArray([Color(1.,.86,.51,strength),Color(1.,.16,.045,.89*strength),Color(.72,.005,.03,0.)]))
		if k>=3:faces.append_array(PackedInt32Array([k-3,k-2,k,k,k-2,k+1,k-2,k-1,k+1,k+1,k-1,k+2]))
	if not faces.is_empty():RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),faces,points,colors)

func draw_impact():
	var t:=action_time()
	for i in shots.size():
		var age:float=t-Mantis.SHOTS[i]
		if age<0. or age>.61:continue
		var row:=shots[i]
		var p:Vector2=row.start
		var q:Vector2=row.end
		var d:Vector2=(q-p).normalized()
		var fire:=1.-smoothstep(0.,.087,age)
		if age<.31:
			for j in 7:
				var drift:=Vector2(169.+j*31.,-128.+sin(j*4.)*85.)
				sparks.glow(p+drift*age,12.+age*102.,Color(.68,.84,.86,.15*(1.-smoothstep(.02,.31,age))),.68)
		if fire>.015:
			var origin:Vector2=hunter.muzzle
			sparks.glow(origin,105.*fire,Color(1.,.31,.02,.82*fire),.59)
			for j in 7:
				var axis:=d.rotated(.13*(j-3))
				var b:=axis.orthogonal()*(10.+j)*fire
				sparks.draw_colored_polygon(PackedVector2Array([origin-b,origin+axis*fire*(128.-31.*absf(j-3)),origin+b]),Color(1.,.51+.12*(j%3),.14,fire))
			sparks.glow(origin,40.,Color(1.,.94,.64,fire))
		if age<FLIGHT:
			var head:=p.lerp(q,age/FLIGHT)
			var tail:=p.lerp(head,.25)
			sparks.ln(tail,head,Color("ff70169c"),9.)
			sparks.ln(tail,head,Color("ffefaf"),2.4)
			sparks.glow(head,32.,Color("ff904c"),.38)
		else:
			var u:=age-FLIGHT
			sparks.glow(q,83.,Color(1.,.44,.08,1.-smoothstep(.0,.13,u)))
			for j in 19:
				var k:=fposmod(8.43*j,1.)
				var v:=Vector2.from_angle(j*7.03+i)*(230.+470.*k)
				var a:=q+v*u+Vector2(0,660.*u*u)
				sparks.ln(a-v*.028,a,Color(1.,.76,.32,1.-smoothstep(.02,.09+.16*k,u)),1.+2.*k)
		var shell:Vector2=row.breech+Vector2(-179.*age,-324.*age+632.*age*age)
		var spin:=Vector2.from_angle(age*26.+i)*8.
		var opacity:=1.-smoothstep(.41,.6,age)
		sparks.ln(shell-spin,shell+spin,Color(Color("351713"),opacity),7.)
		sparks.ln(shell-spin,shell+spin,Color(Color("ffbc55"),opacity),4.)
	if t>=CUT:
		burst(Vector2(1055,384),t-CUT,false)
		var a:=t-CUT
		var force:=1.-smoothstep(.015,.18,a)
		var center:=Vector2(1077,388)
		var d:=Vector2(98.,-184.)
		sparks.ln(center-d*force,center+d*force,Color(1.,.21,.10,.61*force),19.)
		sparks.ln(center-d*force,center+d*force,Color(1.,.95,.69,force),4.)
	for s in [1.77,2.07,2.42,2.90]:
		var a:float=t-s
		if a<0. or a>.43:continue
		for i in 11:
			var pos:=Vector2(feet(s).x+174.*sin(i*4.19)*(1.+a),730.-a*(64.+i*11.))
			sparks.glow(pos,30.+a*145.,Color(.62,.75,.79,.23*(1.-smoothstep(0.,.43,a))),.56)
