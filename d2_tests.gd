extends SceneTree
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")

var fails=0
var passed=0

func ok(cond, msg):
	if cond:
		passed+=1
	else:
		fails+=1
		print("FAIL: ", msg)

func _sim_fight(f:Fight, max_cs:=28000):
	var steps=0
	while not f.over() and steps<max_cs:
		f.tick()
		steps+=1
	return f.hp>0 and f.over()

func _endgame_loadout(parts:Array, fv0:String="bone_court"):
	var boost={}
	for sl in 6:
		boost[sl]={
			"part":parts[sl],"tier":10,"branch":"pierce_burn_3" if parts[sl]==0 else "",
			"branch5":"burn_tag_haste" if parts[sl]==0 else "",
			"innate":"payback" if sl==0 else ("ember_echo" if sl==4 else ""),
			"instinct":"irritable" if sl==0 else "",
			"faction_variant":fv0 if sl==0 else ("deep_abyss" if sl==1 else "rot_garden"),
			"relic_power":"relic_ichor_leech" if sl==0 else ("relic_dual_port" if sl==2 else ""),
			"relic_tier":3 if sl==0 else (2 if sl==2 else 0),
			"sub_action":""
		}
	return boost

func _init():
	# 1. Data layer & save migration
	var path="user://test_d2_save.json"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s=Lab.new(path,true)
	s.load_save()
	ok(not s.set_dive_zone("chamber"), "chamber locked initially")
	ok(not s.set_dive_zone("endless"), "endless locked initially")
	ok(not s.sign_hunt_contract(0,"bone_court","relic_ichor_leech"), "hunt contract locked before endless")

	# Simulate legacy spire win -> reload migration unlocks chamber
	s.data.boss_wins=1
	s.data.bell_wins=1
	s.data.furnace_wins=1
	s.data.spire_wins=1
	s.save()
	var s_mig=Lab.new(path,true)
	s_mig.load_save()
	ok(bool(s_mig.data.chamber_unlocked), "save migration unlocks chamber from spire_wins")
	ok(s_mig.set_dive_zone("chamber"), "set_dive_zone accepts chamber when unlocked")

	# Chamber win -> unlocks endless & contracts
	s_mig.data.chamber_wins=1
	s_mig.data.nutrition=60
	s_mig.save()
	var s2=Lab.new(path,true)
	s2.load_save()
	ok(bool(s2.data.endless_unlocked), "save migration unlocks endless from chamber_wins")
	ok(s2.set_dive_zone("endless"), "set_dive_zone accepts endless when unlocked")

	# 2. Hunt Contract lifecycle (sign -> persist -> defeat safe -> elite win fulfills!)
	ok(s2.sign_hunt_contract(1,"heretic_lab","relic_neural_steal"), "sign_hunt_contract succeeds with 60 nutrition")
	ok(int(s2.data.nutrition)==35, "contract deducts 25 nutrition (left=%d)"%int(s2.data.nutrition))
	var s3=Lab.new(path,true)
	s3.load_save()
	ok(s3.contract_active() and int(s3.data.hunt_contract.part)==1 and str(s3.data.hunt_contract.faction)=="heretic_lab", "contract persists across reload")

	# Defeat does NOT consume contract
	var r_loss=Run.new(s3)
	r_loss.start_room("G")
	var f_loss=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_loss.enter(r_loss.r)
	f_loss.hp=0
	r_loss.settle(f_loss)
	ok(s3.contract_active(), "defeat does NOT consume active hunt contract")

	# Elite win fulfills contract with exact part, faction variant & relic power
	var r_win=Run.new(s3)
	var before_organs=s3.data.organs.size()
	r_win.start_room("G")
	var f_win=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_win.enter(r_win.r)
	for ti in f_win.targets.size():f_win.targets[ti].hp=0
	f_win.pending_waves.clear()
	f_win.hp=80
	r_win.settle(f_win)
	ok(not s3.contract_active(), "contract marked fulfilled after room G win")
	ok(s3.data.organs.size()>before_organs, "contract dropped guaranteed organ")
	var found_contract_organ=false
	for o in s3.data.organs:
		if str(o.get("origin",""))=="contract":
			found_contract_organ=(int(o.part)==1 and str(o.faction_variant)=="heretic_lab" and str(o.relic_power)=="relic_neural_steal" and int(o.relic_tier)>=2)
	ok(found_contract_organ, "fulfilled contract organ matches part=1, heretic_lab, relic_neural_steal tier>=2")

	# 3. Cross-zone progression: spire -> chamber -> endless -> deeper (depth 2, 3)
	s3.data.dive_zone="spire"
	s3.data.reef={}
	var r_ch=Run.new(s3)
	r_ch.r.phase="bell"
	r_ch.cross_to_chamber()
	ok(r_ch.zone_id()=="chamber" and r_ch.r.room=="A", "cross_to_chamber transitions cleanly from spire")
	r_ch.r.phase="bell"
	r_ch.cross_to_endless()
	ok(r_ch.zone_id()=="endless" and int(r_ch.r.depth)==1, "cross_to_endless transitions cleanly from chamber")
	r_ch.r.phase="bell"
	r_ch.deeper()
	ok(int(r_ch.r.depth)==2, "endless deeper advances to depth 2")
	r_ch.r.phase="bell"
	r_ch.deeper()
	ok(int(r_ch.r.depth)==3, "endless deeper advances unboundedly to depth 3")

	# 4. Creator Boss 3-Phase Mechanics: Reverse-Graft, Backfire, Reclaim, Hijack & Reverse Surge
	var heretic_load=_endgame_loadout(Circuit.FIRE,"heretic_lab")
	var f_cr=Fight.new(Circuit.FIRE,true,true,0,0,true,heretic_load,{"frame":"seed_ossmodula","dermal":"seed_sacred_porcelain","gland":"seed_ocular_node"},"heart_ichor")
	f_cr.enter({"zone":"chamber","room":"H","depth":1,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":77})
	ok(f_cr.boss_phase==1 and f_cr.species_name(4)=="半苏醒造物主", "Creator boss spawns in Phase 1")
	# Force Phase 2 (<= 66% HP) -> Reverse-Graft steals player slot 0
	f_cr.targets[0].hp=roundi(f_cr.targets[0].maximum*0.64)
	f_cr._step_boss_mechanics()
	ok(f_cr.boss_phase==2 and f_cr.grafted_active and bool(f_cr.locked_slots.get(0,false)), "Phase 2 Reverse-Graft locks player main arm")
	ok(not f_cr.ready(0), "locked main arm cannot fire normally while grafted")
	# Wait for heretic arm backfire!
	var hp_boss_pre=f_cr.targets[0].hp
	f_cr.grafted_atk_cd=1
	f_cr._step_boss_mechanics()
	ok(f_cr.grafted_backfire_count==1 and f_cr.targets[0].hp<hp_boss_pre, "feeding heretic/overheat arm causes Reverse-Graft BACKFIRE self-damage")
	# Break grafted shell -> reclaim arm + shatter dmg + mimic/overclock
	var hp_reclaim_pre=f_cr.targets[0].hp
	f_cr.hit(0,30,1,null,60)
	ok(not f_cr.grafted_active and f_cr.grafted_reclaimed and not bool(f_cr.locked_slots.get(0,false)), "breaking grafted_shell reclaims player main arm")
	ok(hp_reclaim_pre-f_cr.targets[0].hp>=200 and f_cr.mimic_stacks>=2, "reclaiming arm deals 220 shatter dmg and grants mimic stacks")
	# Force Phase 3 (<= 33% HP) -> Circuit Hijack & Reverse Surge via pressure discharge
	f_cr.targets[0].hp=roundi(f_cr.targets[0].maximum*0.30)
	f_cr._step_boss_mechanics()
	ok(f_cr.boss_phase==3 and f_cr.hijack_active, "Phase 3 initiates Circuit Hijack")
	f_cr.apply_player_status("blight",3,400)
	f_cr.pressure=60
	var hp_surge_pre=f_cr.targets[0].hp
	f_cr.discharge()
	ok(not f_cr.hijack_active and f_cr.hijack_reversed and int(f_cr.player_statuses.get("blight",0))==0, "discharge triggers Reverse Surge and cleanses player debuffs")
	ok(hp_surge_pre-f_cr.targets[0].hp>=300, "Reverse Surge deals >=320 damage to Creator (got %d)"%(hp_surge_pre-f_cr.targets[0].hp))

	# 5. Endless Abyss scaling & alternating echo mode
	var f_e1=Fight.new(Circuit.FIRE,true,true,0,0,true,heretic_load,{},"heart_mimic")
	f_e1.enter({"zone":"endless","room":"H","depth":1,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":1})
	var f_e2=Fight.new(Circuit.FIRE,true,true,0,0,true,heretic_load,{},"heart_mimic")
	f_e2.enter({"zone":"endless","room":"H","depth":2,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":1})
	var f_e3=Fight.new(Circuit.FIRE,true,true,0,0,true,heretic_load,{},"heart_mimic")
	f_e3.enter({"zone":"endless","room":"H","depth":3,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":1})
	ok(f_e1.echo_mode=="bell" and f_e2.echo_mode=="furnace" and f_e3.echo_mode=="spire", "Endless rotates echo_mode bell->furnace->spire")
	ok(f_e3.targets[0].maximum>f_e2.targets[0].maximum and f_e2.targets[0].maximum>f_e1.targets[0].maximum, "Endless boss HP scales monotonically across depths")

	# 6. Balance simulation: Chamber boss & Endless depth 1 clearable with endgame FIRE & BROOD builds
	for build in [
		["FIRE",Circuit.FIRE,"heart_ichor",{"frame":"seed_ossmodula","dermal":"seed_sacred_porcelain","gland":"seed_ocular_node"},"heretic_lab"],
		["BROOD",Circuit.BROOD,"heart_mimic",{"frame":"seed_ossmodula","dermal":"seed_vent_spines","gland":"seed_leech_nest"},"bone_court"],
	]:
		var bload=_endgame_loadout(build[1],build[4])
		var fc=Fight.new(build[1],true,true,50 if build[1][0]==0 else 0,0,true,bload,build[3],build[2])
		fc.enter({"zone":"chamber","room":"H","depth":1,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":42})
		ok(_sim_fight(fc), "Creator boss clearable with %s (hp=%d clock=%d)"%[build[0],fc.hp,fc.clock])
		var fe=Fight.new(build[1],true,true,50 if build[1][0]==0 else 0,0,true,bload,build[3],build[2])
		fe.enter({"zone":"endless","room":"H","depth":1,"hp":100,"ward":0,"charge":0,"cool":[],"path":"","side":4,"seed":42})
		ok(_sim_fight(fe), "Endless depth 1 boss clearable with %s (hp=%d clock=%d)"%[build[0],fe.hp,fe.clock])

	# 7. Endless boss victory updates endless_best and awards scaled nutrition
	s3.data.reef={}
	s3.data.dive_zone="endless"
	var nut_before=int(s3.data.nutrition)
	var r_eb=Run.new(s3)
	r_eb.r.depth=3
	r_eb.start_room("H")
	var f_eb=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_eb.enter(r_eb.r)
	for ti in f_eb.targets.size():f_eb.targets[ti].hp=0
	f_eb.hp=90
	r_eb.settle(f_eb)
	ok(int(s3.data.endless_best)==3 and int(s3.data.nutrition)==nut_before+20, "Endless depth 3 win records endless_best=3 and awards +20 nutrition")

	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("D2_TESTS: passed=", passed, " failed=", fails)
	quit(1 if fails>0 else 0)
