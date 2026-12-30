extends RefCounted
# One persistent sample rig per equipped arm. Solve the socket inside the
# character rig, then draw the long attachments in unbounded room space.
const Rotor=preload("res://tools/vine_lance/rotor.gd")
const Mantis=preload("res://tools/vine_lance/mantis.gd")
const Vine=preload("res://tools/vine_lance/tendril.gd")
const Auger=preload("res://tools/vine_lance/cleaver.gd")
var actors:Dictionary={}
var released:=false
var released_at:=-1
var last_phase:=0.
var locked_target:=Vector2.ZERO
var locked_index:=-1
var locked_unit:Dictionary={}
var lift:=0.

const ACTORS={"rotor":Rotor,"mantis":Mantis,"vine":Vine,"auger":Auger}

static func mantis_time(age:float)->float:
	# Launches are 9 simulation ticks apart. Hold the wrist through contact.
	if age<0. or age>1.12:return 0.
	if age<.27:return .67+age*(.21/.09)
	if age<.423:return lerpf(1.30,1.83,(age-.27)/.153)
	if age<.53:return lerpf(1.83,Mantis.SLICE,(age-.423)/.107)
	if age<.73:return lerpf(Mantis.SLICE,Mantis.ARRIVAL,(age-.53)/.20)
	return Mantis.ARRIVAL+maxf(0.,age-.785)*4.32

func prepare(pose:Dictionary,frames:Dictionary,hero:Vector2,zoom:float)->Vector2:
	var actions:Dictionary={}
	for slot in [0,1]:
		if not frames.has(slot):continue
		var f:Dictionary=frames[slot]
		var script=ACTORS.get(f.binding.visual)
		if script==null:continue
		if pose.has("install") and pose.install.progress[slot]<.86:continue
		if not actors.has(slot) or actors[slot].get_script()!=script:
			var actor=script.new()
			actor.prepare()
			actors[slot]=actor
		var h=actors[slot]
		actions[slot]=h
		f.action=h
		var age:=float(f.age)
		var shot_age:=float(f.elapsed)*.01
		age=clampf(age,0.,1.2)
		var scale0:=zoom/1.31
		var target:Vector2=f.target
		if script==Mantis:
			# A cast during gun cooldown gets the sickle only.
			h.t=mantis_time(age if absf(shot_age-f.age)<.005 else age+.27)
			pose.slot0_age=Mantis.body_age(h.t)
		elif script==Rotor:
			var t:=minf(age*10.-.76,.74)+maxf(0.,age-.19)*4.25
			h.clock_s=t
			h.tension=smoothstep(-.4,.4,t)*(1.-smoothstep(.4,.68,t))
			h.pull=sin(PI*smoothstep(1.11,1.49,t))
			pose.thrust=Rotor.stroke(t)
		else:
			h.strain=f.part
			var contact:=.18 if f.id=="lance" else .15
			var t:=minf(.74,age*.74/contact)+maxf(0.,age-contact-.035)*3.08
			h.clock_s=t
			h.launch=smoothstep(.61,.84,t)*(1.-smoothstep(1.08,1.395,t))
			h.tension=smoothstep(.29,.62,t)*(1.-smoothstep(.615,.69,t))
			h.pull=sin(PI*smoothstep(1.11,1.49,t))
			h.beat=lerpf(-.25,1.35,smoothstep(.57,.99,t)) if t<1.07 else lerpf(1.35,-.25,smoothstep(1.07,1.41,t))
			target.x=minf(1500.,target.x+276.)
			target.y+=(-4. if slot==1 else -48.)
			# Keep a readable silhouette over a longer span at combat zoom.
			scale0*=1.+.38*h.launch
			f.exit_point=target
		h.projection=Transform2D(0.,Vector2.ONE*scale0,0.,Vector2.ZERO)
		h.combat_target=target/scale0
	pose.arm_actions=actions
	return hero

func draw(room,pose:Dictionary,behind:bool):
	if not (pose.arm_actions.get(0) is Mantis):released=false
	if pose.arm_actions.is_empty():return
	var r=room.diver
	if not pose.has("arm_solution"):
		pose.arm_solution=r.compute_pose(room.parts,room.hero_feet,pose.zoom,room.time,pose.target,pose,room.d.effects)
	var solved:Dictionary=pose.arm_solution
	var previous:Transform2D=r.root
	var canvas=r.canvas
	var seconds:float=r.t
	r.canvas=room
	r.t=room.time
	for slot in pose.arm_actions:
		var h=pose.arm_actions[slot]
		var f:Dictionary=room.arm_frames[slot]
		# Pass the shaft behind the enemy only while extended.
		var buried:bool=h is Vine and h.launch>.35
		if behind!=buried:
			if buried and not behind:impact(room,f,h.clock_s-.74)
			continue
		var ap:Dictionary=solved.main_arm if slot==0 else solved.off_arm
		var xf:Transform2D=h.projection
		r.root=xf.affine_inverse()*solved.root
		var joint:Vector2=r.joints[0]
		if h is Mantis:
			h.light_enabled=room.flash_on and not room.warning_priority
			if h.t>1.86 and h.t<2.4 and h.light_enabled:
				draw_sweep(room,h,ap)
			if h.t>=Mantis.SLICE and h.t<=Mantis.ARRIVAL+.24:
				if not released or released_at!=f.cast_time or h.t<last_phase:
					var phase:float=h.t
					var arm:=ap.duplicate()
					h.t=Mantis.SLICE
					h.knife_pose(arm,0.,room.time,false)
					h.release_frame=xf*h.blade_frame(arm,r.root)
					h.t=phase
					h.knife_pose(arm,0.,room.time,false)
					released_at=f.cast_time
					released=true
					locked_target=f.target
					locked_index=room.d.victim()
					locked_unit=room.d.targets[locked_index] if room.d.active(locked_index) else {}
					lift=86. if pose.arm_actions.get(1) is Vine else 0.
				last_phase=h.t
			else:released=false
		h.knife(r,ap)
		r.joints[0]=joint
		room.draw_set_transform_matrix(Transform2D.IDENTITY)
		f.anchor=solved.root*ap.wrist
		f.mount=f.anchor
		if h is Mantis:
			f.port=xf*h.muzzle
			f.edge=xf*h.edge
			if released:
				var live:bool=room.d.active(locked_index) and is_same(locked_unit,room.d.targets[locked_index])
				if live:locked_target=room.point(locked_index)
				h.wave(room,locked_target,pose.zoom/.61,live and room.debris_on and not room.warning_priority,lift)
				f.wave_tip=h.wave_tip
				f.release=h.release_frame
				if live and h.t>=Mantis.ARRIVAL:
					f.contact=true
			if not room.flash_on:continue
			for shot in Mantis.SHOTS:
				var flash:=1.-smoothstep(0.,.105,h.t-shot)
				if h.t>=shot and flash>0.:
					room.glow(f.port,48.*flash,Color(1.,.52,.07,.82),.52)
					room.ln(f.port,f.port+Vector2(42.*flash,0),Color("ffe197"),4.*flash)
		else:
			f.port=xf*h.tip
			if h is Rotor:
				f.mount=xf*h.hub
				impact(room,f,h.clock_s-.74)
	r.root=previous
	r.canvas=canvas
	r.t=seconds

# Read the last rendered phase from the game loop. Repeated draws and pauses
# cannot restart the cues. Only the sickle holds its pose at contact.
func feedback(room):
	var f:Dictionary=room.arm_frames.get(0,{})
	if not (f.get("action") is Mantis):return
	var phase:float=f.action.t
	if phase>=1.9 and phase<2.20 and room.events.get("sickle_swing")!=f.cast_time:
		room.events.sickle_swing=f.cast_time
		room.sound.play_at("whip",room.hero_feet.x,-7.,.84,1)
	if f.get("contact",false) and room.events.get("sickle_cut")!=f.cast_time:
		room.events.sickle_cut=f.cast_time
		room.sound.play_at("limb_break_mech",locked_target.x,-6.,.83,1)
		if room.shake_on and not room.warning_priority:room.shake=maxf(room.shake,6.)

func recoil(room)->float:
	var h=room.arm_frames.get(0,{}).get("action")
	if not (h is Mantis) or not released or locked_index!=0:return 0.
	if not room.d.active(0) or not is_same(locked_unit,room.d.targets[0]):return 0.
	var a:float=h.t-Mantis.ARRIVAL
	return 1.-smoothstep(.025,.29,a) if a>=0. else 0.

static func impact(room,f:Dictionary,age:float):
	if not room.flash_on or room.warning_priority or age<0. or age>.42:return
	var contact:Vector2=f.target
	if f.has("exit_point"):contact.y=lerpf(contact.y,f.exit_point.y,.65)
	var xf:=Transform2D(0.,Vector2.ONE*.45,0.,contact)
	room.draw_set_transform_matrix(xf)
	const Hit=preload("res://arm_impact.gd")
	if room.debris_on:
		Hit.burst(room,Vector2(-96,0),age,false,true)
		if f.has("exit_point"):Hit.burst(room,Vector2(292,0),age-.1,true,true)
	else:
		room.glow(Vector2.ZERO,110.,Color(1.,.6,.22,1.-smoothstep(0.,.16,age)))
	room.draw_set_transform_matrix(Transform2D.IDENTITY)

# Reconstruct the most recent 195 ms of the stationary swing.
# Sampling the solver also works when scrubbing back through a replay.
static func draw_sweep(room,h,ap:Dictionary):
	var now:float=h.t
	var trail:=PackedVector2Array()
	trail.resize(121)
	var xf:Transform2D=h.projection
	var base:Transform2D=room.diver.root
	var arm:=ap.duplicate()
	for i in 121:
		var at:=1.78+i/240.
		if at>now or at<now-.195:continue
		h.t=at
		h.knife_pose(arm,0.,room.time,false)
		trail[i]=xf*(h.blade_frame(arm,base)*(Mantis.SICKLE_TIP-Mantis.SICKLE_CENTER))
	h.t=now
	h.knife_pose(arm,0.,room.time,false)
	Mantis.sweep(room,now,trail,xf*(base*ap.wrist))
