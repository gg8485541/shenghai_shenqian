extends RefCounted
# F9 only. Retain the shared sheet coordinates, but upload only occupied pixels.
const DIR := "res://art/rig/hunter_stage1/"
const S := 0.204
const PELVIS := Vector2(775,1210)
static var _hunter_cache := {}
var points := {}
var textures := {}
var offsets := {}

func _init():
	if not _hunter_cache.is_empty():
		points = _hunter_cache.points
		textures = _hunter_cache.textures.duplicate()
		offsets = _hunter_cache.offsets.duplicate()
		return
	if not FileAccess.file_exists(DIR+"anchors.json"):
		return
	var info:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR+"anchors.json"))
	for k in info.points:
		var p:Array = info.points[k]
		points[k] = Vector2(p[0],p[1])
	var names:Array = info.unarmed_back_to_front + info.armed_replace.far_hand
	for key in names:
		var img := Image.new()
		if not FileAccess.file_exists(DIR+key+".png") or img.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR+key+".png")) != OK:
			push_error("Missing hunter layer "+key)
			textures.clear()
			return
		var rect := img.get_used_rect()
		offsets[key] = Vector2(rect.position)
		img = img.get_region(rect)
		img.fix_alpha_edges()
		img.generate_mipmaps()
		textures[key] = ImageTexture.create_from_image(img)
	_hunter_cache = {"points": points, "textures": textures.duplicate(), "offsets": offsets.duplicate()}

func local(key:String,bulk:float,length_scale:float)->Vector2:
	return (points[key]-PELVIS)*S*Vector2(bulk,length_scale)

func paint(r,key:String,pivot:Vector2,pos:Vector2,angle:float,scale_xy:Vector2):
	r.at(pos,angle,scale_xy)
	r.canvas.draw_texture(textures[key],offsets[key]-pivot)
	r.at()

func segment(r,key:String,a:Vector2,b:Vector2,u:Vector2,v:Vector2,width:float):
	var src := v-u
	var dst := b-a
	var xf := Transform2D(dst.angle(),Vector2(dst.length()/src.length(),width),0,a)
	r.canvas.draw_set_transform_matrix(r.root*xf*Transform2D(-src.angle(),Vector2.ZERO))
	r.canvas.draw_texture(textures[key],offsets[key]-u)
	r.at()

func body_layer(r,key:String,s:Dictionary,swing:=0.0):
	var pivot:Vector2 = points.get(key,points.waist)
	var scale_xy:=Vector2(s.bulk_sc,s.len_sc)*S
	var pos:Vector2 = s.body*((pivot-PELVIS)*scale_xy)
	paint(r,key,pivot,pos,s.tilt+swing,scale_xy)

func lower(r,s:Dictionary):
	var sway:float = s.walk_swing*.085+.018*sin(r.t*2.3)+.085*s.drive
	if r.state.human_legs:
		body_layer(r,"coat_back",s,sway)
		for near in [false,true]:
			var side:String = "near_" if near else "far_"
			var hip:Vector2 = s.body*local(side+"hip",s.bulk_sc,s.len_sc)
			var step:Vector3 = r._v3_step_at(s.wp/TAU,s.walk,near,s.bulk_sc)
			var rest:Vector2 = local(side+"sole",s.bulk_sc,s.len_sc)
			var sole:=Vector2(lerpf(rest.x,step.x,s.walk),step.y - (2 if near else 1))
			var scale_xy:=Vector2(s.bulk_sc,s.len_sc)*S
			var ankle:Vector2 = sole+((points[side+"ankle"]-points[side+"sole"])*scale_xy).rotated(step.z)
			var axis:=ankle-hip
			var bend:float = (15.0 if near else 4.0)*s.bulk_sc+maxf(0,149.0*s.len_sc-axis.length())*.72
			var knee:=hip+axis*.465+axis.normalized().orthogonal()*bend
			paint(r,side+"boot",points[side+"sole"],sole,step.z,scale_xy)
			segment(r,side+"thigh",hip,knee,points[side+"hip"],points[side+"knee"],scale_xy.x)
			segment(r,side+"shin",knee,ankle,points[side+"knee"],points[side+"ankle"],scale_xy.x)
		r.joints[5]=s.local_joints[5]

func torso(r,s:Dictionary,chest_id:int):
	# The neck tucks under the raised collar.
	if r.state.human_head:
		paint(r,"head",points.neck,s.neck,s.head_tilt,Vector2.ONE*S*s.bulk_sc)
	body_layer(r,"torso",s)
	if r.state.human_legs:
		body_layer(r,"coat_front",s,-.045*s.walk_swing+.012*sin(r.t*2.3))
	if chest_id < 0:
		body_layer(r,"chest_gear",s)

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	var a:Vector3 = ap.c0
	ap.upper = (-.58 if raised else -.18)+.2*swing+.035*sin(seconds*2.1)+.35*a.x-1.08*a.y
	ap.lower = (-1.32 if raised else -.23)+.16*swing+.04*sin(seconds*2.1)-1.75*a.x-.52*a.y
	ap.elbow = ap.shoulder+Vector2.DOWN.rotated(ap.upper)*65
	ap.wrist = ap.elbow+Vector2.DOWN.rotated(ap.lower)*49
	ap.fist_angle = ap.lower+.21-.34*a.x+.38*a.y
	ap.grip = ap.wrist+((points.grip-points.far_wrist)*S).rotated(ap.fist_angle)

func knife(r,ap:Dictionary):
	for key in ["cleaver","far_grip"]:
		paint(r,key,points.grip,ap.grip,ap.fist_angle,Vector2.ONE*S)
	arm(r,ap.shoulder,ap.elbow,ap.wrist,false,false,false)
	r.joints[0]=ap.grip

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	var side:="near_" if near else "far_"
	var u:Vector2=points[side+"shoulder"]
	var v:Vector2=points[side+"elbow"]
	var w:Vector2=points[side+"wrist"]
	if not skip:
		if hand:
			paint(r,side+"hand",w,wrist,(w-v).angle_to(wrist-elbow),Vector2.ONE*S)
		segment(r,side+"forearm",elbow,wrist,v,w,S)
	segment(r,side+"upper",p,elbow,u,v,S)
