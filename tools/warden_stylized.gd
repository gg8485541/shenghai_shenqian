extends "res://tools/warden_directed.gd"
# C take only. Keep the B camera, sound, pose, combat cues and the drill sprite.
const Paint=preload("res://combat_brush.gd")
const DEEP=Color("0a3842")
const SEA=Color("19d6c4")
const WHITE=Color("edfff5")
var painting_boss:=false
var last_pick:=-1
var picked_at:=0.0

func _ready():
	super._ready()
	lens.set_shader_parameter("short_flash",true)

func draw_warden_boss():
	if last_pick!=d.side:
		picked_at=wall
		last_pick=d.side
	painting_boss=true
	super.draw_warden_boss()
	painting_boss=false

func arc(p,r,a,b,c,w=2.0):
	# Isolate the two target brackets. Keep skill motion, charge gauge and HUD arcs.
	if painting_boss and c==H and w==3.5 and r in [92,106]:
		var age:=wall-picked_at
		var opacity:=1.0-smoothstep(.26,.61,age)
		if opacity>0 and not d.boss_native_locked:
			var mark:Vector2=p-Vector2(0,r+20-8*smoothstep(0,.21,age))
			glow(mark,31,Color(BLACK,opacity*.9))
			var diamond:=PackedVector2Array([Vector2(0,-9),Vector2(7,0),Vector2(0,9),Vector2(-7,0)])
			draw_set_transform(mark,0)
			draw_colored_polygon(diamond,Color(H,opacity))
			draw_set_transform(Vector2.ZERO)
		return
	super.arc(p,r,a,b,c,w)

# Distinct dark edge, saturated middle and a narrower pale core.
func stroke(a:Vector2,b:Vector2,r:float,alpha:float):
	if alpha<.015 or a.distance_squared_to(b)<2:return
	Paint.shard(self,a,b,r*1.25,Color(DEEP,alpha*.98))
	Paint.shard(self,a.lerp(b,.02),b,r,Color(SEA,alpha))
	Paint.shard(self,a.lerp(b,.06),b,r*.53,Color(WHITE,alpha))

func ribbon(a:Vector2,b:Vector2,bow:float,width:float,alpha:float):
	if a.distance_squared_to(b)<9 or alpha<.015:return
	var n:=(b-a).orthogonal().normalized()
	for j in 3:
		var pts:=PackedVector2Array()
		var edge:=PackedVector2Array()
		for i in 27:
			var f:=i/26.0
			var k:=sin(PI*f)
			var p:=a.lerp(b,f)+n*bow*k
			var reach:float=width*maxf(k,0)*(.54+.9*f)*[1.2,1,.49][j]
			pts.append(p+n*reach)
			if i>0 and i<26:edge.append(p-n*reach)
		edge.reverse()
		pts.append_array(edge)
		draw_colored_polygon(pts,Color([DEEP,SEA,WHITE][j],alpha))

func spiral(a:Vector2,b:Vector2,r:float,intensity:float,col:Color):
	if col==FIRE:
		super.spiral(a,b,r,intensity,col)
		return
	var axis:=(b-a).normalized()
	var n:=axis.orthogonal()
	for j in 3:
		var phase:=wall*12+j*TAU/3
		var z:=sin(phase)
		var x:=a+n*r*z
		var y:=b-axis*10+n*r*cos(phase)*.17
		ribbon(x,y,-.64*r*cos(phase),4.6,intensity*(.65+.33*cos(phase)))
		stroke(x-axis*22,x+axis*34,2.8,.68*intensity)

func lance(f:float):
	var u:=f*f*.53+f*.47
	var dir:=(CORE-muzzle).normalized()
	var n:=dir.orthogonal()
	var center:=muzzle.lerp(CORE-dir*108,u)
	if impact>=0:center+=dir*680*smoothstep(.025,.38,impact)
	var fade:=1.0-smoothstep(.045,.32,impact)
	if fade<=0:return
	var start:=muzzle.lerp(center,smoothstep(.03,.34,impact))
	var span:=start.distance_to(center)
	if span>3:
		var ramp:=smoothstep(0,113,span)
		glow((start+center)*.5,span*.64,Color(SEA,.46*fade),minf(.62,135/span))
		stroke(center,start-dir*14,25*ramp,fade)
		for i in 2:
			var side:=1.0 if i==0 else -1.0
			ribbon(start+n*side*(36+11*sin(wall*27+i)),center+n*side*13,side*19*ramp,9*ramp,fade)
			Paint.shard(self,center.lerp(start,.18)+n*side*10,start+n*side*6,4,Color(DEEP,.78*fade))
		for j in 17:
			var t:=fposmod(j*.619+wall*2.8,1.0)
			var q:=start.lerp(center,t)+n*sin(j*13.7)*(45+23*sin(t*PI))
			stroke(q,q-dir*minf((46+j*5),span*.38),1.4+(j%4)*.67,fade*ramp)
	glow(center,156,Color(SEA,.53*fade),.48)
	drill(center,PI+dir.angle(),.285+.079*u)
	spiral(center-dir*122,center+dir*120,53,fade,ICE)
	# Ground response is left behind the moving front. No dirt ahead of the drill.
	for j in 14:
		var k:=j/14.0
		if k>=u:continue
		var t:float=f-k+(maxf(0,impact)*2.4)
		var ground:=Vector2(muzzle.lerp(CORE,k).x,649+sin(j*13)*9)
		glow(ground,94,Color(SEA,.35*maxf(0,1-t)),.16)
		if t<.85:
			Paint.fragment(self,"steam",ground-Vector2(31*t,19+38*t),-.64,44+55*t,Color(.69,.9,.86,.64*(1-t)))

func blast_fx():
	var t:=impact
	if t<.34:lance(1)
	var flash:=1.0-smoothstep(.018,.066,t)
	var scatter:=1.0-smoothstep(.038,.32,t)
	var dir:=(CORE-muzzle).normalized()
	var n:=dir.orthogonal()
	if scatter>0:
		var reach:=48+161*sqrt(minf(1,t/.23))
		glow(CORE,184,Color(ICE,.43*scatter),.52)
		for j in 7:
			var angle:=sin(j*3.78)*.83
			var forward:=dir.rotated(angle)
			var offset:=n*(j-3)*6
			var tip:=CORE+offset+forward*reach*(1.40+.48*sin(j*4))
			var tail:=CORE+offset+forward*reach*(.14+smoothstep(.012,.23,t))
			Paint.shard(self,tail,tip,(2+j%3)*scatter,Color(WHITE,.88*scatter))
		for sign_y in [-1.0,1.0]:
			var side:Vector2=n*sign_y
			var a:=CORE+side*reach*.16-dir*reach*.39
			var b:=CORE+side*reach*.81+dir*reach*.36
			ribbon(a,b,sign_y*reach*.16,6.5*scatter,scatter*.75)
		stroke(CORE-dir*240,CORE+dir*352,15,flash)
		glow(CORE,99,Color(WHITE,.76*flash))
	# Brass splinters and the escaping steam persist after the cold flash.
	fragments(CORE,t,1.29)
	if t>.77:fragments(Vector2(1190,676),t-.77,.68)
	for i in 12:
		var age:=t-.06-i*.033
		if age<0 or age>.84:continue
		var q:=CORE+Vector2(54+age*150+sin(i*2.4)*65,-145*age+60*cos(i*3.3))
		Paint.fragment(self,"smoke",q,i*.83+.14*age,51+age*94,Color(.68,.6,.5,.69*sin(PI*age/.84)))
