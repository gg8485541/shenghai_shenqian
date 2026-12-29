extends "res://tools/vine_lance/tendril.gd"
# The cleaver moves through a closing muscle cuff. All coordinates here are
# relative to the tip of the parent tendril, upstream of camera motion.
const Bone=preload("res://organ_draw.gd")
const SIZE:=.78
const GRIP:=Vector2(115,235)
const COLS:=120
const ROWS:=24
var indices:=PackedInt32Array()
var blade:Texture2D
var teeth:Texture2D
var cover:=0.
var growth:=0.

func prepare():
	super.prepare()
	blade=GripArt.new(0).weapon
	teeth=Bone._get_atlas()
	for i in range(1,COLS+1):
		for j in range(1,ROWS+1):
			var k:=i*(ROWS+1)+j
			var prev:=k-ROWS-1
			indices.append_array(PackedInt32Array([prev-1,prev,k-1,k-1,prev,k]))

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	super.knife_pose(ap,swing,seconds,raised)
	cover=smoothstep(.18,.53,clock_s)*(1.-smoothstep(1.60,2.05,clock_s))
	growth=smoothstep(.52,.665,clock_s)*(1.-smoothstep(1.398,1.58,clock_s))
	# The point is aligned with the target before the forward motion begins.
	var ready:=smoothstep(.19,.53,clock_s)*(1.-smoothstep(1.58,2.13,clock_s))
	ap.grip_angle=lerpf(-.71+.045*sin(seconds*4.)-.16*sin(PI*cover),ap.grip_angle,ready)
	ap.grip=ap.wrist+Vector2(72.-21.*tension,0.).rotated(lerpf(-.19,ap.grip_angle,ready))

func draw_tip(c,axis:Transform2D,sc:float,swell:float):
	c.draw_set_transform_matrix(axis)
	# Pull the hilt into the wrist while the cuff climbs the flat of the blade.
	var pull_in:=smoothstep(.04,1.,cover)*165.
	var front:float=cover*307.-pull_in
	var length0:=front*(1.-growth)+growth*42.
	if cover<1.:
		var clip_x:=maxf(0.,GRIP.x+(front+pull_in-16.)/SIZE) if cover>.0 else 0.
		# Draw the pommel until the first wrap closes around it.
		clip_x*=smoothstep(.0,.24,cover)
		var source:=Rect2(clip_x,0.,512.-clip_x,512.)
		var origin:Vector2=(source.position-GRIP)*SIZE-Vector2(pull_in,0.)
		c.draw_texture_rect_region(blade,Rect2(origin,source.size*SIZE),source)
	if growth>.001:
		draw_auger(c,axis,sc*383.*growth)
		c.draw_set_transform_matrix(axis)
	if cover>.001:
		mantle(c,length0,swell)
	if cover<.30:
		draw_grip(c,cover)

func mantle(c,length0:float,swell:float):
	var fill:=smoothstep(.0,.45,cover)
	var width:=16.+fill*(52.-29.*growth+7.*swell)
	var center:=Vector2(length0,12.*fill*(1.-growth))
	var path:=PackedVector2Array()
	var radii:=PackedFloat32Array()
	for j in 35:
		var u:=j/34.
		var p:=Vector2(-34.,0.).lerp(center,u)
		p.y+=sin(PI*u)*sin(5.*u-9.*clock_s)*7.*fill
		path.append(p)
		radii.append(12.+(width-12.)*smoothstep(0.,.72,u))
	skin(c,flesh,path,radii,1.15,Color("fe9a91"))
	# Raised rolls wind around the moving mouth, going over the cut edge.
	for band in 4:
		var u0:float=.25+.24*band
		var w:=radii[roundi(u0*34.)]
		var origin:=path[roundi(u0*34.)]
		var ring0:=PackedVector2Array()
		var roll:=PackedFloat32Array()
		for j in 21:
			var u:=j/20.
			var x:=w*(-.36*sin(PI*u)+.23*(u-.5)) if band<3 else w*.20*sin(PI*u)
			ring0.append(origin+Vector2(x,(2.*u-1.)*w*.91))
			roll.append((.13+.16*sin(PI*u))*w)
		skin(c,flesh,ring0,roll,1.,Color("ffb39d") if band==3 else Color("cd7979"))
	# The two lips lead the swallowing edge and curl around the blade.
	for sign_ in [-1,1]:
		var lash:=PackedVector2Array()
		var thin:=PackedFloat32Array()
		var reach:=78.*sin(PI*cover)
		for j in 31:
			var u:=j/30.
			var a:=lerpf(.42,1.,u)
			var pos:=path[roundi(a*34.)]
			pos.x+=u*u*reach
			pos.y+=sign_*width*(.48+.41*sin(PI*u)-.39*pow(u,6.))
			lash.append(pos)
			thin.append(.7+width*.21*(1.-pow(u,3.)))
		skin(c,flesh,lash,thin,1.2,Color("fe9d82"))

# Sample the bone blade from the game's jaw atlas. The mesh wraps the pale
# bone around a tapered core, with a dark groove following a helical path.
func draw_auger(c,axis:Transform2D,reach:float):
	if reach<3.:return
	var radius:=minf(1.,reach/120.)*(45.+11.*launch)
	var spin:=clock_s*13.+launch*3.
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var atlas_size:Vector2=teeth.get_size()
	var rims:=[PackedVector2Array(),PackedVector2Array()]
	for i in COLS+1:
		var u:=float(i)/COLS
		var x:=reach*u
		var taper:=pow(1.-u,.80)
		# Seat the root inside the narrow end of the cuff while it opens.
		var r:=radius*taper*(.18+.82*smoothstep(0.,42.,x))
		var tx:=510.+u*235.
		var ty:=166.-60.*pow(u,2.35)
		var half_height:float=27.*pow(1.-u,.75)+2.
		for j in ROWS+1:
			var ang:=PI*(float(j)/ROWS-.5)
			var y:=sin(ang)
			var phase:=u*TAU*3.65+ang*1.82+spin
			var spiral:=sin(phase)
			var groove:=smoothstep(.32,.92,spiral)
			var crest:=smoothstep(.28,.99,cos(phase))
			var edge:=smoothstep(.92,.999,absf(y))
			var sc:=1.+.13*crest-.12*groove
			var point:=Vector2(x,y*r*sc)
			xy.append(point)
			if j==0:rims[0].append(point)
			if j==ROWS:rims[1].append(point)
			uv.append(Vector2(tx,ty+y*half_height*.76)/atlas_size)
			var shine:=smoothstep(.91,.99,cos(phase-.17))
			var shade:float=(.82-.16*y+.14*crest+.23*shine-.51*groove)*(1.-.69*edge)
			tint.append(Color(shade*1.08,shade*(1.01-.34*groove),shade*(.93-.27*groove)))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,xy,tint,uv,PackedInt32Array(),PackedFloat32Array(),teeth.get_rid())
	for rim in rims:c.draw_polyline(rim,Color("3e1a18"),1.6,true)
	# Pairs of swept-back hooks fold in as the point is extracted.
	var flare:=smoothstep(.52,.69,clock_s)*(1.-smoothstep(1.09,1.36,clock_s))
	for j in 3:
		for sign_ in [-1,1]:
			var u:float=.32+j*.21+sign_*.022
			var h:float=radius*pow(1.-u,.80)
			var exposed:=smoothstep(.60,.98,growth)
			var size0:float=h/85.*exposed*(.73+.27*flare)
			if size0<.008:continue
			var angle:float=sign_*(.91-.39*flare+.075*sin(spin+j))
			var mount:=Vector2(reach*u,sign_*h*(.58+.17*flare))
			Bone._blit(c,teeth,"tooth_barbed",axis,mount,angle,Vector2(size0,sign_*size0),Vector2(.64,.12),Color("ffe7ca"))
	c.draw_set_transform_matrix(axis)
	c.glow(Vector2(reach-5.,0.),25.,Color(1.,.53,.15,.5*growth))

