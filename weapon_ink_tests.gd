extends SceneTree
const Ink=preload("res://weapon_ink.gd")
const FX=preload("res://vfx_draw.gd")
const Room=preload("res://engine_room.gd")
const Circuit=preload("res://circuit.gd")
var errors:=0
var checks:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _init():
	for id in Ink.IDS:
		for tier in [0,3,5,10,15]:
			var m:={"weapon":id,"index":0}
			if tier>=10:m.mastery={"awake":tier==15}
			var s=Ink.signature(m,{"weapon_level":tier,"weapon_picks":{"3":"a","5":"a"}})
			check(s.rank==tier and s.accent==(tier==15),id+str(tier))
	var room=Room.new()
	room.d=Circuit.new(Circuit.FIRE)
	room.time=1.0
	var shot={"weapon":"gun","ink":{"id":"gun","rank":10,"accent":false}}
	room.receive_vfx("impact","fire",0,0,0,shot)
	room.time+=0.07
	room.receive_vfx("impact","fire",0,0,0,shot)
	check(room.skill_vfx.size()==1 and room.skill_vfx.front().t0==1.0,"do not restart peak")
	var shell=shot.duplicate(true)
	shell.ink.surface="shell"
	room.receive_vfx("impact","fire",0,0,0,shell)
	check(room.skill_vfx.front().meta.ink.surface=="shell" and room.skill_vfx.front().t0==1.0,"surface refreshed without restarting pulse")
	var finisher=shot.duplicate(true)
	finisher.ink.accent=true
	room.receive_vfx("impact","fire",0,0,0,finisher)
	check(room.skill_vfx.front().meta.ink.accent,"preserve finisher")
	room.time+=0.02
	room.receive_vfx("impact","fire",0,0,0,shot)
	check(room.skill_vfx.front().meta.ink.accent,"ordinary impact cannot demote finisher")
	var arrow=shot.duplicate(true)
	arrow.ink.id="volley"
	room.receive_vfx("impact","abyss",0,0,0,arrow)
	var group=FX.visible_skills(room.skill_vfx,room.time,true)
	check(group.size()==2 and group.back().meta.ink.accent,"same impact style distinct weapons")
	# This fixture never enters the tree, so _ready has not parented its sound node.
	if room.sound.get_parent()==null:room.sound.free()
	room.free()
	print("WEAPON_INK ",checks," failed=",errors)
	quit(int(errors>0))
