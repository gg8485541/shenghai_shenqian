extends SceneTree
# Doc22 §9 / Doc23 §13. Data and combat probes only, no player save or artwork.
const Gen=preload("res://organ_gen.gd")
const Lab=preload("res://lab_data.gd")
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
const Mount=preload("res://arm_mount_catalog.gd")
const CASES={
	"drill_stomach":[0,"devour_bone","cleaver","F01","rotor"],
	"drill_sickle":[0,"retract_bleed","cleaver","F01","rotor"],
	"drill_seeker":[0,"seeker_curve","cleaver","F01","rotor"],
	"shield_crab":[2,"molt_shell","aegis","",""],
	"tentacle_hive":[3,"missile_vine","lance","","vine"],
	"frog_mist":[9,"mist_leap","","",""]
}
var checks:=0
var failed:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAILED ",label)

func chapter(lab)->Dictionary:
	var fight=Fight.new(lab.circuit_parts(),true,true,0,0,true,lab.combat_effects())
	fight.enter({"room":"H","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[]})
	for i in 3000:
		fight.tick()
		if fight.over():break
	return {"log":fight.history,"clock":fight.clock,"hp":fight.hp,"damage":fight.slot_dmg,
		"cd":fight.cd,"weapon_ready":fight.weapon_ready,"molt":fight.molt_stacks,"pressure":fight.pressure}

func culture(id:String):
	var row:Array=CASES[id]
	var lab=Lab.new("",false)
	var rec:=Gen.recipe(id)
	var slot:int=rec.slot
	for part in [0,2,4,6,7,8]:
		if Lab.Registry.slot_of(part)!=slot:lab.equip(lab.add_organ(part))
	var app:=Gen.generate(id,1111,"stable",null,[],"burn")
	var project:={"recipe_id":id,"project_id":"audit","result_seed":1111,"grade":"stable","appearance":app}
	var uid:=lab._commit_culture_organ(project)
	check(lab._commit_culture_organ(project)==uid and lab.data.organs.size()==6,id+" unique UID")
	check(lab.equip_to_slot(uid,slot),id+" equip")
	if row[2]!="":
		check(lab.set_weapon(slot,row[2]),id+" weapon")
		var mount:Dictionary=lab.mount_info(slot)
		check(mount.code==row[3] and mount.visual==row[4],id+" exact binding")
	else:check(Mount.resolve(slot,row[0],"lance").is_empty(),"no leg socket")
	var fx:Dictionary=lab.combat_effects()[slot]
	check(fx.uid==uid and fx.part==row[0] and fx.sub_action==row[1] and fx.appearance==app,id+" snapshot")
	var before:=chapter(lab)
	var alt:=Gen.generate(id,2222,"stable",{"id":"crab_shell","strength":"bold"},[],"burn")
	check(alt!=app and alt.umbilical==app.umbilical,id+" phenotype only")
	lab.organ(uid).appearance=alt
	check(before==chapter(lab),id+" visual isolation")
	if id=="tentacle_hive":
		check(str(before.log).contains("微弹齐射"),"chapter vine follow-up")
	if id=="drill_stomach":
		check(str(before.log).contains("活吞吐骨炮"),"chapter jaw follow-up")

func chaos():
	var keys:=Lab.Registry.CHAOS_LABELS.keys()
	check(keys.size()==8,"chaos roster")
	for i in keys.size():
		var pair:=[keys[i],keys[(i+1)%keys.size()]]
		var lab=Lab.new("",false)
		var uid:=lab.add_organ(14,"purple")
		lab.equip(uid)
		lab.set_weapon(0,"lance")
		var organ:=lab.organ(uid)
		organ.chaos_mechanisms=pair
		for legacy in [false,true]:
			if legacy:organ.sub_action="invalid,%s,%s,%s,%s"%[pair[0],pair[0],pair[1],keys[(i+2)%keys.size()]]
			var sim=Circuit.new(lab.circuit_parts(),true,true,0,1,true,lab.combat_effects())
			check(sim.chaos_slots.get(0)==pair,"normalize "+str(pair))
			sim.locked_slots[0]=true
			sim._queue_chaos(0)
			check(sim.chaos_pending.is_empty(),"locked")
			sim.locked_slots[0]=false
			sim._queue_chaos(0)
			sim._queue_chaos(0)
			check(sim.chaos_pending.size()==1,"same tick")
			var seen:=[]
			sim.pulse.connect(func(kind,src,_dst,_value,detail):
				if kind=="chaos" and src==0:seen.append(detail))
			sim._resolve_chaos()
			sim._resolve_chaos()
			check(seen.size()==2 and seen[0]!=seen[1],"two unique reports "+str(pair))

func _init():
	check(Gen.RECIPES.size()==CASES.size(),"recipe roster")
	for id in CASES:culture(id)
	chaos()
	print("CULTURE_MOUNT checks=",checks," failures=",failed)
	quit(1 if failed else 0)
