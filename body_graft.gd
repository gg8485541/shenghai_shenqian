extends RefCounted
# F9 hunter only. All coordinates below are local to the rig, before mirroring.
const Ribbon=preload("res://ribbon_draw.gd")
const Registry=preload("res://organ_registry.gd")
const RIM="res://art/rigs/hound/graft_ring.png"
const STUMP="res://art/rigs/hound/neck_stump.png"
const HINGE="res://art/rigs/spider/knee.png"
var ring:Texture2D
var wound:Texture2D
var hinge:Texture2D
var pin_shape:=PackedVector2Array()
var pin_uv:=PackedVector2Array()
var install
var stage:=1.

func select_slot(slot:int):
	stage=install.progress[slot] if install!=null else 1.

static func is_metal_organ(slot:int,id:int,combat_mode:bool=true)->bool:
	if id<0:return false
	if not combat_mode and slot==0:return id==2
	return Registry.race_of(id)=="mech"

func _init():
	for file in [RIM,STUMP,HINGE]:
		var img:=Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:continue
		img.generate_mipmaps()
		var tex:=ImageTexture.create_from_image(img)
		match file:
			RIM:ring=tex
			STUMP:wound=tex
			HINGE:
				hinge=tex
				# The outboard brass bearing on the long knee plate.
				for i in 24:
					var unit:=Vector2.from_angle(i*TAU/24.)
					pin_shape.append(unit)
					pin_uv.append((Vector2(1193,177)+unit*Vector2(44,49))/tex.get_size())

# Clip the actual coat tile against a ragged hem, leaving the moving joint
# underneath visible between the flaps. UVs stay in the unrotated sheet.
const HEM=[0,273,72,273,78,321,94,263,107,283,115,255,137,297,
	145,237,161,258,174,232,183,258,194,247,209,302,221,265,232,276,
	241,254,254,309,265,273,332,273]
func sleeve(c,tex:Texture2D,pivot:Vector2,tint:Color):
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(0,HEM.size(),2):
		var rip:=smoothstep(.09+.005*i,.45+.005*i,stage)
		points.append(Vector2(HEM[i],lerpf(442.,HEM[i+1],rip)))
	points.append(Vector2(332,0))
	points.append(Vector2.ZERO)
	for i in points.size():
		uv.append(points[i]/tex.get_size())
		points[i]-=pivot
	c.draw_colored_polygon(points,tint,uv,tex)
	if stage<.22:return
	var edge:=points.slice(2,17)
	c.draw_polyline(edge,Color("221817"),11.,true)
	c.draw_polyline(edge,Color("7b624c"),6.,true)
	c.draw_polyline(edge.slice(3,10),Color("c4a874"),2.5,true)
	for i in [2,6,12]:
		var p:=points[i]
		c.ln(p,p+Vector2(-5,19),Color("877151"),3.)

# Cubic roots are pinned at both ends. Only the soft midsection flexes.
func root(r,xf:Transform2D,a:Vector2,b:Vector2,d:Vector2,end:Vector2,width:float,metal:=false):
	var path:=PackedVector2Array()
	var phase:=a.y*.17+b.x*.08
	var reach:=smoothstep(.19+.065*sin(phase),.78+.07*cos(phase),stage)
	if reach<.025:return
	width*=sqrt(reach)
	var flex:=0. if metal else 2.4*sin(3.2*r.t+phase)
	for i in 13:
		var t:=i/12.*reach
		path.append(a.bezier_interpolate(b,d,end,t)+Vector2(0,flex*sin(PI*t)))
	r.canvas.draw_set_transform_matrix(xf)
	r.canvas.draw_polyline(path,Color("150b0ac0"),width*1.8,true)
	Ribbon.draw_ribbon(r.canvas,xf,path,width,"biomech" if metal else "flesh",
		0. if metal else r.t,roundi(phase))
	if not metal and reach<1.:
		r.canvas.glow(path[-1],11.,Color(1.,.32,.18,.6*sin(PI*reach)))

func seat(r,xf:Transform2D,point:Vector2,angle:float,size:Vector2,metal:bool):
	var tex:=ring if metal else wound
	if tex==null:return
	var fit:=1.-smoothstep(.06,.55,stage)
	angle+=fit*.75 if metal else 0.
	size*=1.-fit*(.45 if metal else .65)
	r.canvas.draw_set_transform_matrix(xf*Transform2D(angle,point))
	r.canvas.glow(Vector2.ZERO,size.y*.84,Color("100809d0"),.8)
	r.canvas.draw_texture_rect(tex,Rect2(-size*.5,size),false)

func stud(r,xf:Transform2D,point:Vector2,radius:float):
	var lock:=smoothstep(.32,.6,stage)
	if lock<=0.:return
	radius*=lock
	point.y-=8.*(1.-lock)
	seat(r,xf,point,-.3,Vector2(1.82,2.)*radius,true)
	if hinge==null:return
	r.canvas.draw_set_transform_matrix(xf*Transform2D(0.,Vector2.ONE*radius*.69,0.,point))
	r.canvas.draw_colored_polygon(pin_shape,Color.WHITE,pin_uv,hinge)

func grip(r,ap:Dictionary,metal:bool):
	var xf:Transform2D=r.root*Transform2D(ap.grip_angle,ap.grip)
	var reach:float=ap.wrist.distance_to(ap.grip)
	if metal:
		root(r,xf,Vector2(-reach,0),Vector2(-25,23),Vector2(-15,16),Vector2(0,11),5.,true)
		for side in [-1,1]:
			stud(r,xf,Vector2(-22,12*side),7.)
			stud(r,xf,Vector2(-4,25*side),6.)
		stud(r,xf,Vector2(-reach,0),10.)
	else:
		# Grow across the changing wrist-to-grip span, then curl over the shaft.
		for side in [-1,1]:
			root(r,xf,Vector2(-reach-6,side*4),Vector2(-reach*.63,side*20),
				Vector2(-9,side*9),Vector2(12,side*3),8.5)
		for i in 3:
			var x:=float(i*8-9)
			root(r,xf,Vector2(x,-7),Vector2(x-6,-12),Vector2(x+8,17),Vector2(x+11,4),5.5-i*.5)
	r.at()

func socket(r,sh:Vector2,e:Vector2,w:Vector2,metal:bool):
	var upper:=(e-sh).normalized()
	# Rim points out along the arm. Its far edge tucks inside the torn sleeve.
	var angle:=upper.lerp((w-e).normalized(),.35).angle()
	seat(r,r.root,e-upper*11.,angle+PI,Vector2(39,47),metal)
	r.at()

func bind_arm(r,sh:Vector2,e:Vector2,w:Vector2,metal:bool):
	# The hose spans the hinge, with the first anchor on the upper arm
	# and the other on the moving forearm, even at full extension.
	var xf:Transform2D=r.root*Transform2D((e-sh).angle(),e)
	var fore:=Transform2D((w-e).angle()-(e-sh).angle(),Vector2.ZERO)
	if metal:
		root(r,xf,Vector2(-29,12),Vector2(-16,30),fore*Vector2(27,28),fore*Vector2(47,9),6.7,true)
		stud(r,xf,Vector2(-27,12),9.)
		stud(r,xf,Vector2(-2,0),14.)
		stud(r,xf,fore*Vector2(47,9),5.5)
	else:
		root(r,xf,Vector2(-12,2),Vector2(-4,23),fore*Vector2(19,17),fore*Vector2(32,-5),6.)
		root(r,xf,Vector2(-11,-5),Vector2(3,-18),fore*Vector2(21,-10),fore*Vector2(27,8),5.)
		root(r,xf,fore*Vector2(6,8),Vector2(-25,17),Vector2(-27,9),Vector2(-45,10),4.2)
		root(r,xf,Vector2(-6,5),Vector2(-19,-3),Vector2(-20,-15),Vector2(-32,-12),3.5)
		root(r,xf,Vector2(-13,6),Vector2(-23,12),Vector2(-21,-7),Vector2(-36,-6),2.6)
	r.at()

func torso(r,s:Dictionary,ids:Array):
	if ids.size()<6:return
	var body:Transform2D=r.root*s.body
	# Pelvic fittings sit just below the belt, clear of the knee animation.
	if ids[5]>=0:
		select_slot(5)
		var leg_metal:=is_metal_organ(5,ids[5],true)
		for side in [-1,1]:
			var hip:=Vector2(side*25+3,-4)
			if leg_metal:stud(r,body,hip,16.)
			else:seat(r,body,hip,-PI*.5-side*.16,Vector2(28,39),false)
			root(r,body,hip+Vector2(0,6),hip+Vector2(17*side,5),Vector2(38*side,-11),Vector2(18*side,-29),4.,leg_metal)
			if leg_metal:stud(r,body,Vector2(18*side,-29),6.)
	if ids[4]>=0:
		select_slot(4)
		var back:Vector2=s.body.affine_inverse()*s.back
		root(r,body,back+Vector2(-3,-14),back+Vector2(5,-42),Vector2(-12,-126),Vector2(-21,-92),6.,is_metal_organ(4,ids[4],true))
	if ids[3]>=0:
		select_slot(3)
		var neck:Vector2=s.body.affine_inverse()*s.neck
		root(r,body,neck+Vector2(-12,-4),neck+Vector2(-35,4),neck+Vector2(-9,23),neck+Vector2(-28,35),5.,is_metal_organ(3,ids[3],true))
	if ids[2]>=0:
		select_slot(2)
		var xf:Transform2D=r.root*Transform2D(s.tilt,s.chest_mid)
		var metal:=is_metal_organ(2,ids[2],true)
		seat(r,xf,Vector2(-5,0),-.08,Vector2(93,93),metal)
		if metal:
			root(r,xf,Vector2(-13,-21),Vector2(-49,-46),Vector2(-61,-20),Vector2(-64,-30),7.,true)
			root(r,xf,Vector2(-19,-14),Vector2(-71,-14),Vector2(-57,52),Vector2(-22,54),8.,true)
			root(r,xf,Vector2(20,11),Vector2(48,32),Vector2(26,50),Vector2(8,56),6.,true)
			stud(r,xf,Vector2(-22,54),8.)
			stud(r,xf,Vector2(8,56),7.)
		else:
			root(r,xf,Vector2(-12,-22),Vector2(-55,-49),Vector2(-33,-11),Vector2(-66,-18),6.)
			root(r,xf,Vector2(-23,-4),Vector2(-62,-5),Vector2(-34,32),Vector2(-46,48),6.5)
			# Pass under the shoulder cap, which is drawn in front of this layer.
			var shoulder:Vector2=(s.off_shoulder-s.chest_mid).rotated(-s.tilt)
			root(r,xf,Vector2(-27,11),Vector2(-48,10),shoulder+Vector2(5,47),shoulder,3.5)
			root(r,xf,Vector2(-15,21),Vector2(-59,22),Vector2(-28,56),Vector2(-18,49),6.)
			root(r,xf,Vector2(7,27),Vector2(0,62),Vector2(22,50),Vector2(13,33),4.6)
	r.at()
