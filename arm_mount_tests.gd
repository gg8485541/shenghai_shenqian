extends SceneTree
const Lab=preload("res://lab_data.gd")
const Sim=preload("res://circuit.gd")
const Mount=preload("res://arm_mount_catalog.gd")
const Fusion=preload("res://arm_fusion.gd")
const Weapons=preload("res://arm_weapons.gd")
var failures:=0
var profiles:=0

func check(ok:bool,label:String):
	if ok:return
	failures+=1
	if failures<15:printerr("FAIL ",label)

func fight(lab,slot:=0)->Array:
	var sim=Sim.new(lab.circuit_parts(),true,true,0,1,true,lab.combat_effects())
	var ctx=sim.root_event(slot)
	sim.begin(slot,Sim.NORMAL,ctx)
	sim.perform(slot,ctx)
	for i in 250:sim.tick()
	return [sim.slot_dmg,sim.weapon_ready,sim.cd]

func _initialize():
	check(Mount.SOCKETS.size()==24 and Mount.WEAPONS.size()>=48 and Mount.RECIPES.size()==12,"catalog")
	var covered:=[]
	for id in Weapons.LIST:
		if Mount.WEAPONS.has(id):covered.append(id)
		else:check(false,"missing weapon mount "+id)
	for id in Mount.WEAPONS:
		check(Weapons.LIST.has(id),"unknown weapon "+id)
	print("MOUNT coverage=",covered.size(),"/",Weapons.LIST.size())
	var gun:=Fusion.profile(0,10,"gun","热武器",0.,0)
	Fusion.outlet(gun,Transform2D(.3,Vector2(3.,4.)),Vector2(80.,30.))
	check(gun.ports.size()==3 and gun.ports[0].distance_to(gun.ports[2])>10.,"distinct barrels")
	# Test the receiver against the moving organ, not just the idle wrist.
	for tick in range(0,49):
		var age:=tick*.01
		var saw:=Fusion.profile(0,10,"evo_jellyfish","热武器",age,tick)
		var tangent:=Vector2.from_angle(-1.12*Fusion.DiverRig._attack_curve_static(age,.48).y)
		check(tangent.cross(saw.offset)<-28.,"saw clearance")
		for guard in [2,21]:
			var shield:=Fusion.profile(1,guard,"aegis","盾牌",age,tick,true,"21/aegis")
			check(shield.offset.length()>78.,"shield rims")
		var claw:=Fusion.profile(1,22,"evo_rail_crossbow","弓弩",age,tick)
		check(claw.offset.y>=50.,"clamp below pincer")
		var whip:=Fusion.profile(0,14,"evo_jellyfish","热武器",age,tick)
		check(whip.offset.y<=-38.,"gun above whip")
	var active:=[]
	for part in Mount.SOCKETS:
		var native:=Lab.Registry.slot_of(part)
		for id in covered:
			var binding:=Mount.resolve(native,part,id)
			check(not binding.is_empty() and binding.tags!="" and binding.tip.is_finite(),"missing "+id)
			if binding.is_empty():continue
			if binding.ready and binding.code!="":active.append(binding.code)
			for slot in ([0,4] if native==0 else [1]):
				for sk in Lab.Registry.SKELETONS:
					for tick in [-1,0,18,32,80]:
						var f:=Fusion.profile(slot,part,id,Weapons.family_of(id),tick*.01,tick,sk=="humanoid")
						profiles+=1
						check(f.offset.is_finite() and f.scale>0. and is_finite(f.angle),"geometry")
						if slot==4 or sk!="humanoid":check(f.binding.visual=="","rig fallback")
						if id!="cleaver":check(not f.rotor and f.growth==0.,"wrong blade "+id)
						if f.binding.socket=="levitate":check(f.cover==0. and f.stow==0.,"floating")
	active.sort()
	check(active==["F01","F02","F03","F04","F05","F06","F07","F08","F09","F10","F11","F12"] and profiles==36*covered.size()*Lab.Registry.SKELETONS.size()*5,"batch")
	check(Mount.resolve(1,3,"lance").code=="" and Mount.resolve(1,19,"cleaver").visual=="auger","shared")
	check(Mount.resolve(1,2,"aegis").code=="" and Mount.resolve(1,2,"aegis").visual=="","no F10 leak to 02")
	check(Mount.resolve(1,19,"repeater").code=="F09" and Mount.resolve(1,19,"repeater").visual=="volt","F09 binding")
	check(Mount.resolve(1,21,"aegis").code=="F10" and Mount.resolve(1,21,"aegis").visual=="porcelain","F10 binding")
	check(Mount.resolve(0,12,"rail").code=="F11" and Mount.resolve(0,12,"rail").visual=="optic","F11 binding")
	check(Mount.resolve(1,3,"thorn").code=="F12" and Mount.resolve(1,3,"thorn").visual=="briar","F12 binding")
	check(Mount.resolve(1,14,"lance").is_empty() and Mount.resolve(0,0,"bad").is_empty(),"invalid")
	for pair in [[0,"cleaver"],[1,"gun"],[14,"lance"],[14,"cleaver"],[0,"lance"],[10,"flamer"],[11,"maul"],[22,"ram"],[19,"repeater"],[21,"aegis"],[12,"rail"],[3,"thorn"]]:
		var lab=Lab.new("",false)
		var slot:=int(Lab.Registry.slot_of(pair[0]))
		lab.equip(lab.add_organ(pair[0]))
		lab.set_weapon(slot,pair[1])
		var baseline:=fight(lab,slot)
		check(lab.toggle_arm_visual(slot) and lab.mount_info(slot).visual=="","toggle")
		check(fight(lab,slot)==baseline and (pair[1]=="aegis" or baseline[0][slot]>0),"combat parity "+str(pair))
		var fx:Dictionary=lab.combat_effects()[slot]
		var generic:=Fusion.profile(slot,pair[0],pair[1],Weapons.family_of(pair[1]),.24,24,true,fx.visual_off)
		check(generic.binding.visual=="" and not generic.rotor and generic.growth==0.,"generic")
	var path:="user://arm_mount_%d.json"%Time.get_ticks_usec()
	var save=Lab.new(path,true)
	for id in Sim.FIRE:save.equip(save.add_organ(id))
	save.equip(save.add_organ(14))
	save.set_weapon(0,"lance")
	check(save.toggle_arm_visual(0) and save.collect_work(0),"gallery")
	save.set_weapon(0,"cleaver")
	check(save.mount_info(0).visual=="auger","different pair")
	save=Lab.new(path,true)
	save.load_save()
	check(save.combat_effects()[0].get("visual_off")=="14/lance","load")
	check(save.wear_work(0) and save.mount_info(0).visual=="","restore")
	for suffix in ["",".prev",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	var growth=Lab.new("",false)
	growth.equip(growth.add_organ(32))
	growth.equip_to_slot(growth.add_organ(14,"gold"),4)
	growth.data.sockets[4]=15
	var back:Dictionary=growth.combat_effects()[4]
	check(back.socket_slot==4 and back.tier==15 and back.organ_quality=="gold","back tier")
	for part in 72:
		var options:=Lab.branch_options(part,8)
		check(options.size()==2,"branches "+str(part))
		for option in options:
			for quality in ["white","green","blue","purple","gold","crimson"]:
				var fx:={"part":part,"branch8":option[0],"organ_quality":quality,"tier":15}
				check(Lab.eligible_mutation_branch(fx)==(option[0] if quality in ["gold","crimson"] else ""),"quality")
				fx.tier=14
				check(Lab.eligible_mutation_branch(fx)=="","tier")
	print("MOUNT profiles=",profiles," active=",active," failures=",failures)
	quit(1 if failures else 0)
