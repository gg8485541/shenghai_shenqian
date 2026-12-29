extends "res://showcase_hunter.gd"
const GripArt=preload("res://showcase_grips.gd")
const Tendon=preload("res://ribbon_draw.gd")
# Each pair is a measured rest axis on the atlas (including material beyond the joint).
const ROOTS=[Vector2(226,112),Vector2(670,84),Vector2(1096,64),Vector2(1540,68),
	Vector2(222,551),Vector2(669,531),Vector2(1108,516),Vector2(1550,518)]
const ENDS=[Vector2(205,381),Vector2(666,383),Vector2(1105,397),Vector2(1551,414),
	Vector2(211,816),Vector2(668,830),Vector2(1112,846),Vector2(1554,844)]
const WIDTH=[.176,.197,.124,.132,.199,.208,.216,.21]
var spec:=2
var match_arm:Dictionary
var last:Dictionary
var gun=GripArt.new(1)
var lance=GripArt.new(2)
var same_angles:=false
var original_art:=false
var shoulder_ref:=Vector2.ZERO
# Keep the jacket behind the outer glove. A strip of the old fingers was
# assigned to coat_front, so use the intact back fabric in that overlap.
func body_layer(r,key:String,s:Dictionary,swing:=0.0):
	if original_art or key!="coat_front":
		super.body_layer(r,key,s,swing)
		return
	var pivot:Vector2=points.coat_front
	var scale_xy:=Vector2(s.bulk_sc,s.len_sc)*S
	var pos:Vector2=s.body*((pivot-PELVIS)*scale_xy)
	r.at(pos,s.tilt+swing,scale_xy)
	var tex:Texture2D=textures[key]
	var atlas:=Rect2(offsets[key],tex.get_size())
	for bounds in [Rect2(0,0,1536,1160),Rect2(551,1160,985,245),Rect2(0,1405,1536,899)]:
		var clipped:=atlas.intersection(bounds)
		r.canvas.draw_texture_rect_region(tex,Rect2(clipped.position-pivot,clipped.size),Rect2(clipped.position-atlas.position,clipped.size))
	r.at()

func load_arm():
	var src:=Image.new()
	var err:=src.load_png_from_buffer(FileAccess.get_file_as_bytes("res://arm_atlas.png"))
	assert(err==OK)
	# The generator delivered a light matte, so resolve it once at load, before mipmaps.
	for i in 8:
		var x:=int(ROOTS[i].x)-166
		var rect:=Rect2i(x,444 if i>=4 else 0,332,443)
		var tile:=src.get_region(rect)
		for y in tile.get_height():
			for col in tile.get_width():
				var c:=tile.get_pixel(col,y)
				var lo:=minf(c.r,minf(c.g,c.b))
				c.a=1.-smoothstep(.63,.84,lo)
				if lo>.48:
					var matte:=smoothstep(.48,.8,lo)*.65
					c.r*=1.-matte
					c.g*=1.-matte
					c.b*=1.-matte
				if i==4 or i==0:
					var end_y:float=ENDS[i].y-rect.position.y
					c.a*=1.-smoothstep(end_y-9.,end_y+48.,y)
				tile.set_pixel(col,y,c)
		tile.fix_alpha_edges()
		tile.generate_mipmaps()
		offsets[i]=Vector2(rect.position)
		textures[i]=ImageTexture.create_from_image(tile)

func limb(r,i:int,a:Vector2,b:Vector2,tint:Color=Color.WHITE):
	var delta:=b-a
	var src:Vector2=ENDS[i]-ROOTS[i]
	var xf:=Transform2D(delta.angle(),Vector2(delta.length()/src.length(),WIDTH[i]),0,a)
	r.canvas.draw_set_transform_matrix(r.root*xf*Transform2D(-src.angle(),Vector2.ZERO))
	r.canvas.draw_texture(textures[i],offsets[i]-ROOTS[i],tint)
	r.at()

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	if original_art or not near:
		super.arm(r,p,elbow,wrist,near,hand,skip)
		return
	# Keep the coat on the outer arm, with the complete glove under the cuff.
	if hand:
		limb(r,3,wrist,wrist+(wrist-elbow).normalized().rotated(.19)*44)
	segment(r,"near_forearm",elbow,wrist,points.near_elbow,points.near_wrist,S)
	segment(r,"near_upper",p,elbow,points.near_shoulder,points.near_elbow,S)

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	# Same target trajectory across interchangeable forearms. Solve the elbow on the down side.
	var a:Vector3=ap.c0
	var prep:=a.x
	var hit:=a.y
	var rec:=a.z
	var sh:=shoulder_ref
	ap.shoulder=sh
	var u:=51.0
	var v:=64.0
	var goal:=Vector2(82,56)+Vector2(-14,-58)*prep+Vector2(32,-29)*hit+Vector2(-7,5)*rec
	if spec==3:goal=Vector2(99,34)+Vector2(-13,-5)*hit
	if spec==4:goal=Vector2(91,48)+Vector2(-19,4)*prep+Vector2(24,-44)*hit
	goal+=Vector2(2*sin(seconds*2.1),3*cos(seconds*2.1))
	var dist:=clampf(goal.length(),absf(u-v)+1.,u+v-.35)
	var dir:=goal.normalized()
	var along:=(dist*dist+u*u-v*v)/(2*dist)
	ap.elbow=sh+dir*along-dir.orthogonal()*sqrt(maxf(u*u-along*along,0))
	ap.wrist=sh+dir*dist
	if same_angles:
		ap.upper=match_arm.upper
		ap.lower=match_arm.lower
		ap.elbow=sh+Vector2.DOWN.rotated(ap.upper)*u
		ap.wrist=ap.elbow+Vector2.DOWN.rotated(ap.lower)*v
	ap.upper=Vector2.DOWN.angle_to(ap.elbow-sh)
	ap.lower=Vector2.DOWN.angle_to(ap.wrist-ap.elbow)
	# Keep the glove tucked into the cuff through the strike.
	ap.fist_angle=ap.lower+.26+.32*hit-.24*prep
	if same_angles and spec==2:ap.fist_angle=match_arm.fist_angle
	ap.grip=ap.wrist+((points.grip-points.far_wrist)*S).rotated(ap.fist_angle)
	if spec>=3:
		ap.grip_angle=(-.045-.14*hit if spec==3 else -.23+.22*hit)+.04*sin(seconds*2.0)
		ap.grip=ap.wrist+Vector2(32 if spec==3 else 39+27*hit,0).rotated(ap.grip_angle)
	elif spec<2:
		ap.grip=ap.wrist+Vector2.DOWN.rotated(ap.lower+.21)*35
	last=ap.duplicate()

func knife(r,ap:Dictionary):
	if original_art:
		super.knife(r,ap)
		return
	var sh:Vector2=ap.shoulder
	var e:Vector2=ap.elbow
	var w:Vector2=ap.wrist
	var under:=Color(.92,.91,.90)
	if spec==2:
		for key in ["cleaver","far_grip"]:
			paint(r,key,points.grip,ap.grip,ap.fist_angle,Vector2.ONE*S)
	elif spec<=1:
		limb(r,2+spec,w,ap.grip,under)
	else:
		mount(r,ap)
	limb(r,[1,5,5,6,7][spec],e,w,under)
	limb(r,0 if spec==0 else 4,sh,e,under)
	r.joints[0]=ap.grip

func mount(r,ap:Dictionary):
	var c=r.canvas
	var axis:=Transform2D(ap.grip_angle,ap.grip)
	var xf:Transform2D=r.root*axis
	var reach:float=ap.wrist.distance_to(ap.grip)
	var mech:=spec==3
	var idx:=1 if mech else 2
	var tool=gun if mech else lance
	var sc:=.30 if mech else .34
	if mech:
		c.draw_set_transform_matrix(xf)
		c.piston(Vector2(-reach,0),Vector2(-5,0),20)
	else:
		for sign_ in [-1,1]:
			var path:=PackedVector2Array()
			for j in 19:
				var f:=j/18.
				path.append(axis*Vector2(-reach*(1-f),sign_*sin(PI*f)*(10+3*sin(r.t*5+3*f))))
			Tendon.draw_ribbon(c,r.root,path,13,"flesh",r.t,sign_)
	c.draw_set_transform_matrix(xf)
	c.draw_texture_rect(tool.weapon,Rect2(-GripArt.GRIPS[idx]*sc,Vector2(GripArt.TILES[idx].size)*sc),false)
	if mech:
		for side in [-1,1]:
			var pin:=Vector2(-22,12*side)
			var tip:=Vector2(14,18*side)
			var knuckle:=Vector2(-4,25*side)
			for band in [[11,"241514"],[8,"926136"],[3,"dfb37c"]]:
				c.ln(pin,knuckle,Color(band[1]),band[0])
				c.ln(knuckle,tip,Color(band[1]),band[0])
			c.rivet(pin,5)
			c.rivet(knuckle,4)
		if ap.c0.y>.4:c.glow(Vector2(132,0),40*ap.c0.y,Color("ffbb60"))
	else:
		for i in 3:
			var coil:=PackedVector2Array()
			for j in 11:
				var f:=j*.1
				coil.append(axis*Vector2((i-1)*9+10*f-5,-10+20*f+sin(f*PI+r.t*3+i)))
			Tendon.draw_ribbon(c,r.root,coil,6,"flesh",r.t,i)
	r.at()
