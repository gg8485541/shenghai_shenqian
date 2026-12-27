extends SceneTree
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
const Art=preload("res://enemy_draw.gd")
var checks:=0
var fails:=0
func check(pass_test:bool,msg:String):
	checks+=1
	if not pass_test:
		fails+=1
		printerr("FAIL ",msg)
func _init():
	call_deferred("run")
func run():
	var r=load("res://reef.tscn").instantiate()
	root.add_child(r)
	r.set_process(false)
	r.sound.muted=true
	r.debris_on=false
	check(Art.injury({})==0,"preview default")
	check(Art.injury({"hp":8,"maximum":100})==1,"critical health")
	check(Art.injury({"hp":40,"maximum":100})<Art.injury({"hp":30,"maximum":100}),"injury progression")
	check(Art.heartbeat(0.16)>Art.heartbeat(0.40) and Art.heartbeat(0.4)>Art.heartbeat(0.77),"double beat")
	for zone in ["furnace","reef","bell","spire","chamber","endless"]:
		var d=Fight.new(Circuit.FIRE,true,true)
		r.d=d
		d.enter({"zone":zone,"room":"G","depth":2,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[],"seed":509,"mutations":[]})
		d.targets.clear()
		d.creatures.clear()
		r.formation_slots.clear()
		r.unit_last_pos.clear()
		for j in 4:
			d.creatures.append(j)
			d.targets.append(d._make_enemy(j,j))
		d.pulse.connect(r.receive)
		d.hit(0,15,0)
		r._advance_visuals(0.08)
		check(r._flinch(0)>0,zone+" recoil on hit")
		check(r._flinch(1)==0,zone+" no collateral recoil")
		for j in 4:
			d.hit(j,99999,0,null,0)
			check(not d.active(j) and r.remains.size()==j+1,zone+" inactive once "+str(j))
			r._fall_enemy(j)
			check(r.remains.size()==j+1,zone+" no duplicate")
		d.targets[1].limbs[0].broken=true
		r._advance_visuals(0.1)
		check(r.remains[1].unit.limbs[0].broken,zone+" same-hit break retained")
		check(not d.targets[1].has("_fall"),zone+" rendering cannot modify model")
		check(not r.remains[1].debris,zone+" respects debris off")
		r._advance_visuals(0.29)
		check(r.remains[0].unit._fall>0.99 and r.remains[1].modulate.a<1.0,zone+" collapse and fade")
		d.wave_idx+=1
		d.targets[0]=d._make_enemy(0,0)
		check(r._flinch(0)==0,zone+" new target")
		r._advance_visuals(0.21)
		check(r.remains.is_empty(),zone+" old wave cleanup")
		d.room="H"
		d.targets[0].hp=0
		r._fall_enemy(0)
		check(r.remains.is_empty(),zone+" boss handled separately")
		d.targets[1].swallowed=true
		r._fall_enemy(1)
		check(r.remains.is_empty(),zone+" swallowed excluded")
		d.targets[1].swallowed=false
		r._fall_enemy(1)
		check(r.remains.size()==1 and r.remains[0].summoned,zone+" summon")
		r._clear_remains()
		check(r.remains.is_empty() and r.flinches.is_empty(),zone+" scene reset")
	var same=Fight.new(Circuit.FIRE,true,true)
	r.d=same
	same.enter({"zone":"furnace","room":"G","depth":2,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[],"seed":509,"mutations":[]})
	r.formation_slots.clear()
	same.pulse.connect(r.receive)
	same.targets[0].shell=1
	same.hit(0,99999,0,null,100)
	r._advance_visuals(0.05)
	check(not same.active(0) and same.targets[0].limbs[0].broken,"lethal hit also tears limb")
	check(not r.remains.is_empty() and r.remains[0].unit.limbs[0].broken,"corpse captures actual same-tick break")
	r.queue_free()
	await process_frame
	print("ENEMY_LIFE checks=",checks," failures=",fails)
	quit(1 if fails else 0)

