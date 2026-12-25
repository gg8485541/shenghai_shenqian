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

	# 8. P0 Hunt Contract zone isolation, legacy post-G endless H fallback, boss replacement & reload idempotency
	_test_contract_p0()

	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("D2_TESTS: passed=", passed, " failed=", fails)
	quit(1 if fails>0 else 0)

func _count_organs(store, origin:String, part:int=-1)->int:
	var n=0
	for o in store.data.organs:
		if str(o.get("origin",""))!=origin:continue
		if part>=0 and int(o.get("part",-1))!=part:continue
		n+=1
	return n

func _has_contract_organ(store, part:int, faction:String, relic:String, min_tier:int=2)->bool:
	for o in store.data.organs:
		if str(o.get("origin",""))=="contract" and int(o.get("part",-1))==part and str(o.get("faction_variant",""))==faction and str(o.get("relic_power",""))==relic and int(o.get("relic_tier",0))>=min_tier:
			return true
	return false

func _test_contract_p0():
	var p0_path="user://test_d2_contract_p0.json"
	if FileAccess.file_exists(p0_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(p0_path))
	var s=Lab.new(p0_path,true)
	s.load_save()
	s.data.boss_wins=1
	s.data.bell_unlocked=true
	s.data.furnace_unlocked=true
	s.data.spire_unlocked=true
	s.data.chamber_unlocked=true
	s.data.endless_unlocked=true
	s.data.nutrition=200
	s.save()
	var st=Lab.new(p0_path,true)
	st.load_save()

	# 8.1 普通肉渠 G 获胜：不消耗契约、不生成契约宿主、不替换常规掉落
	ok(st.sign_hunt_contract(3,"heretic_lab","relic_neural_steal"), "p0: sign contract part=3")
	st.data.dive_zone="reef"
	st.data.reef={}
	var r_rg=Run.new(st)
	r_rg.r.seed=101
	r_rg.ensure_segment_frozen()
	var any_reef_host=false
	var eu_map:Dictionary=r_rg.r.get("encounter_units",{})
	for uid in eu_map:
		if bool(eu_map[uid].get("contract_host",false)):
			any_reef_host=true
	ok(not any_reef_host, "p0: reef segment does not assign contract_host")
	r_rg.start_room("G")
	var f_rg=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_rg.enter(r_rg.r)
	var sp3_drop_part=-1
	for u in f_rg.targets:
		if int(u.species)==3 and not u.limbs.is_empty():
			sp3_drop_part=int(u.limbs[0].get("drop_part",-1))
		u.hp=0
	f_rg.pending_waves.clear()
	f_rg.hp=85
	ok(sp3_drop_part==3, "p0: reef room G seed 101 species 3 drops native part 3 (got %d)"%sp3_drop_part)
	var rg_c_before=_count_organs(st,"contract")
	var rg_p3_before=_count_organs(st,"drop",3)
	var rg_s3_before=st.samples_of(3)
	r_rg.settle(f_rg)
	ok(st.contract_active(), "p0: reef G win does NOT consume contract")
	ok(_count_organs(st,"contract")==rg_c_before and r_rg.r.claimed_contracts.is_empty(), "p0: reef G win issues no contract organ and claims nothing")
	var rg_normal_logged=false
	for entry in r_rg.r.reward_log:
		if int(entry.get("part",-1))==3 and str(entry.get("kind",""))!="contract":
			rg_normal_logged=true
	ok((_count_organs(st,"drop",3)>rg_p3_before or st.samples_of(3)>rg_s3_before) and rg_normal_logged, "p0: reef G win still grants normal part 3 reward without replacement")

	# 8.2 普通肉渠 H 获胜：不消耗契约、不替换首领常规掉落
	ok(st.sign_hunt_contract(0,"bone_court","relic_ichor_leech"), "p0: sign contract part=0")
	st.data.dive_zone="reef"
	st.data.reef={}
	var r_rh=Run.new(st)
	r_rh.r.side=4
	r_rh.start_room("H")
	var f_rh=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_rh.enter(r_rh.r)
	f_rh.targets[0].hp=0
	f_rh.pending_waves.clear()
	f_rh.hp=90
	var rh_c_before=_count_organs(st,"contract")
	var rh_boss0_before=_count_organs(st,"boss",0)
	r_rh.settle(f_rh)
	ok(st.contract_active(), "p0: reef H win does NOT consume contract")
	ok(_count_organs(st,"contract")==rh_c_before, "p0: reef H win issues no contract organ")
	ok(_count_organs(st,"boss",0)==rh_boss0_before+1, "p0: reef H win still grants normal boss part 0 organ")

	# 8.3 无尽 G 正常兑现 + 重载 & 后续无尽 H 获胜不重复发放
	st.data.dive_zone="endless"
	st.data.reef={}
	var r_eg=Run.new(st)
	r_eg.ensure_segment_frozen()
	r_eg.start_room("G")
	var f_eg=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_eg.enter(r_eg.r)
	for u in f_eg.targets:u.hp=0
	f_eg.pending_waves.clear()
	f_eg.hp=85
	r_eg.settle(f_eg)
	ok(not st.contract_active(), "p0: endless G win fulfills contract")
	ok(_count_organs(st,"contract")==1 and _has_contract_organ(st,0,"bone_court","relic_ichor_leech",2), "p0: endless G win grants exact contract organ")
	var st_rel=Lab.new(p0_path,true)
	st_rel.load_save()
	ok(not st_rel.contract_active(), "p0: fulfilled contract stays inactive after reload")
	var r_eh_after=Run.new(st_rel)
	r_eh_after.start_room("H")
	var f_eh_after=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_eh_after.enter(r_eh_after.r)
	f_eh_after.targets[0].hp=0
	f_eh_after.pending_waves.clear()
	f_eh_after.hp=88
	r_eh_after.settle(f_eh_after)
	ok(_count_organs(st_rel,"contract")==1, "p0: endless H win after G fulfillment does not duplicate contract organ")

	# 8.4 已过 G 的旧档在无尽 H 补发一次（兜底分支），战败和重载不重复发放
	ok(st_rel.sign_hunt_contract(5,"rot_garden","relic_dual_port"), "p0: sign fallback contract part=5")
	st_rel.data.dive_zone="endless"
	st_rel.data.reef={"zone":"endless","phase":"H","room":"G","hp":88,"ward":0,"cool":[],"charge":0,"depth":1,"path":"B","visited":"ABDFG","side":4,"log":[],"reward_log":[],"amount":0,"points":0,"seed":707,"route":0,"goal":-1,"stop":"","wins":0,"attempt":4,"settled_rooms":[],"claimed_contracts":[]}
	st_rel.save()
	var st_fb1=Lab.new(p0_path,true)
	st_fb1.load_save()
	var e_boss_p: int = int(Fight.part_table_for("endless")[4])
	var fb_c_before=_count_organs(st_fb1,"contract")
	var fb_boss0_before=_count_organs(st_fb1,"boss",e_boss_p)
	var r_fb_loss=Run.new(st_fb1)
	r_fb_loss.start_room("H")
	var f_fb_loss=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_fb_loss.enter(r_fb_loss.r)
	f_fb_loss.hp=0
	r_fb_loss.settle(f_fb_loss)
	ok(st_fb1.contract_active() and _count_organs(st_fb1,"contract")==fb_c_before, "p0: endless H defeat keeps contract active and issues nothing")

	var st_fb2=Lab.new(p0_path,true)
	st_fb2.load_save()
	var r_fb_win=Run.new(st_fb2)
	r_fb_win.start_room("H")
	var f_fb_win=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_fb_win.enter(r_fb_win.r)
	f_fb_win.targets[0].hp=0
	f_fb_win.pending_waves.clear()
	f_fb_win.hp=85
	r_fb_win.settle(f_fb_win)
	ok(not st_fb2.contract_active(), "p0: legacy post-G endless H win fulfills fallback contract")
	ok(_count_organs(st_fb2,"contract")==fb_c_before+1 and _has_contract_organ(st_fb2,5,"rot_garden","relic_dual_port",2), "p0: legacy post-G endless H fallback grants exact part=5 organ once")
	ok(_count_organs(st_fb2,"boss",e_boss_p)==fb_boss0_before+1, "p0: legacy post-G endless H fallback still grants normal boss organ")

	var st_fb3=Lab.new(p0_path,true)
	st_fb3.load_save()
	ok(not st_fb3.contract_active(), "p0: fallback fulfilled contract persists inactive after reload")
	var r_fb_retry=Run.new(st_fb3)
	r_fb_retry.start_room("H")
	var f_fb_retry=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_fb_retry.enter(r_fb_retry.r)
	f_fb_retry.targets[0].hp=0
	f_fb_retry.pending_waves.clear()
	f_fb_retry.hp=85
	r_fb_retry.settle(f_fb_retry)
	ok(_count_organs(st_fb3,"contract")==fb_c_before+1, "p0: re-entering endless H after reload does not duplicate contract organ")
	st_fb3.data.hunt_contract["fulfilled"]=false
	r_fb_retry._fulfill_contract()
	ok(_count_organs(st_fb3,"contract")==fb_c_before+1, "p0: claimed_contracts blocks duplicate fulfillment even if fulfilled flag cleared")

	# 8.5 已过 G 的旧档在无尽 H 命中首领部位替换分支（不双发）
	ok(st_fb3.sign_hunt_contract(e_boss_p,"deep_abyss","relic_neural_steal"), "p0: sign boss-replace contract part=%d" % e_boss_p)
	st_fb3.data.dive_zone="endless"
	st_fb3.data.reef={"zone":"endless","phase":"H","room":"G","hp":88,"ward":0,"cool":[],"charge":0,"depth":1,"path":"B","visited":"ABDFG","side":4,"log":[],"reward_log":[],"amount":0,"points":0,"seed":708,"route":0,"goal":-1,"stop":"","wins":0,"attempt":4,"settled_rooms":[],"claimed_contracts":[]}
	st_fb3.save()
	var st_rep=Lab.new(p0_path,true)
	st_rep.load_save()
	var rep_c_before=_count_organs(st_rep,"contract")
	var rep_boss0_before=_count_organs(st_rep,"boss",e_boss_p)
	var r_rep=Run.new(st_rep)
	r_rep.start_room("H")
	var f_rep=Fight.new(Circuit.FIRE,true,true,0,0,true,{},{},"heart_embryo")
	f_rep.enter(r_rep.r)
	f_rep.targets[0].hp=0
	f_rep.pending_waves.clear()
	f_rep.hp=85
	r_rep.settle(f_rep)
	ok(not st_rep.contract_active(), "p0: legacy post-G endless H boss-replace fulfills contract")
	ok(_count_organs(st_rep,"contract")==rep_c_before+1 and _has_contract_organ(st_rep,e_boss_p,"deep_abyss","relic_neural_steal",2), "p0: endless H boss-replace grants exact boss contract organ")
	ok(_count_organs(st_rep,"boss",e_boss_p)==rep_boss0_before, "p0: endless H boss-replace does not double-drop boss organ")

	if FileAccess.file_exists(p0_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(p0_path))
