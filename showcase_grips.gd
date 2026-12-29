extends RefCounted
# F9-only attachments. Coordinates are pixels in the source weapon tiles, before atlas trimming.
const Ribbon = preload("res://ribbon_draw.gd")
const Fx = preload("res://part_vfx.gd")
const NAMES := ["人手 · 斩刀","机夹 · 铆钉铳","触手 · 长枪"]
const TILES := [Rect2i(0,0,512,512), Rect2i(0,0,512,512), Rect2i(512,0,512,512)]
const GRIPS := [Vector2(115,232),Vector2(68,256),Vector2(105,256)]
const SCALES := [.46,.37,.49]
var kind:int
var weapon:Texture2D
var fist:Texture2D

func _init(index:int):
	kind=index
	var atlas:=Image.new()
	var sheet:="guns" if kind==1 else "melee"
	if atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/weapons/"+sheet+".png"))==OK:
		weapon=texture(atlas.get_region(TILES[kind]))
	if kind==0:
		var glove:=Image.new()
		if glove.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/rig/diver_layers/arm/grip.png"))==OK:
			glove.resize(354,278,Image.INTERPOLATE_LANCZOS)
			fist=texture(glove)

func texture(im:Image)->Texture2D:
	im.fix_alpha_edges()
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func pose(arm:Dictionary,seconds:float):
	var a:Vector3=arm.c0
	var upper:float=arm.upper
	var lower:float=arm.lower
	var angle:float
	match kind:
		0:
			upper-=.35+a.x*.21
			lower-=.24+.62*a.x-.44*a.y
			angle=-.85-.49*a.x+1.32*a.y-.23*a.z+.05*sin(seconds*2)
		1:
			upper-=.33
			lower=-1.34+.16*a.x-.26*a.y+.035*sin(seconds*2)
			arm.shoulder+=Vector2(-13*a.y,0)
			angle=-.04-.19*a.y+.08*a.z+.026*sin(seconds*2)
		2:
			upper-=.18
			angle=-.25+.24*a.y-.13*a.x+.09*sin(seconds*3)
	arm.upper=upper
	arm.lower=lower
	arm.elbow=arm.shoulder+Vector2.DOWN.rotated(upper)*65
	arm.wrist=arm.elbow+Vector2.DOWN.rotated(lower)*49
	arm.grip_angle=angle
	# The wrist at (340,620) and the fingers at (989,532) rotate as one.
	arm.fist_angle=lower+PI/2+.34*(angle+.85)
	var offset:Vector2=[(Vector2(989,532)-Vector2(340,620)).rotated(arm.fist_angle)*.045,Vector2(46-13*a.y,0).rotated(angle),Vector2(55+72*a.y-27*a.x,8*sin(seconds*3))][kind]
	arm.grip=arm.wrist+offset

func draw(rig,ap:Dictionary):
	var seconds:float=rig.t
	var c=rig.canvas
	var base:Transform2D=rig.root
	var a:Vector3=ap.c0
	var anchor:Vector2=ap.grip
	var ang:float=ap.grip_angle
	var axis:=Transform2D(ang,anchor)
	var scale_w:float=SCALES[kind]
	var mount:=base*axis
	var end:Vector2=rig._v3_arm(ap.shoulder,ap.upper,ap.lower,false,false,0,1,kind!=0)
	if kind==1:
		rig._v3_telescopic_shaft(end,anchor,26)
		c.draw_set_transform_matrix(mount)
		c.piston(Vector2(-53,0),Vector2(9,0),31)
	elif kind==2:
		rig.socket(end,19)
		for side in [-1,1]:
			var path:=PackedVector2Array()
			for i in 33:
				var f:=float(i)/32
				var q:Vector2=end.lerp(anchor,f)
				q.y+=sin(PI*f)*(17+side*14+12*sin(seconds*3-f*5)-22*a.y)
				path.append(q)
			Ribbon.draw_ribbon(c,base,path,16,"flesh",seconds,side)
	c.draw_set_transform_matrix(mount)
	c.draw_texture_rect(weapon,Rect2(-GRIPS[kind]*scale_w,Vector2(TILES[kind].size)*scale_w),false)
	match kind:
		0:
			c.draw_set_transform_matrix(base*Transform2D(ap.fist_angle,anchor))
			c.draw_texture_rect(fist,Rect2(-Vector2(989,532)*.045,Vector2(1415,1111)*.045),false)
		1:
			for side in [-1,1]:
				var pin:=Vector2(-27,side*13)
				var jaw:=Vector2(3,side*(31-3*a.y))
				var tip:=Vector2(20,side*24)
				for band in [[15,"281813"],[11,"a76c33"],[6,"edb96d"],[2,"ffdc9a"]]:
					c.ln(pin,jaw,Color(band[1]),band[0])
					c.ln(jaw,tip,Color(band[1]),band[0])
				c.rivet(pin,7)
				c.rivet(jaw,5)
			for i in 3:
				Fx.draw_muzzle_smoke(c,mount,Vector2(137,-30+30*i),.2*(i-1),rig.t,.34*i,a.y,.47)
		2:
			# The uninterrupted branch runs behind the hilt. Only the front arcs cross it.
			for i in 3:
				var coil:=PackedVector2Array()
				for j in 17:
					var f:=float(j)/16
					var x:float=(i-1)*11+10*(f-.5)
					coil.append(axis*Vector2(x,-14+28*f+2*sin(f*PI+rig.t*3+i)))
				Ribbon.draw_ribbon(c,base,coil,6.8,"flesh",rig.t,i)
	rig.at()
	rig.joints[0]=anchor
