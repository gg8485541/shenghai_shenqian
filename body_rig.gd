extends "res://showcase_hunter.gd"
# F9 only. Promoted from the frozen arm-lab48 experiment.
const GripArt=preload("res://showcase_grips.gd")
const Tendon=preload("res://ribbon_draw.gd")
const BARE_PALM:=8
const GLOVE_PALM:=9
# Each pair is a measured rest axis on the atlas (including material beyond the joint).
const ROOTS=[Vector2(226,112),Vector2(670,84),Vector2(1096,64),Vector2(1540,68),
	Vector2(222,551),Vector2(669,531),Vector2(1108,516),Vector2(1550,518),
	Vector2(442,145),Vector2(1271,141)]
const ENDS=[Vector2(205,381),Vector2(666,383),Vector2(1105,397),Vector2(1551,414),
	Vector2(211,816),Vector2(668,830),Vector2(1112,846),Vector2(1554,844),
	Vector2(482,826),Vector2(1312,835)]
const WIDTH=[.176,.197,.124,.132,.199,.208,.216,.21,.061,.065]
static var _body_v1_cache := {}
var _body_ready := false
var spec:=2  # 0 bare, 1 glove, 2 knife, 3 riveter, 4 lance
var coat := true
var graft_ids:Array=[]
var graft=preload("res://body_graft.gd").new()
var last:Dictionary
var gun=GripArt.new(1)
var lance=GripArt.new(2)
var leg_bind := {}
var near_chain := PackedVector2Array()
var torso_bind := PackedVector2Array()

func local(key:String,bulk:float,length_scale:float)->Vector2:
	var point:=super.local(key,bulk,length_scale)
	# Hide the rounded shoulder cap behind the chest at full extension.
	if key=="far_shoulder":point+=Vector2(-9*bulk,3*length_scale)
	return point

# Keep the jacket behind the outer glove. A strip of the old fingers was
# assigned to coat_front, so use the intact back fabric in that overlap.
func body_layer(r,key:String,s:Dictionary,swing:=0.0):
	if not coat and key in ["tank","spine","coat_front","coat_back","chest_gear"]:return
	if key!="coat_front":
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

func is_ready()->bool:
	if not _body_ready or textures.size()<21:return false
	for i in 10:
		if not textures.has(i):return false
	for k in BODY_TILES:
		if not textures.has(k):return false
	return true

func load_arm()->bool:
	if _body_v1_cache.has("arm_tex"):
		for k in _body_v1_cache.arm_tex:
			textures[k]=_body_v1_cache.arm_tex[k]
			offsets[k]=_body_v1_cache.arm_off[k]
		return true
	if not FileAccess.file_exists("res://art/rig/body_v1/arms.png") or not FileAccess.file_exists("res://art/rig/body_v1/palms.png"):
		return false
	var src:=Image.new()
	if src.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/rig/body_v1/arms.png"))!=OK:
		return false
	var arm_tex:={}
	var arm_off:={}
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
		arm_off[i]=Vector2(rect.position)
		arm_tex[i]=ImageTexture.create_from_image(tile)

	# Preserve the transparent palm sheet. Its light leather and skin need no matte removal.
	var palms:=Image.new()
	if palms.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/rig/body_v1/palms.png"))!=OK:
		return false
	for i in [BARE_PALM,GLOVE_PALM]:
		var box:=Rect2i(240 if i==BARE_PALM else 1060,32,500,848)
		var tile:=palms.get_region(box)
		tile.fix_alpha_edges()
		tile.generate_mipmaps()
		arm_off[i]=Vector2(box.position)
		arm_tex[i]=ImageTexture.create_from_image(tile)
	_body_v1_cache["arm_tex"]=arm_tex
	_body_v1_cache["arm_off"]=arm_off
	for k in arm_tex:
		textures[k]=arm_tex[k]
		offsets[k]=arm_off[k]
	return true

func open_hand_piece(near:bool)->int:
	# Facing flips at the root. Never swap palm and knuckle art when mirroring.
	if near:return 3 if coat else 2
	return GLOVE_PALM if coat else BARE_PALM

func limb(r,i:int,a:Vector2,b:Vector2,tint:Color=Color.WHITE,torn:=false):
	var delta:=b-a
	var src:Vector2=ENDS[i]-ROOTS[i]
	var xf:=Transform2D(delta.angle(),Vector2(delta.length()/src.length(),WIDTH[i]),0,a)
	r.canvas.draw_set_transform_matrix(r.root*xf*Transform2D(-src.angle(),Vector2.ZERO))
	if torn:
		graft.sleeve(r.canvas,textures[i],ROOTS[i]-offsets[i],tint)
	elif i==5 and graft.stage<.48:
		# The intact cuff retreats down the original forearm texture.
		var tex:Texture2D=textures[i]
		var y:=tex.get_height()*smoothstep(.07,.48,graft.stage)
		var region:=Rect2(0,y,tex.get_width(),tex.get_height()-y)
		r.canvas.draw_texture_rect_region(tex,Rect2(offsets[i]-ROOTS[i]+region.position,region.size),region,tint)
	else:
		r.canvas.draw_texture(textures[i],offsets[i]-ROOTS[i],tint)
	r.at()

func graft_arm(r,sh:Vector2,e:Vector2,w:Vector2,metal:bool,tint:Color,slot:int):
	graft.select_slot(slot)
	# Fold the old hand underneath the growing pincer or nerve bundle.
	if slot==1 and not metal and graft.stage<.42:
		var fold:=smoothstep(.08,.42,graft.stage)
		var tip:=w+(w-e).normalized().rotated(.14+.64*fold)*lerpf(38.,14.,fold)
		limb(r,open_hand_piece(true),w,tip,Color(1.,1.,1.,1.-fold))
	limb(r,6 if metal else 7,e,w,tint)
	if coat and graft.stage<.48:limb(r,5,e,w,tint)
	graft.socket(r,sh,e,w,metal)
	limb(r,4 if coat else 0,sh,e,tint,coat)
	graft.bind_arm(r,sh,e,w,metal)

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	# Same target trajectory across interchangeable forearms. Solve the elbow on the down side.
	var a:Vector3=ap.c0
	var prep:=a.x
	var hit:=a.y
	var rec:=a.z
	var sh:Vector2=ap.shoulder

	var u:=51.0
	var v:=64.0
	var goal:=Vector2(82,56)+Vector2(-14,-58)*prep+Vector2(32,-29)*hit+Vector2(-7,5)*rec
	if spec==3:goal=Vector2(99,34)+Vector2(-13,-5)*hit
	if spec==4:goal=Vector2(91,48)+Vector2(-19,4)*prep+Vector2(24,-44)*hit
	if spec<2:
		# Arm counter-swings with the opposite leg. Keep the elbow loose at rest.
		goal=Vector2(36.-36.*swing,101.-7.*absf(swing))
		goal=goal.lerp(Vector2(88,39),hit)+Vector2(-13,-30)*prep+Vector2(-7,4)*rec
	else:goal+=Vector2(-3*swing,2*swing)
	goal+=Vector2(2*sin(seconds*2.1),3*cos(seconds*2.1))
	var hurt:=float(ap.get("hurt",0.0))
	var guard:=float(ap.get("guard",0.0))
	goal+=Vector2(-22.*hurt-10.*guard,-18.*hurt+8.*guard)
	var dist:=clampf(goal.length(),absf(u-v)+1.,u+v-.35)
	var dir:=goal.normalized()
	var along:=(dist*dist+u*u-v*v)/(2*dist)
	ap.elbow=sh+dir*along-dir.orthogonal()*sqrt(maxf(u*u-along*along,0))
	ap.wrist=sh+dir*dist
	ap.upper=Vector2.DOWN.angle_to(ap.elbow-sh)
	ap.lower=Vector2.DOWN.angle_to(ap.wrist-ap.elbow)
	# Keep the glove tucked into the cuff through the strike.
	ap.fist_angle=ap.lower+.26+.32*hit-.24*prep-.28*hurt+.14*guard

	ap.grip=ap.wrist+((points.grip-points.far_wrist)*S).rotated(ap.fist_angle)
	if spec>=3:
		ap.grip_angle=(-.045-.14*hit if spec==3 else -.23+.22*hit)+.04*sin(seconds*2.0)
		ap.grip=ap.wrist+Vector2(32 if spec==3 else 39+27*hit,0).rotated(ap.grip_angle)
	elif spec<2:
		ap.grip=ap.wrist+Vector2.DOWN.rotated(ap.lower+.21)*35
	last=ap.duplicate()

func knife(r,ap:Dictionary):
	var sh:Vector2=ap.shoulder
	var e:Vector2=ap.elbow
	var w:Vector2=ap.wrist
	var under:=Color(.92,.91,.90)
	if spec==2:
		for key in ["cleaver","far_grip"]:
			paint(r,key,points.grip,ap.grip,ap.fist_angle,Vector2.ONE*S)
	elif spec<=1:
		limb(r,open_hand_piece(false),w,ap.grip,under)
	else:
		var base:Transform2D=r.root
		if graft.install!=null:
			r.root=graft.install.layer(base,0,w)
			# A sliding piston bridges the arriving riveter and the fixed wrist.
			if spec==3 and graft.install.progress[0]<.58:
				var tip:Vector2=base.affine_inverse()*(r.root*w)
				r.canvas.draw_set_transform_matrix(base)
				r.canvas.piston(w-(w-e).normalized()*7.,tip,14.)
		mount(r,ap)
		r.root=base
		r.at()
	if spec>=3 and not graft_ids.is_empty():
		graft_arm(r,sh,e,w,spec==3,under,0)
		var base:Transform2D=r.root
		if graft.install!=null:r.root=graft.install.layer(base,0,w)
		graft.grip(r,ap,spec==3)
		r.root=base
		r.at()
	else:
		graft.select_slot(0)
		limb(r,[1,5,5,6,7][spec] if spec>=3 or coat else 1,e,w,under)
		limb(r,4 if coat else 0,sh,e,under)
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
	elif graft_ids.is_empty():
		for i in 3:
			var coil:=PackedVector2Array()
			for j in 11:
				var f:=j*.1
				coil.append(axis*Vector2((i-1)*9+10*f-5,-10+20*f+sin(f*PI+r.t*3+i)))
			Tendon.draw_ribbon(c,r.root,coil,6,"flesh",r.t,i)
	r.at()


# Coordinates are measured in the 1536 x 1024 body sheet, with padded joints.
const BODY_TILES := {
	"vest": Rect2i(0,140,496,750), "thigh": Rect2i(500,207,321,650),
	"calf": Rect2i(840,226,237,626), "boot": Rect2i(1100,481,436,355)
}
const BOOT_ANKLE := Vector2(1220,616)
const BOOT_SOLE := Vector2(1295,805)
const BOOT_SCALE := Vector2(.158,.132)
const LEG_LEN := 84.0

func load_body():
	if not load_arm():
		_body_ready=false
		return
	if _body_v1_cache.has("body_tex"):
		for key in BODY_TILES:
			textures[key]=_body_v1_cache.body_tex[key]
			offsets[key]=_body_v1_cache.body_off[key]
		_body_ready=textures.size()>=21
		return
	if not FileAccess.file_exists("res://art/rig/body_v1/body.png"):
		_body_ready=false
		return
	var src:=Image.new()
	if src.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/rig/body_v1/body.png"))!=OK:
		push_error("Missing body sheet")
		_body_ready=false
		return
	var body_tex:={}
	var body_off:={}
	for key in BODY_TILES:
		var box:Rect2i=BODY_TILES[key]
		var tile:=src.get_region(box)
		tile.fix_alpha_edges()
		tile.generate_mipmaps()
		body_off[key]=Vector2(box.position)
		body_tex[key]=ImageTexture.create_from_image(tile)
		offsets[key]=body_off[key]
		textures[key]=body_tex[key]
	_body_v1_cache["body_tex"]=body_tex
	_body_v1_cache["body_off"]=body_off
	_body_ready=textures.size()>=21

func torso(r,s:Dictionary,chest_id:int):
	torso_bind=PackedVector2Array([s.hip,s.neck,s.local_joints[3]])
	if coat:
		super.torso(r,s,chest_id)
	else:
		if r.state.human_head:
			paint(r,"head",points.neck,s.neck,s.head_tilt,Vector2.ONE*S)
		paint(r,"vest",Vector2(264,182),s.neck,s.tilt,Vector2(.254,.283))
	if not graft_ids.is_empty():graft.torso(r,s,graft_ids)

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	if not near:
		graft.select_slot(0)
		var under:=Color(.92,.91,.90)
		var w:=wrist
		var raw_d:=p.distance_to(w)
		var dir:=(w-p).normalized() if raw_d>.001 else Vector2.DOWN
		var cd:=clampf(raw_d,14.,114.65)
		var along:=(cd*cd+51.*51.-64.*64.)/(2.*cd)
		var e:=p+dir*along-dir.orthogonal()*sqrt(maxf(0.,51.*51.-along*along))
		if skip:
			e=elbow
		last={"shoulder":p,"elbow":e,"wrist":w,"grip":w}
		if hand and not skip:
			var tip:=w+(w-e).normalized()*35.
			limb(r,open_hand_piece(false),w,tip,under)
		if not graft_ids.is_empty() and graft_ids.size()>0 and graft_ids[0]>=0:
			var metal:=graft.is_metal_organ(0,graft_ids[0],true)
			if skip:
				graft.socket(r,p,e,w,metal)
				limb(r,4 if coat else 0,p,e,under,coat)
			else:
				graft_arm(r,p,e,w,metal,under,0)
			return
		if not skip:limb(r,5 if coat else 1,e,w,under)
		limb(r,4 if coat else 0,p,e,under)
		return
	graft.select_slot(1)
	var axis:=(wrist-elbow).normalized()
	var e:=p+(elbow-p).normalized()*51.
	var w:=e+axis*64.
	if hand:
		var tip:=w+axis.rotated(.14)*38.
		near_chain=PackedVector2Array([p,e,w,tip])
		limb(r,open_hand_piece(true),w,tip)
	else:
		# The organ is drawn at the shared rig's wrist. Preserve that socket
		# while solving the hunter's 51/64 chain on the outside of the body.
		w=wrist
		var raw_d:=p.distance_to(w)
		var dir:=(w-p).normalized() if raw_d>.001 else Vector2.DOWN
		var d:=clampf(raw_d,14.,114.65)
		var along:=(d*d+51.*51.-64.*64.)/(2.*d)
		e=p+dir*along-dir.orthogonal()*sqrt(maxf(0.,51.*51.-along*along))
		near_chain=PackedVector2Array([p,e,w])
		if not skip and not graft_ids.is_empty():
			graft_arm(r,p,e,w,graft.is_metal_organ(1,graft_ids[1],true),Color.WHITE,1)
			return
	if not skip:limb(r,5 if coat else 1,e,w)
	limb(r,4 if coat else 0,p,e)

# The planted sole follows the moving floor. Solve the knee on the forward
# side of the hip-to-ankle axis. Only the swing foot pitches.
static func leg_pose(s:Dictionary, near:bool)->PackedVector2Array:
	var len_sc:float=float(s.get("len_sc",1.0))
	var leg_len:float=LEG_LEN*len_sc
	var hip:Vector2=s.body*Vector2(-21 if near else 19,3.*s.walk-2.)
	var phase:float=fposmod(s.wp/TAU+(.5 if near else 0.),1.)
	var f:=clampf((phase-.56)/.44,0.,1.)
	var travel:float=1.-2.*minf(1.,phase/.56)+2.*smoothstep(0.,1.,f)
	var lift:=sin(PI*f)*sin(PI*f)
	var pitch:float=.32*sin(TAU*f)*lift*s.walk
	var x:float=lerpf(-44. if near else 62.,travel*39.+(0. if near else 20.),s.walk)
	var sole:=Vector2(x,(3. if near else -3.)-31.*lift*s.walk)
	var ankle:=sole+((BOOT_ANKLE-BOOT_SOLE)*BOOT_SCALE).rotated(pitch)
	var line:=ankle-hip
	# Leave a little flex at full extension. Settle the hip inside the belt
	# instead of stretching the shin or pulling a planted sole off the floor.
	var limit:=2.*leg_len-4.
	if line.length()>limit:
		var reach:=limit+4.*(1.-exp(-(line.length()-limit)/4.))
		line=line.normalized()*reach
		hip=ankle-line
	var bend:=sqrt(maxf(0.,leg_len*leg_len-line.length_squared()*.25))
	var knee:=hip.lerp(ankle,.5)+line.normalized().orthogonal()*bend
	return PackedVector2Array([hip,knee,ankle,sole])

func lower(r,s:Dictionary):
	if coat:body_layer(r,"coat_back",s,.09*s.walk_swing+.016*sin(r.t*2.3)+.08*s.drive-.11*float(s.get("hurt",0.0)))
	for near in [false,true]:
		var chain:=leg_pose(s,near)
		leg_bind[near]=chain
		var boot_angle:=((BOOT_ANKLE-BOOT_SOLE)*BOOT_SCALE).angle_to(chain[2]-chain[3])
		var shade:=Color.WHITE if near else Color("b1a99f")
		r.at(chain[3],boot_angle,BOOT_SCALE)
		r.canvas.draw_texture(textures.boot,offsets.boot-BOOT_SOLE,shade)
		r.at()
		for piece in [["calf",1,Vector2(972,322),Vector2(967,795),.178],
				["thigh",0,Vector2(650,339),Vector2(685,739),.19]]:
			var j:int=piece[1]
			var src:Vector2=piece[3]-piece[2]
			var dst:=chain[j+1]-chain[j]
			var xf:=Transform2D(dst.angle(),Vector2(dst.length()/src.length(),piece[4]),0,chain[j])
			r.canvas.draw_set_transform_matrix(r.root*xf*Transform2D(-src.angle(),Vector2.ZERO))
			r.canvas.draw_texture(textures[piece[0]],offsets[piece[0]]-piece[2],shade)
			r.at()
	r.joints[5]=s.local_joints[5]
