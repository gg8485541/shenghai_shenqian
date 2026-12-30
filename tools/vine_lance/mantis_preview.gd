extends "res://tools/vine_lance/preview.gd"

const Mantis=preload("res://tools/vine_lance/mantis.gd")
const FLIGHT:=.075
const CUT:=Mantis.ARRIVAL
const ZOOM:=1.31
const TARGET:=Vector2(1080.,400.)
var shots:Array[Dictionary]=[]
var trail:=PackedVector2Array()

func configure_loadout():
	hunter=Mantis.new()
	title="圣骸深潜    /    血镰 · 赤月斩"
	duration=3.9
	cues=[[.33,"attach",-11.,1.30,-.5],[1.34,"pin",-9.,.87,-.48],
		[1.88,"whip",-6.,.86,-.3],[2.01,"claw",-5.,.79,-.18],
		[CUT,"limb_break_mech",-3.,.79,.39],
		[2.6+STOP,"reverse",-14.,1.37,-.1],[3.+STOP,"pin",-12.,1.2,-.54]]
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
	var release:=solve(Mantis.SLICE)
	hunter.release_frame=hunter.blade_frame(release.main_arm,release.root)
	for j in 121:
		var pose:=solve(1.78+j/240.)
		trail.append(hunter.blade_frame(pose.main_arm,pose.root)*(Mantis.SICKLE_TIP-Mantis.SICKLE_CENTER))

func solve(t:float)->Dictionary:
	return hero.compute_pose(EMPTY,feet(t),ZOOM,idle_time(t),TARGET,actor_pose(t),{})

func feet(_t:float)->Vector2:
	return Vector2(236.,736.)

func actor_pose(t:float)->Dictionary:
	hunter.t=t
	var age:=Mantis.body_age(t)
	return {"hunter":hunter,"human_head":true,"human_legs":true,"hunter_knife":true,
		"grip_preview":null,"combat":true,"slot0_age":age,"depth_25d":true}

func reaction(t:float)->float:
	var hit:=0.
	for shot in Mantis.SHOTS:
		hit+=.42*Mantis.pulse(t-shot-FLIGHT,.018,.17)
	if t>=CUT:hit+=1.-smoothstep(CUT,CUT+.19,t)
	return hit

func _draw():
	var t:=action_time()
	var p:=feet(t)
	var close:=smoothstep(1.64,2.03,t)-smoothstep(2.61,2.97,t)
	var zoom:=1.012+.012*close+.028*Mantis.pulse(t-CUT,.048,.23)
	var hit:=reaction(t)
	var shake:=Vector2(cos((t-CUT)*105.),sin((t-CUT)*158.))*11.*hit if camera_fx else Vector2.ZERO
	position=Vector2(800,450)*(1.-zoom)+shake
	scale=Vector2.ONE*zoom
	backdrop(t,close,p.x)
	if t>1.86 and t<2.45:draw_sweep(t)
	hero.draw(self,EMPTY,p,ZOOM,idle_time(t),TARGET,actor_pose(t),{})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var stagger:=smoothstep(CUT,CUT+.085,t)-smoothstep(2.68,3.14,t)
	guard.position=Vector2(1103.+58.*stagger+23.*hit,742.+12.*stagger-11.*sin(PI*stagger))
	guard.rotation=.30*stagger+.075*hit
	guard.queue_redraw()
	sparks.queue_redraw()

func draw_guard():
	var t:=action_time()
	enemy.draw_sentinel(guard,{"shell":10},Vector2(0,-290),1.51,idle_time(t),reaction(t),0.)

func draw_sweep(t:float):
	Mantis.sweep(self,t,trail,Vector2(466.,365.))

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
	hunter.wave(sparks,TARGET,1.13,true)
	if t>=CUT:burst(TARGET,t-CUT,false)
