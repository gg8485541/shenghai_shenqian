extends Node2D
# 战斗层后方的短时残躯。保留死亡单位引用直到同击破拆结算完，再复制姿态。
const DURATION:=0.64
var rig
var unit:Dictionary
var zone:String
var species:int
var origin:Vector2
var size_factor:float
var pose_time:float
var age:=0.0
var summoned:bool
var omit_jaw:bool
var sacs:Array
var wave:int
var debris:bool
var captured:=false
var style:String

static func motion_type(z:String,sp:int)->String:
	if z=="furnace":return ["hound","steel","spider","pump"][sp]
	if z=="reef" and sp==1:return "crab"
	if z=="spire":return "spore"
	if z=="chamber" or z=="endless":return "ash"
	return "steel" if z=="bell" else "flesh"

func setup(view,idx:int):
	var d=view.d
	rig=view.enemy_draw
	zone=d.zone
	species=d.creatures[idx]
	style=motion_type(zone,species)
	unit=d.targets[idx]
	wave=d.wave_idx
	pose_time=view.time
	summoned=d.room=="H"
	omit_jaw=summoned and d.matron_fuse_state=="fused"
	size_factor=0.78 if summoned else (0.72 if view._row_slot(idx)[0]==1 else 0.90)*(0.88 if d.targets.size()>=4 else 1.0)
	origin=view.point(idx)
	var uid=str(unit.get("uid",""))
	if uid!="" and view.unit_last_pos.has(uid):origin=view.unit_last_pos[uid]-view.camera
	sacs=[0,0]
	for swarm in d.spider_swarms:
		if swarm.host_uid==uid and swarm.wave_no in [0,1]:sacs[swarm.wave_no]=2
	debris=view.debris_on
	show_behind_parent=true
	position=origin+view.camera

func advance(dt:float,cam:Vector2,current_wave:int)->bool:
	if not captured:
		unit=unit.duplicate(true)
		captured=true
	if wave!=current_wave:age=maxf(age,0.44)
	age+=dt
	if age>=DURATION:return false
	var collapse:=smoothstep(0.045,0.38,age)
	var drift:=1.0-pow(1.0-minf(age/0.38,1.0),2.0)
	var floating:=style in ["spore","ash"]
	var drop:=0.0
	var tilt:=-0.16
	match style:
		"hound":tilt=-0.24
		"spider","crab":tilt=0.04
		"steel":
			tilt=-0.46
			drop=6.0 if zone=="furnace" else 24.0
		"pump":tilt=-0.56;drop=26.0
		"spore","ash":tilt=0.27;drop=36.0
		_:tilt=-0.62;drop=28.0
	var recoil:=sin(PI*minf(age/0.21,1.0))
	var bounce:=sin(PI*clampf((age-0.36)/0.14,0.0,1.0))
	position=origin+cam+Vector2(27*drift,drop*collapse-9*recoil-4*bounce)*size_factor
	rotation=tilt*collapse+0.1*recoil
	unit["_fall"]=collapse
	var light:=1.0-0.57*collapse
	modulate=Color(light,light,light+0.05*collapse,1.0-smoothstep(0.23 if floating else 0.33,DURATION,age))
	queue_redraw()
	return true

func _draw():
	var sc:=size_factor
	var p:=Vector2.ZERO
	var t:=pose_time+minf(age,0.19)
	var sp:=species
	match zone:
		"furnace":
			match sp:
				0:rig.draw_hound(self,unit,Vector2(0,22 if summoned else 18),0.66 if summoned else 0.82*sc,t,0.0,0.0,omit_jaw)
				1:rig.draw_sentinel(self,unit,Vector2(0,0 if summoned else 10),0.68 if summoned else 0.84*sc,t)
				2:rig.draw_spider(self,unit,Vector2(0,18),0.72 if summoned else 0.94*sc,t,{"sac_states":sacs})
				3:rig.draw_pump_priest(self,unit,p,sc,t)
		"reef":
			if sp==1:rig.draw_crab(self,unit,Vector2(0,10 if summoned else 12),0.50 if summoned else 0.56*sc,t)
			else:rig.draw_split_reef(self,sp,unit,p,0.80 if summoned else sc,t)
		"spire":rig.draw_spire(self,sp,unit,p,sc,t)
		"chamber":
			if sp==0:rig.draw_fission_angel(self,unit,p,sc,t)
			else:rig.draw_chamber_court(self,sp,unit,p,sc,t)
		_:
			if zone=="endless" and sp==2:rig.draw_sacred_seraph(self,sp,unit,p,sc,t)
			else:rig.draw_bell_chassis(self,sp,unit,p,sc,t)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not debris:return
	var col:Color={"spore":Color("9cefa7"),"ash":Color("ffdc94"),"steel":Color("ffc176"),"spider":Color("e79739")}.get(style,Color("bf996c"))
	for i in 9:
		var a:=maxf(0,age-0.018*i)
		if a<=0:continue
		var v:=Vector2(174*sin(i*2.4),-95-100*absf(cos(i*0.7)))
		var float_up:=style in ["spore","ash"]
		var pt:=(v*a+Vector2(0,(90 if float_up else 640)*a*a))*sc
		if style=="spore":draw_arc(pt,2.4+i%3,0,TAU,10,col,1.2,true)
		else:draw_line(pt,pt-Vector2(v.x,v.y+(180 if float_up else 1280)*a)*0.035,col,2.4,true)
