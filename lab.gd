extends "res://arena.gd"
# 阶段 B · 血肉锻炉 / 手术台：仓库、试装、蜕变、追猎与克隆、活性槽与本能、杂交靶场样品。
const LabStore=preload("res://lab_data.gd")
const TABS=[["bag","仓库 · 试装"],["grow","蜕变"],["hunt","追猎 · 克隆"],["active","活性槽 · 本能"],["hybrid","杂交样品"],["forge","工坊 · 合成"]]
var lab=LabStore.new(LabStore.SAVE,lab_persist())
const ArmWeapons=preload("res://arm_weapons.gd")
var weapon_slot:=0
var weapon_family:=0
var weapon_evolving:=false
const WeaponEvolution=ArmWeapons.Evolution
const ReportUI=preload("res://battle_report.gd")
var review_open:=false
var tab="bag"
var preview_skeleton:=""
var pick=-1
var notice=""
const Diver=preload("res://diver.gd")
const Circuit=preload("res://circuit.gd")
const BenchCompare=preload("res://bench_compare.gd")
const OrganGen=preload("res://organ_gen.gd")
const OrganDraw=preload("res://organ_draw.gd")
const AberrationDraw=preload("res://aberration_draw.gd")
const AberrationRig=preload("res://aberration_rig.gd")
const UiChrome=preload("res://ui_chrome.gd")
var diver=Diver.new()
var hero_rig:Node2D=null
var tank_rigs:={}
var try_aberration:=0
var fitting_only=false
var trial=[]
var shown_parts=[]
var before_trial="bag"
var overwrite=-1
var culture_recipe="drill_stomach"
var culture_preview_idx=0
var culture_ph_id=""
var culture_ph_strength="subtle"
var culture_umbilical=""
var culture_fluid=0
var fit_slot_pages=[0,0,0,0,0,0]
var try_skeleton=""
var wall_samples=[]
var wall_mono=false
var try_lineage="flesh"
var try_body="diver"
var contract_part=0
var contract_faction="bone_court"
var contract_relic="relic_ichor_leech"
var try_head="helmet"
var try_grafted=false
var try_seeds={"frame":"","dermal":"","gland":""}
var hub_x=1380.0
var hub_target_x=1380.0
var hub_facing=1
var hub_walk_phase=0.0
var hub_step_phase=0.0
var hub_cam_x=580.0
var hub_moving=false
var hub_stride=0.0
var gallery_focus=-1
var gallery_inspect_idx=-1
var gallery_view_snapshot=true
var gallery_photo_mode=false
var gallery_renaming=false
var gallery_rename_buf=""
var gallery_confirm_remove=-1
var gallery_name_roll_idx=0
const WORK_NAME_PRESETS=["逆钻者","苔冠圣像","百足育母","破钟之手","烛火","开门人","炉边守卫","深渊织骸","白瓷圣躯","沸血潜骸"]
var seed_view="seeds"
var seed_page=0
var fview="bp"
var forge_page=0
var forge_cat="blood_crystal"
var forge_picks:Array=[]
var hunt_zone="reef"
var hunt_page=0
var map_inspect_zone=""
var map_view: String = "overview"
var map_codex_page: int = 0
var bench_slot=0
var bench_weapon:=false
var bench_scenario="boss"
var bench_duration=12
var bench_result={}
var link_src=5
var link_dst=0
var link_kind="haste"
var bag_slot_filter: int = -1
var bag_rarity_filter: String = ""
var bag_state_filter: String = "all"
var bag_sort: String = "default"
const HUB_WIDTH=3600.0
const HUB_ZONES=[
	{"id":"gallery","x":480.0,"name":"六席玻璃展馆","sub":"6 座透明培养舱 · 实时检视并切换已收藏身体","action":"tab_gallery"},
	{"id":"bench","x":1380.0,"name":"手术与基因改造台","sub":"装卸 6 槽器官 · 蜕变分支 · 植入基因种子","action":"tab_bag"},
	{"id":"culture","x":2280.0,"name":"活体培养与克隆室","sub":"杂交培养舱 · 脐带塑形 · 追猎定向克隆","action":"tab_culture"},
	{"id":"shaft","x":3140.0,"name":"深潜升降井","sub":"前往泄压肉渠 / 骨钟工坊 / 破拆试炼","action":"circuit"},
]
const FIT_OPTIONS=[[0,1,-1],[2,3,-1],[4,5,-1],[6,-1],[7,-1],[8,9,-1]]

func _ready():
	setup_stage(false)
	serif.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun"])
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate=load_plate("rig/workbench")
	atlas=load_plate("lab/specimens")
	fitting_only=get_tree().get_meta("fitting_only",false)
	get_tree().remove_meta("fitting_only")
	if fitting_only:
		lab=LabStore.new(LabStore.SAVE,false)
		tab="try"
		trial=lab.preset_parts()
		return
	lab.load_save()
	lab.settle_pending()
	if not lab.data.reef.is_empty():
		get_tree().call_deferred("change_scene_to_file","res://reef.tscn")
		return
	if get_tree().get_meta("reef_back",false):
		get_tree().remove_meta("reef_back")
		tab="hybrid"
	elif lab.persistent:
		tab="hub"
	if lab.data.report.size()>0:notice="\n".join(lab.data.report)
	if not lab.data.organs.is_empty():
		pick=int(lab.data.organs.back().uid)
		page=page_count()-1
	sound.muted=not lab_persist()
	_set_bgm_pause_duck(false)
	_play_bgm("lab",0.9,-8.0)
	queue_redraw()

func _process(delta):
	mouse=get_global_mouse_position()
	if review_open:
		queue_redraw()
		return
	time+=delta
	if tab=="hub":
		var dir=0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):dir-=1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):dir+=1.0
		if absf(dir)>0.1:
			hub_facing=1 if dir>0 else -1
			hub_x=clampf(hub_x+dir*350.0*delta,120.0,HUB_WIDTH-120.0)
			hub_target_x=hub_x
			hub_moving=true
		elif absf(hub_target_x-hub_x)>6.0:
			var step_dir=1.0 if hub_target_x>hub_x else -1.0
			hub_facing=int(step_dir)
			var move=minf(absf(hub_target_x-hub_x),350.0*delta)
			hub_x+=step_dir*move
			hub_moving=true
		else:
			hub_moving=false
		hub_stride=move_toward(hub_stride,1.0 if hub_moving else 0.0,delta*7.5)
		if hub_stride>0:
			hub_walk_phase+=delta*9.5
			if hub_moving and hub_walk_phase-hub_step_phase>=PI:
				hub_step_phase=hub_walk_phase
				sound.play("footstep",-16.0,randf_range(0.88,1.12),0.0,0)
		else:
			hub_step_phase=hub_walk_phase
		hub_cam_x=lerpf(hub_cam_x,clampf(hub_x-800.0,0.0,HUB_WIDTH-1600.0),1.0-exp(-delta*7.5))
	queue_redraw()

func selected() -> Dictionary:
	return lab.organ(pick)

func _play_action_sfx(code:String, ok:bool=true):
	if not ok:
		sound.play("ui_deny",-10.0)
		return
	if code in ["done","home"]:
		sound.play("ui_back",-12.0)
	elif code in ["dive","boss","circuit"] or code.begins_with("trial"):
		sound.play("dive_descend",-6.0,1.0,0.0,2)
	elif code=="equip" or code.begins_with("seed_") or code.begins_with("fitseed_") or code.begins_with("heart_") or code.begins_with("skel_"):
		sound.play("lab_equip",-8.0)
	elif code.begins_with("unequip"):
		sound.play("lab_unequip",-8.5)
	elif code=="weapon_upgrade" or code.begins_with("wevolve_") or code.begins_with("up") or code.begins_with("branch") or code.begins_with("abtier_") or code.begins_with("gift_"):
		sound.play("lab_upgrade",-7.5)
	elif code.begins_with("craft_bp_") or code.begins_with("recraft_") or code in ["forge_do_purify","forge_do_chaos","forge_reroll","forge_reroll_accept"] or code.begins_with("forge_faction_") or code.begins_with("clone"):
		sound.play("lab_craft",-7.0)
	elif code in ["cstart","put","take"] or code.begins_with("cab_") or code.begins_with("solid"):
		sound.play("lab_culture",-8.0)
	elif code.begins_with("savework") or code.begins_with("wear"):
		sound.play("lab_collect",-8.0)
	else:
		sound.play("click",-12.0)

func _is_fail_msg(msg:String) -> bool:
	if msg=="":return false
	for tok in ["不足","无法","未解锁","已满","保护","至少","不能","请先","失败","没有","需先"]:
		if tok in msg:return true
	return false

func displayed_skeleton()->String:
	if tab=="try" and try_skeleton!="":
		return try_skeleton
	return preview_skeleton if preview_skeleton!="" else lab.current_skeleton()

func run_action(code):
	if code=="guide_next":code=_next_step()[1]
	if code=="review" and ReportUI.valid(lab.data.get("last_review")):
		review_open=true
		buttons.clear()
		queue_redraw()
		return
	if preview_skeleton!="" and not code.begins_with("skel_"):
		if code.begins_with("savework"):
			notice="试穿体架不能收藏，请先切回已解锁体架"
			queue_redraw()
			return
		preview_skeleton=""
	if lab.save_error!="" and (code in ["home","boss","dive","circuit"] or code.begins_with("trial")):
		if not lab.save():
			notice=lab.save_error
			queue_redraw()
			return
	if fitting_only and not code.begins_with("fit_"):
		if code in ["done","home"]:
			_play_action_sfx(code,true)
			command("home")
		return
	var action_ok:=true
	if not code.begins_with("savework"):overwrite=-1
	if not code.begins_with("gdel"):gallery_confirm_remove=-1
	if code.begins_with("savework"):
		var j=int(code.substr(8))
		var existing=lab.data.gallery[j] if j>=0 and j<lab.data.gallery.size() else null
		if existing is Dictionary and bool(existing.get("locked",false)):
			notice="该席位已锁定，无法覆盖；请先解锁或另选空席"
			action_ok=false
		elif lab.work_label(j)!="" and overwrite!=j:
			overwrite=j
			notice="再次点击确认覆盖该席"
			sound.play("click",-12.0)
			queue_redraw()
			return
		else:
			if lab.collect_work(j):
				overwrite=-1
				notice="已收藏当前身体（%s）"%lab.work_name(j)
			else:
				overwrite=-1
				action_ok=false
	elif code.begins_with("weargo"):
		var idx=int(code.substr(6))
		if lab.wear_work(idx):
			run_action("circuit")
			return
		action_ok=false
	elif code.begins_with("wear"):
		if lab.wear_work(int(code.substr(4))):notice="已载入收藏配装"
		else:action_ok=false
	elif code.begins_with("ginspect_close"):
		gallery_inspect_idx=-1
		gallery_photo_mode=false
		gallery_renaming=false
		gallery_confirm_remove=-1
	elif code=="ginspect_prev" or code=="ginspect_next":
		var step:int=-1 if code=="ginspect_prev" else 1
		var start_i:int=gallery_inspect_idx if gallery_inspect_idx>=0 else 0
		for off in range(1,7):
			var cand:int=posmod(start_i+step*off,6)
			if cand<lab.data.gallery.size() and lab.data.gallery[cand]!=null:
				gallery_inspect_idx=cand
				gallery_focus=cand
				gallery_renaming=false
				gallery_confirm_remove=-1
				break
	elif code.begins_with("ginspect"):
		var idx=int(code.substr(8))
		if idx>=0 and idx<lab.data.gallery.size() and lab.data.gallery[idx]!=null:
			gallery_inspect_idx=idx
			gallery_focus=idx
			gallery_photo_mode=false
			gallery_renaming=false
			gallery_confirm_remove=-1
	elif code.begins_with("grepair_slot_"):
		var parts_s=code.substr(13).split("_")
		if parts_s.size()==3:
			var gidx=int(parts_s[0])
			var gslot=int(parts_s[1])
			var ruid:int=-1 if parts_s[2]=="empty" else int(parts_s[2])
			action_ok=lab.repair_work_slot(gidx,gslot,ruid)
			notice=lab.message
	elif code.begins_with("grepair_hunt_"):
		var hpart=int(code.substr(13))
		lab.mark_hunt(hpart)
		notice=lab.message
	elif code.begins_with("grepair_auto_"):
		var gidx=int(code.substr(13))
		var plan=lab.preview_work_repair(gidx)
		action_ok=lab.apply_work_repair_plan(gidx,plan)
		notice=lab.message
	elif code.begins_with("grepair"):
		var idx=int(code.substr(7))
		if idx>=0 and idx<lab.data.gallery.size() and lab.data.gallery[idx]!=null:
			gallery_inspect_idx=idx
			gallery_focus=idx
			gallery_view_snapshot=false
			gallery_photo_mode=false
			gallery_renaming=false
	elif code=="gview_snap":
		gallery_view_snapshot=true
	elif code=="gview_live":
		gallery_view_snapshot=false
	elif code=="gphoto_toggle":
		gallery_photo_mode=not gallery_photo_mode
	elif code=="grename_start":
		if gallery_inspect_idx>=0:
			gallery_renaming=true
			gallery_rename_buf=lab.work_name(gallery_inspect_idx)
			notice="请输入新名称（最多 14 字），Enter 确认 / Esc 取消"
	elif code=="grename_commit":
		if gallery_inspect_idx>=0:
			action_ok=lab.rename_work(gallery_inspect_idx,gallery_rename_buf)
			if action_ok:gallery_renaming=false
			notice=lab.message
	elif code=="grename_cancel":
		gallery_renaming=false
		notice="已取消改名"
	elif code=="grename_roll":
		if gallery_inspect_idx>=0:
			var cur_n=lab.work_name(gallery_inspect_idx)
			var next_n=WORK_NAME_PRESETS[gallery_name_roll_idx%WORK_NAME_PRESETS.size()]
			gallery_name_roll_idx+=1
			if next_n==cur_n:
				next_n=WORK_NAME_PRESETS[gallery_name_roll_idx%WORK_NAME_PRESETS.size()]
				gallery_name_roll_idx+=1
			action_ok=lab.rename_work(gallery_inspect_idx,next_n)
			notice=lab.message
	elif code.begins_with("glock"):
		var idx=int(code.substr(5))
		action_ok=lab.toggle_work_lock(idx)
		notice=lab.message
	elif code.begins_with("gmove_l_") or code.begins_with("gmove_r_"):
		var delta_m:int=-1 if code.begins_with("gmove_l_") else 1
		var idx=int(code.substr(8))
		var moved:int=lab.move_work(idx,delta_m)
		if moved>=0:
			if gallery_focus==idx:gallery_focus=moved
			if gallery_inspect_idx==idx:gallery_inspect_idx=moved
			notice=lab.message
		else:
			action_ok=false
	elif code.begins_with("gdel"):
		var idx=int(code.substr(4))
		var body=lab.data.gallery[idx] if idx>=0 and idx<lab.data.gallery.size() else null
		if body is Dictionary and bool(body.get("locked",false)):
			notice="该席位已锁定，请先解锁再移出"
			action_ok=false
		elif gallery_confirm_remove!=idx:
			gallery_confirm_remove=idx
			notice="再次点击确认移出第 %d 席（仓库器官与培养进度均保留）"%(idx+1)
			sound.play("click",-12.0)
			queue_redraw()
			return
		else:
			action_ok=lab.remove_work(idx)
			gallery_confirm_remove=-1
			if action_ok and gallery_inspect_idx==idx:
				gallery_inspect_idx=-1
				gallery_photo_mode=false
				gallery_renaming=false
			notice=lab.message
	elif code.begins_with("gpick"):
		gallery_focus=int(code.substr(5))
	elif code.begins_with("hubgo_") or code.begins_with("sign_"):
		var target_id=code.get_slice("_",1)
		for z in HUB_ZONES:
			if z.id==target_id:
				hub_x=float(z.x)
				hub_target_x=hub_x
				hub_cam_x=clampf(hub_x-800.0,0.0,HUB_WIDTH-1600.0)
				run_action(str(z.action))
				return
	elif code.begins_with("fitseed_"):
		var sid=code.substr(8)
		if LabStore.GENE_SEEDS.has(sid):
			var sk=str(LabStore.GENE_SEEDS[sid].slot)
			try_seeds[sk]="" if str(try_seeds.get(sk,""))==sid else sid
	elif code.begins_with("seed_"):
		lab.equip_gene_seed(code.substr(5))
	elif code.begins_with("abtier_"):
		lab.set_aberration_tier(int(code.substr(7)))
		notice=lab.message
	elif code.begins_with("fitab_"):
		try_aberration=clampi(int(code.substr(6)),0,3)
	elif code.begins_with("heart_"):
		lab.equip_heart(code)
	elif code.begins_with("press_"):
		var p:int=int(str(code).substr(6))
		if not lab.set_dive_pressure(p):action_ok=false
		notice=lab.message
	elif code=="toggle_boss_blind":
		var tz_b:String=map_inspect_zone if map_inspect_zone!="" else str(lab.data.get("dive_zone","reef"))
		if not lab.set_boss_blind_mode(tz_b,not lab.boss_blind_enabled(tz_b)):action_ok=false
		notice=lab.message
	elif code.begins_with("craft_bp_"):
		var bpid:int=int(str(code).substr(9))
		if lab.craft_blueprint(bpid)>=0:
			pick=int(lab.data.organs.back().uid)
		else:
			action_ok=false
		notice=lab.message
	elif code.begins_with("skel_"):
		var sk:String=str(code).substr(5)
		preview_skeleton=""
		if not lab.skeleton_unlocked(sk) and lab.skeleton_preview_allowed(sk):
			preview_skeleton=sk
			lab.message="虫兽试穿 · 首通肉渠后可保存，离开预览恢复原体架"
		else:
			action_ok=lab.switch_skeleton(sk)
		notice=lab.message
	elif code=="sview_seeds":
		seed_view="seeds"
		seed_page=0
	elif code=="sview_hearts":
		seed_view="hearts"
		seed_page=0
	elif code=="spage_toggle":
		seed_page=(seed_page+1)%(2 if seed_view=="hearts" else 3)
	elif code.begins_with("trial"):
		get_tree().set_meta("reef_demo",int(code.substr(5)))
		get_tree().change_scene_to_file("res://reef.tscn")
	elif code=="try":
		before_trial=tab
		trial=lab.preset_parts()
		fit_slot_pages=[0,0,0,0,0,0]
		try_skeleton=""
		tab="try"
	elif code=="done":
		tab=before_trial
		trial.clear()
		try_skeleton=""
	elif code=="fit_fire":trial=Circuit.FIRE.duplicate()
	elif code=="fit_blood":trial=Circuit.BROOD.duplicate()
	elif code=="fit_reset":
		trial=lab.preset_parts()
		try_seeds={"frame":"","dermal":"","gland":""}
		try_aberration=0
		try_skeleton=""
		fit_slot_pages=[0,0,0,0,0,0]
	elif code.begins_with("fit_skel_"):
		var sk_t=code.substr(9)
		if sk_t in LabStore.Registry.SKELETONS:
			try_skeleton=sk_t
	elif code.begins_with("fit_sprev_") or code.begins_with("fit_snext_"):
		var s_idx=int(code.substr(10))
		if s_idx>=0 and s_idx<6:
			var pool=lab.fitting_parts_for_slot(s_idx,FIT_OPTIONS[s_idx],fitting_only)
			var total_p=maxi(1,ceili(float(pool.size())/3.0))
			var step_p=-1 if code.begins_with("fit_sprev_") else 1
			fit_slot_pages[s_idx]=posmod(int(fit_slot_pages[s_idx])+step_p,total_p)
	elif code.begins_with("fitlin_"):
		try_lineage=code.substr(7)
	elif code.begins_with("fitbody_"):
		try_body=code.substr(8)
	elif code.begins_with("fithead_"):
		try_head=code.substr(8)
	elif code=="fitgraft":
		try_grafted=not try_grafted
	elif code.begins_with("fit_") and tab=="try":
		var slot=int(code.get_slice("_",1))
		trial[slot]=int(code.get_slice("_",2))
	elif code=="prev" or code=="next":
		var list:=filtered_bag_organs()
		page=clampi(page+(1 if code=="next" else -1),0,page_count()-1)
		if not list.is_empty():
			pick=int(list[mini(page*PER_PAGE,list.size()-1)].uid)
	elif code=="tab_map":
		map_inspect_zone=str(lab.data.get("dive_zone","reef"))
		map_view="overview"
		map_codex_page=0
		tab="map"
	elif code=="tab_weapons":
		var returning:bool=tab=="bench" and bench_weapon
		tab="weapons"
		weapon_evolving=returning and weapon_evolving
		var bag_item:=selected()
		var arm:=LabStore.part_slot(int(bag_item.get("part",-1))) if not bag_item.is_empty() else -1
		if returning:arm=bench_slot
		var slots:=_weapon_slots()
		weapon_slot=arm if arm in slots else (slots[0] if not slots.is_empty() else 0)
		_show_equipped_family()
	elif code=="weapon_evolve" and tab=="weapons":
		weapon_evolving=not weapon_evolving and lab.weapon_at(weapon_slot)!=""
		notice=""
	elif code.begins_with("wevolve_") and tab=="weapons" and weapon_evolving:
		var args:Array=code.split("_")
		if args.size()==3:action_ok=lab.choose_weapon_evolution(lab.weapon_at(weapon_slot),int(args[1]),args[2])
	elif code.begins_with("wfamily_") and tab=="weapons":
		weapon_family=clampi(int(code.substr(8)),0,ArmWeapons.FAMILIES.size()-1)
	elif code.begins_with("wslot_"):
		weapon_slot=int(code.substr(6))
		_show_equipped_family()
	elif code=="weapon_upgrade" and tab=="weapons":
		action_ok=lab.upgrade_weapon(lab.weapon_at(weapon_slot))
	elif code=="weapon_promote" and tab=="weapons":
		action_ok=lab.promote_weapon(lab.weapon_at(weapon_slot))
	elif code=="arm_visual" and tab=="weapons":
		action_ok=lab.toggle_arm_visual(weapon_slot)
		notice=lab.message
	elif code.begins_with("wset_"):
		if lab.set_weapon(weapon_slot,code.substr(5)):_show_equipped_family()
		notice=lab.message
	elif code=="tab_bench":
		var sel_b:=selected()
		bench_weapon=tab=="weapons"
		if bench_weapon:
			bench_slot=weapon_slot
		elif not sel_b.is_empty():
			bench_slot=LabStore.part_slot(int(sel_b.part))
		tab="bench"
		_refresh_bench()
	elif code.begins_with("mzone_"):
		var mz:String=str(code.substr(6))
		map_inspect_zone=mz
		map_codex_page=0
		if mz=="endless":
			map_view="overview"
		if lab.zone_unlocked(mz):
			lab.set_dive_zone(mz)
			notice="已选择下潜区域："+_zone_title(mz)
		else:
			notice="该区域尚未解锁，可先查看解锁条件与产物图鉴"
	elif code=="map_toggle_codex":
		if map_inspect_zone!="endless":
			map_view="codex" if map_view!="codex" else "overview"
			map_codex_page=0
	elif code=="map_codex_prev":
		map_codex_page=maxi(0,map_codex_page-1)
	elif code=="map_codex_next":
		map_codex_page+=1
	elif code=="map_fix_zone":
		var mm:Dictionary=lab.hunt_zone_mismatch(map_inspect_zone)
		if bool(mm.get("mismatch",false)) and bool(mm.get("can_switch",false)):
			var tz:String=str(mm.target_zone)
			lab.set_dive_zone(tz)
			map_inspect_zone=tz
			map_view="overview"
			notice="已切回追猎目标所在章节："+str(mm.target_zone_name)
	elif code.begins_with("goto_src_"):
		var gpid:int=int(code.substr(9))
		var res_j:Dictionary=lab.jump_to_part_source(gpid)
		notice=lab.message
		if bool(res_j.get("ok",false)):
			var mode_j:String=str(res_j.get("mode",""))
			if mode_j=="forge":
				tab="forge"
				fview="bp"
			elif mode_j=="culture":
				tab="culture"
			else:
				map_inspect_zone=str(res_j.get("zone",lab.data.get("dive_zone","reef")))
				map_view="overview"
				tab="map"
		else:
			action_ok=false
	elif code.begins_with("goto_cat_"):
		var gcid:String=str(code.substr(9))
		var res_c:Dictionary=lab.jump_to_catalyst_source(gcid)
		notice=lab.message
		if bool(res_c.get("ok",false)):
			map_inspect_zone=str(res_c.get("zone",lab.data.get("dive_zone","reef")))
			map_view="overview"
			tab="map"
		else:
			action_ok=false
	elif code.begins_with("bslot_"):
		bench_slot=clampi(int(code.substr(6)),0,5)
		_refresh_bench()
	elif code.begins_with("bscen_"):
		bench_scenario=code.substr(6)
		_refresh_bench()
	elif code.begins_with("bdur_"):
		bench_duration=45 if int(code.substr(5))>=45 else 12
		_refresh_bench()
	elif code=="brun":
		_refresh_bench()
		notice="已完成 %d 秒只读同装对照"%bench_duration
	elif code.begins_with("tab_"):
		var next_tab=code.substr(4)
		if tab=="forge" and next_tab!="forge":forge_picks.clear()
		if tab=="gallery" and next_tab!="gallery":
			gallery_inspect_idx=-1
			gallery_photo_mode=false
			gallery_renaming=false
			gallery_confirm_remove=-1
		if next_tab=="try":
			if trial.is_empty():trial=lab.preset_parts()
		else:
			trial.clear()
		tab=next_tab
		if tab=="wall" and wall_samples.is_empty():
			rebuild_wall()
	elif code.begins_with("crec_"):
		culture_recipe=code.substr(5)
		culture_preview_idx=0
	elif code.begins_with("cpre_"):
		culture_preview_idx=int(code.substr(5))%3
	elif code.begins_with("cph_"):
		var tag=code.substr(4)
		if tag=="none":
			culture_ph_id=""
		else:
			var sp=tag.split(":")
			culture_ph_id=sp[0]
			culture_ph_strength=sp[1] if sp.size()>1 else "subtle"
	elif code.begins_with("cumb_"):
		var tag=code.substr(5)
		culture_umbilical="" if tag=="none" else tag
	elif code.begins_with("cfluid_"):
		culture_fluid=clampi(int(code.substr(7)),0,2)
	elif code=="carrier":
		if lab.cycle_embryo():
			var embryo:=lab.selected_embryo()
			var empty_ward:=20 if lab.combat_effects().get(4,{}).get("branch","")=="shell_thick_ward" else 14
			notice="背囊空舱 · 每波 %d 基础护膜"%empty_ward if embryo.is_empty() else "背负"+str(OrganGen.recipe(embryo.recipe_id).name)+" · 基础进度 ×3，每波 8 护膜"
	elif code=="cstart":
		var ph=null if culture_ph_id=="" else {"id":culture_ph_id,"strength":culture_ph_strength}
		var started_p=lab.start_culture(culture_recipe,ph,culture_umbilical,-1,"",culture_fluid)
		if not started_p.is_empty():
			culture_fluid=0
		else:
			action_ok=false
	elif code.begins_with("cab_"):
		var parts=code.substr(4).split(":")
		if parts.size()==2:
			var uid=lab.resolve_aberrant_culture(parts[0],parts[1]=="1")
			if uid>=0:
				_bag_focus_uid(uid,true)
			else:
				action_ok=false
	elif code=="wall_reroll":
		rebuild_wall()
	elif code=="wall_mono":
		wall_mono=not wall_mono
	elif code.begins_with("pick"):
		pick=int(code.substr(4))
	elif code.begins_with("preset"):
		if tab=="try":
			tab=before_trial
			trial.clear()
		if lab.select_preset(int(code.substr(6))):
			notice="已切换至"+lab.data.presets[int(lab.data.active_preset)].name
		else:
			action_ok=false
	elif code=="toggle_lock":
		var item:=selected()
		if not item.is_empty():
			var locked:=not bool(item.get("locked",false))
			if lab.set_organ_lock(pick,locked):
				forge_picks.erase(pick)
				notice="已锁定，不能作为合成或分解材料" if locked else "已解除手动锁定，唯一件、使用中与带稀有本能的器官仍受保护"
			else:
				action_ok=false
	elif code=="equip":
		if pick>=0 and not lab.equip(pick):action_ok=false
	elif code.begins_with("unequip"):
		if lab.unequip(int(code.substr(7))):
			notice="已卸下"+LabStore.SLOTS[int(code.substr(7))]+"器官"
		else:
			action_ok=false
	elif code.begins_with("gift_"):
		if not lab.claim_gift(code.substr(5)):action_ok=false
	elif code.begins_with("up"):
		if not lab.upgrade(int(code.substr(2))):action_ok=false
	elif code.begins_with("branch8_"):
		if lab.choose_branch(pick,code.substr(8),8):notice="已更新 +8 终极分支"
		else:action_ok=false
	elif code.begins_with("branch5_"):
		if lab.choose_branch(pick,code.substr(8),5):notice="已更新 +5 分支"
		else:action_ok=false
	elif code.begins_with("branch_"):
		if lab.choose_branch(pick,code.substr(7),3):notice="已更新 +3 分支"
		else:action_ok=false
	elif code.begins_with("recraft_"):
		var rpid:int=int(code.substr(8))
		if lab.recraft_research(rpid)>=0:
			_bag_focus_uid(int(lab.data.organs.back().uid),true)
		else:
			action_ok=false
		notice=lab.message
	elif code.begins_with("fview_"):
		fview=code.substr(6)
		forge_page=0
		forge_picks.clear()
	elif code=="fp_prev":
		forge_page=maxi(0,forge_page-1)
	elif code=="fp_next":
		forge_page+=1
	elif code.begins_with("forge_cat_"):
		forge_cat=code.substr(10)
	elif code.begins_with("forge_pick_"):
		var fuid:int=int(code.substr(11))
		if fuid in forge_picks:
			forge_picks.erase(fuid)
		elif forge_picks.size()<3:
			forge_picks.append(fuid)
	elif code=="forge_reroll":
		if lab.start_trait_reroll(pick,forge_cat).is_empty():action_ok=false
		notice=lab.message
	elif code=="forge_reroll_keep":
		if not lab.resolve_trait_reroll(false):action_ok=false
		notice=lab.message
	elif code=="forge_reroll_accept":
		if not lab.resolve_trait_reroll(true):action_ok=false
		notice=lab.message
	elif code.begins_with("forge_faction_"):
		if not lab.convert_faction(pick,code.substr(14)):action_ok=false
		notice=lab.message
	elif code=="forge_do_purify":
		var pu:int=lab.purify_organs(forge_picks,forge_cat)
		if pu>=0:
			forge_picks.clear()
			_bag_focus_uid(pu,true)
		else:
			action_ok=false
		notice=lab.message
	elif code=="forge_do_chaos":
		var cu:int=lab.chaos_stitch(forge_picks)
		if cu>=0:
			forge_picks.clear()
			_bag_focus_uid(cu,true)
		else:
			action_ok=false
		notice=lab.message
	elif code.begins_with("hzone_"):
		hunt_zone=code.substr(6)
		hunt_page=0
	elif code=="hunt_prev":
		hunt_page=maxi(0,hunt_page-1)
	elif code=="hunt_next":
		hunt_page+=1
	elif code=="toggle_bounty":
		var tb:Dictionary=lab.ensure_tide_bounty()
		if not tb.is_empty():
			var next_acc:bool=not bool(tb.get("accepted",false))
			if lab.accept_tide_bounty(next_acc):
				notice="已接取潮汐悬赏（通关对应章节得额外 2 份触媒）" if next_acc else "已取消潮汐悬赏"
			else:
				action_ok=false
	elif code=="policy_nut":
		var nxt_nut:bool=not bool(lab.data.auto_policy.get("reserve_nutrient",false))
		if lab.set_auto_policy("reserve_nutrient",nxt_nut):
			notice="自动策略：保留养料 → "+("开" if nxt_nut else "关")
		else:
			action_ok=false
	elif code=="policy_burn":
		var nxt_burn:bool=not bool(lab.data.auto_policy.get("keep_burn_for_boiler",false))
		if lab.set_auto_policy("keep_burn_for_boiler",nxt_burn):
			notice="自动策略：留火给锅炉引爆 → "+("开" if nxt_burn else "关")
		else:
			action_ok=false
	elif code=="policy_boost":
		var cur_b:int=int(lab.data.auto_policy.get("boost_slot",-1))
		var nxt_b:int=-1 if cur_b>=5 else (cur_b+1)
		if lab.set_auto_policy("boost_slot",nxt_b):
			notice="自动策略：分流目标 → "+("自动" if nxt_b<0 else LabStore.SLOTS[nxt_b])
		else:
			action_ok=false
	elif code=="zone_prev" or code=="zone_next":
		var uz:=_unlocked_zones()
		if uz.size()>1:
			var cur_z:=str(lab.data.get("dive_zone","reef"))
			var idx:=uz.find(cur_z)
			if idx<0:idx=0
			var nxt:String=uz[(idx+(1 if code=="zone_next" else -1)+uz.size())%uz.size()]
			if lab.set_dive_zone(nxt):
				notice="已切换下潜层区："+_zone_title(nxt)
	elif code.begins_with("zone_"):
		var zn=code.substr(5)
		if lab.set_dive_zone(zn):notice="已切换下潜层区："+_zone_title(zn)
	elif code=="contract_part":
		var cands:=_contract_eligible_parts()
		if not cands.is_empty():
			var ci:int=cands.find(contract_part)
			contract_part=int(cands[(ci+1)%cands.size()])
	elif code=="contract_faction":
		var fks=["bone_court","heretic_lab","rot_garden","deep_abyss","brass_order","brood_hive"]
		contract_faction=fks[(fks.find(contract_faction)+1)%fks.size()]
	elif code=="contract_relic":
		var rks=["","relic_ichor_leech","relic_neural_steal","relic_dual_port"]
		contract_relic=rks[(rks.find(contract_relic)+1)%rks.size()]
	elif code=="contract_sign":
		if not lab.sign_hunt_contract(contract_part,contract_faction,contract_relic):action_ok=false
		notice=lab.message
	elif code=="contract_clear":
		if not lab.clear_hunt_contract():action_ok=false
		notice=lab.message
	elif code.begins_with("hunt"):
		if not lab.mark_hunt(int(code.substr(4))):action_ok=false
	elif code.begins_with("clone"):
		if lab.clone(int(code.substr(5))):
			_bag_focus_uid(int(lab.data.organs.back().uid),true)
		else:
			action_ok=false
	elif code=="put":
		if not lab.put_growth(pick):action_ok=false
	elif code.begins_with("solid"):
		if not lab.withdraw_growth(code.substr(5)):action_ok=false
	elif code=="take":
		if not lab.withdraw_growth(""):action_ok=false
	elif code.begins_with("inst_"):
		if lab.set_instinct(pick,"" if code=="inst_none" else code.substr(5)):notice="已更新启用本能"
		else:action_ok=false
	elif code=="mutagen_roll":
		var res_m:String=lab.mutate_organ_instinct(pick)
		if res_m=="":action_ok=false
	elif code=="salvage_one":
		var gain_s:int=lab.salvage_organ(pick)
		if gain_s>0:
			_bag_refresh_selection()
		else:
			action_ok=false
	elif code=="asalv_enabled":
		var asv:Dictionary=lab.data.get("auto_salvage",{})
		lab.set_auto_salvage_policy(not bool(asv.get("enabled",false)),str(asv.get("max_rarity","white")),bool(asv.get("keep_traited",true)))
		notice=lab.message
	elif code=="asalv_rarity":
		var asv:Dictionary=lab.data.get("auto_salvage",{})
		var next_r:String="blue" if str(asv.get("max_rarity","white"))=="white" else "white"
		lab.set_auto_salvage_policy(bool(asv.get("enabled",false)),next_r,bool(asv.get("keep_traited",true)))
		notice=lab.message
	elif code=="asalv_trait":
		var asv:Dictionary=lab.data.get("auto_salvage",{})
		lab.set_auto_salvage_policy(bool(asv.get("enabled",false)),str(asv.get("max_rarity","white")),not bool(asv.get("keep_traited",true)))
		notice=lab.message
	elif code=="asalv_run":
		var r_asv:Dictionary=lab.run_auto_salvage()
		if int(r_asv.get("count",0))>0:
			_bag_refresh_selection()
		else:
			action_ok=false
	elif code=="bag_f_slot":
		bag_slot_filter=-1 if bag_slot_filter>=5 else (bag_slot_filter+1)
		_bag_after_filter_change()
	elif code=="bag_f_rar":
		var r_seq=["","white","blue","purple"]
		bag_rarity_filter=str(r_seq[(r_seq.find(bag_rarity_filter)+1)%r_seq.size()])
		_bag_after_filter_change()
	elif code=="bag_f_state":
		var st_seq=["all","salvageable","auto_cand","protected","locked","used"]
		bag_state_filter=str(st_seq[(st_seq.find(bag_state_filter)+1)%st_seq.size()])
		_bag_after_filter_change()
	elif code=="bag_sort":
		var so_seq=["default","newest","rarity","slot","salvage"]
		bag_sort=str(so_seq[(so_seq.find(bag_sort)+1)%so_seq.size()])
		_bag_after_filter_change()
	elif code=="bag_f_reset":
		bag_slot_filter=-1
		bag_rarity_filter=""
		bag_state_filter="all"
		bag_sort="default"
		_bag_after_filter_change()
	elif code=="link_src":
		link_src=(link_src+1)%6
		if link_src==link_dst:link_dst=(link_dst+1)%6
	elif code=="link_dst":
		link_dst=(link_dst+1)%6
		if link_dst==link_src:link_dst=(link_dst+1)%6
	elif code=="link_kind":
		var lks:Array=LabStore.LINK_KINDS.keys()
		link_kind=str(lks[(lks.find(link_kind)+1)%lks.size()])
	elif code=="link_apply":
		if not lab.set_custom_link(link_src,link_dst,link_kind):action_ok=false
	elif code=="link_clear":
		lab.clear_custom_link()
	elif code=="dive":
		_play_action_sfx(code,true)
		get_tree().change_scene_to_file("res://arena.tscn")
		return
	elif code=="circuit" and lab.data.boss_wins>0:
		_play_action_sfx(code,true)
		get_tree().change_scene_to_file("res://reef.tscn")
		return
	elif code=="circuit":
		notice="请先通过司闸官破拆试炼"
		action_ok=false
	elif code=="home":
		_play_action_sfx(code,true)
		command("home")
		return
	elif code=="boss":
		_play_action_sfx(code,true)
		get_tree().change_scene_to_file("res://arena.tscn")
		return
	if lab.message!="":
		notice=lab.message
		if _is_fail_msg(lab.message):
			action_ok=false
		lab.message=""
	_play_action_sfx(code,action_ok)
	queue_redraw()

func _nearest_hub_zone()->Dictionary:
	var best={}
	var best_d=230.0
	for z in HUB_ZONES:
		var dist=absf(float(z.x)-hub_x)
		if dist<best_d:
			best_d=dist
			best=z
	return best

func _input(event):
	if review_open:
		if ReportUI.close_requested(event,buttons,get_global_mouse_position()):
			review_open=false
			buttons.clear()
			queue_redraw()
		return
	if tab in ["bag","hub"] and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
		run_action("review")
		return
	if event is InputEventKey and event.pressed:
		if gallery_renaming:
			if event.keycode==KEY_ESCAPE:
				run_action("grename_cancel")
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				run_action("grename_commit")
			elif event.keycode==KEY_BACKSPACE:
				if gallery_rename_buf.length()>0:
					gallery_rename_buf=gallery_rename_buf.left(gallery_rename_buf.length()-1)
					queue_redraw()
			elif event.unicode>=32 and gallery_rename_buf.length()<14:
				gallery_rename_buf+=char(event.unicode)
				queue_redraw()
			return
		if event.echo:
			return
		if tab=="weapons" and not weapon_evolving and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			weapon_family=posmod(weapon_family+(1 if event.keycode==KEY_RIGHT else -1),ArmWeapons.FAMILIES.size())
			queue_redraw()
			return
		if tab=="weapons" and event.keycode==KEY_ESCAPE:
			run_action("weapon_evolve" if weapon_evolving else "tab_bag")
			return
		if tab=="try" and event.keycode==KEY_ESCAPE:
			run_action("done")
			return
		if tab=="hub":
			if event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE]:
				var z=_nearest_hub_zone()
				if not z.is_empty():
					run_action(str(z.action))
					return
			elif event.keycode==KEY_ESCAPE:
				run_action("home")
				return
		if tab=="gallery":
			if event.keycode==KEY_ESCAPE:
				if gallery_photo_mode:
					gallery_photo_mode=false
					queue_redraw()
				elif gallery_inspect_idx>=0:
					run_action("ginspect_close")
				else:
					run_action("tab_hub")
				return
			elif event.keycode==KEY_LEFT and gallery_inspect_idx>=0:
				run_action("ginspect_prev")
				return
			elif event.keycode==KEY_RIGHT and gallery_inspect_idx>=0:
				run_action("ginspect_next")
				return
		if tab=="seeds" and event.keycode==KEY_ESCAPE:
			run_action("tab_hub")
			return
		var keys={KEY_1:"tab_bag",KEY_2:"tab_grow",KEY_3:"tab_hunt",KEY_4:"tab_active",KEY_5:"tab_hybrid",KEY_6:"tab_forge",KEY_Q:"exit",KEY_ESCAPE:"tab_hub"}
		if event.keycode==KEY_Q:get_tree().quit()
		elif event.keycode in keys:run_action(keys[event.keycode])
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(p):
				run_action(key)
				return
		if tab=="hub" and p.y>110 and p.y<820:
			hub_target_x=clampf(p.x+hub_cam_x,120.0,HUB_WIDTH-120.0)

func organ_line(o) -> String:
	var s=lab.organ_display_name(o)+"  "+str(LabStore.RARITY_NAME.get(o.rarity,o.rarity))
	if str(o.innate_trait)!="":s+="  先天「%s」"%LabStore.TRAITS[o.innate_trait][0]
	return s

func rebuild_wall():
	wall_samples.clear()
	var hist=[]
	var base_seed=int(Time.get_ticks_msec())%90000+1000
	for i in 12:
		var app=OrganGen.generate("drill_stomach",base_seed+i*3571,"stable",null,hist)
		wall_samples.append(app)
		hist.append({"recipe_id":"drill_stomach","jaw":app.jaw,"teeth":app.teeth,"membrane":app.membrane,"phenotype":app.phenotype})

func _organ_in_use(uid: int) -> bool:
	for pi in lab.data.presets.size():
		for s in 6:
			if lab.slot_uid(pi,s)==uid:return true
	if not lab.gallery_using_uid(uid).is_empty():return true
	if lab.growth_active() and int(lab.data.growth.get("uid",-1))==uid:return true
	if int(lab.data.get("pending_reroll",{}).get("uid",-1))==uid:return true
	for project in lab.data.cultures:
		if str(project.get("status",""))!="done" and int(project.get("organ_uid",-1))==uid:
			return true
	return false

func where_used(uid: int, counts: Dictionary = {}) -> String:
	var o:Dictionary=lab.organ(uid)
	if o.is_empty():return ""
	if counts.is_empty():counts=lab.organ_counts()
	var out:Array=[]
	var active_p:int=int(lab.data.active_preset)
	var eq_active:=false
	var eq_other:=false
	for pi in lab.data.presets.size():
		for s in 6:
			if lab.slot_uid(pi,s)==uid:
				if pi==active_p:eq_active=true
				else:eq_other=true
	if eq_active:out.append("已装")
	if eq_other:out.append("备装")
	if not lab.gallery_using_uid(uid).is_empty():out.append("六席")
	if lab.growth_active() and int(lab.data.growth.get("uid",-1))==uid:out.append("活性槽")
	if int(lab.data.get("pending_reroll",{}).get("uid",-1))==uid:out.append("洗练")
	for project in lab.data.cultures:
		if str(project.get("status",""))!="done" and int(project.get("organ_uid",-1))==uid:
			out.append("培养")
			break
	if bool(o.get("locked",false)):out.append("锁定")
	if not lab.organ_rare_instincts(o).is_empty():out.append("稀本")
	if int(counts.get(int(o.part),0))<=1:out.append("唯一")
	if out.size()>3:out=out.slice(0,3)
	return "·".join(out)

func _bag_auto_cand_set() -> Dictionary:
	var out:Dictionary={}
	for c in lab.salvage_candidates():
		out[int(c.uid)]=true
	return out

func filtered_bag_organs() -> Array:
	var counts:Dictionary=lab.organ_counts()
	var auto_set:Dictionary=_bag_auto_cand_set()
	var out:Array=[]
	for o in lab.data.organs:
		var uid:int=int(o.uid)
		var slot:int=LabStore.part_slot(int(o.part))
		var rar:String=str(o.get("rarity","white"))
		if bag_slot_filter>=0 and slot!=bag_slot_filter:continue
		if bag_rarity_filter!="" and rar!=bag_rarity_filter:continue
		match bag_state_filter:
			"salvageable":
				if lab.salvage_block_reason(uid,counts)!="":continue
			"auto_cand":
				if not auto_set.has(uid):continue
			"protected":
				if lab.salvage_block_reason(uid,counts)=="":continue
			"locked":
				if not bool(o.get("locked",false)):continue
			"used":
				if not _organ_in_use(uid):continue
		out.append(o)
	if bag_sort=="newest":
		out.sort_custom(func(a,b): return int(a.uid)>int(b.uid))
	elif bag_sort=="rarity":
		var rank:={"purple":3,"blue":2,"white":1}
		out.sort_custom(func(a,b):
			var ra:int=int(rank.get(str(a.get("rarity","white")),0))
			var rb:int=int(rank.get(str(b.get("rarity","white")),0))
			if ra!=rb:return ra>rb
			var sa:int=LabStore.part_slot(int(a.part))
			var sb:int=LabStore.part_slot(int(b.part))
			if sa!=sb:return sa<sb
			return int(a.uid)>int(b.uid)
		)
	elif bag_sort=="slot":
		var rank:={"purple":3,"blue":2,"white":1}
		out.sort_custom(func(a,b):
			var sa:int=LabStore.part_slot(int(a.part))
			var sb:int=LabStore.part_slot(int(b.part))
			if sa!=sb:return sa<sb
			var ra:int=int(rank.get(str(a.get("rarity","white")),0))
			var rb:int=int(rank.get(str(b.get("rarity","white")),0))
			if ra!=rb:return ra>rb
			return int(a.uid)>int(b.uid)
		)
	elif bag_sort=="salvage":
		var rank:={"purple":3,"blue":2,"white":1}
		out.sort_custom(func(a,b):
			var ua:int=int(a.uid)
			var ub:int=int(b.uid)
			var pa:int=0 if auto_set.has(ua) else (1 if lab.salvage_block_reason(ua,counts)=="" else 2)
			var pb:int=0 if auto_set.has(ub) else (1 if lab.salvage_block_reason(ub,counts)=="" else 2)
			if pa!=pb:return pa<pb
			var ra:int=int(rank.get(str(a.get("rarity","white")),0))
			var rb:int=int(rank.get(str(b.get("rarity","white")),0))
			if ra!=rb:return ra<rb
			return ua>ub
		)
	return out

func _bag_focus_uid(target_uid: int, reset_if_hidden := false):
	pick=target_uid
	var list:=filtered_bag_organs()
	var idx:=-1
	for i in list.size():
		if int(list[i].uid)==target_uid:
			idx=i
			break
	if idx<0 and reset_if_hidden:
		bag_slot_filter=-1
		bag_rarity_filter=""
		bag_state_filter="all"
		list=filtered_bag_organs()
		for i in list.size():
			if int(list[i].uid)==target_uid:
				idx=i
				break
	if idx>=0:
		page=int(idx/PER_PAGE)
	else:
		page=clampi(page,0,page_count()-1)

func _bag_after_filter_change():
	page=0
	var list:=filtered_bag_organs()
	if not list.is_empty():
		var found:=false
		for item in list:
			if int(item.uid)==pick:
				found=true
				break
		if not found:
			pick=int(list[0].uid)

func _bag_refresh_selection():
	var list:=filtered_bag_organs()
	var total_pages:=maxi(1,ceili(float(list.size())/PER_PAGE))
	page=clampi(page,0,total_pages-1)
	if not list.is_empty():
		var still_in:=false
		for item in list:
			if int(item.uid)==pick:
				still_in=true
				break
		if not still_in:
			pick=int(list[mini(page*PER_PAGE,list.size()-1)].uid)
	elif not lab.data.organs.is_empty():
		if lab.organ(pick).is_empty():
			pick=int(lab.data.organs.back().uid)
	else:
		pick=-1


const INK=Color("43250f")
const NOTE=Color("71492b")
const SEAL=Color("9d351e")
const TEAL=Color("164137")
const GOLD=Color("f3cb80")
const PER_PAGE=5
var page=0
var plate
var atlas
var conservatory:Texture2D
var vessel:Texture2D
var stations:Texture2D

func _load_hub_art():
	if conservatory:return
	conservatory=load_plate("lab/conservatory")
	vessel=load_plate("lab/vessel")
	stations=load_plate("lab/stations")

func load_plate(file):
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".png"))!=OK:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func page_count():
	return maxi(1,ceili(float(filtered_bag_organs().size())/PER_PAGE))

func specimen(id,center,size):
	if not atlas:return
	var regions=[Rect2(0,0,518,468),Rect2(532,0,476,470),Rect2(1030,0,506,470),Rect2(0,476,510,548),Rect2(520,476,490,525),Rect2(1026,477,509,526)]
	var r=regions[id]
	var dim=r.size*size/maxf(r.size.x,r.size.y)
	draw_texture_rect_region(atlas,Rect2(center-dim*.5,dim),r)

func write(s,x,y,sz=20,c=INK,align=0,classic=false,limit=700):
	var face=serif if classic else font
	var width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if width>limit:
		sz=maxi(14,floori(sz*limit/width))
		width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(face,Vector2(round(x-align*width*.5),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

# 一层渐变漆面，金属边缘只在迎光面提亮。
func _panel(x,y,w,h,top,bottom,rim,c=8.0):
	var pts=PackedVector2Array([Vector2(x+c,y),Vector2(x+w-c,y),Vector2(x+w,y+c),Vector2(x+w,y+h-c),Vector2(x+w-c,y+h),Vector2(x+c,y+h),Vector2(x,y+h-c),Vector2(x,y+c)])
	draw_colored_polygon(Transform2D(0,Vector2(0,3))*pts,Color("0c090958"))
	var colors=PackedColorArray()
	for pt in pts:colors.append(top.lerp(bottom,(pt.y-y)/h))
	draw_polygon(pts,colors)
	pts.append(pts[0])
	draw_polyline(pts,rim,1.45,true)
	ln(Vector2(x+c,y+2),Vector2(x+w-c,y+2),Color(1,.92,.68,.25),1)
	ln(Vector2(x+c,y+h-2),Vector2(x+w-c,y+h-2),Color(0,.04,.03,.34),1.5)

func _plaque(x,y,w,h,active=false):
	_panel(x,y,w,h,Color("1d4943f8") if active else Color("183432f6"),Color("081c1cfb"),H if active else Color("bc9258"),11)
	for px in [x+12,x+w-12]:
		rivet(Vector2(px,y+h*.5),3)

func action(key,x,y,w,h,title,active=false,sz=21):
	var box=Rect2(x,y,w,h)
	buttons[key]=box
	var hover=box.has_point(mouse)
	var nav=tab in ["hub","gallery"] or x<740
	if UiChrome.has_ui() and w>=44 and h>=26:
		var fkey:="btn_brass_gold" if active else ("btn_brass_dark" if nav else "btn_parchment")
		var tint:=Color(1.14,1.10,1.03,1.0) if hover else Color.WHITE
		UiChrome.draw_nine_slice(self,fkey,box,minf(15.0,h*0.38),0.22,tint)
	else:
		var top=Color("315551") if nav else Color("ffebbe")
		var bottom=Color("112d2b") if nav else Color("d9a662")
		if active:
			top=Color("308879")
			bottom=Color("0e453e")
		if hover:
			top=top.lightened(.2)
			bottom=bottom.lightened(.09)
		_panel(x,y,w,h,top,bottom,H if active or hover else (Color("9c8050") if nav else Color("805022")),6)
	var tc=H if active else (P if nav else INK)
	write(title,x+w*.5,y+h*.5+sz*.34,sz,tc,1,false,w-14)

func rule(y):
	ln(Vector2(823,y),Vector2(1524,y),Color("ab743f"),1.6)

func heading(title,sub):
	write(title,1174,165,37,INK,1,true)
	rule(182)
	write(sub,1174,215,19,NOTE,1,false,688)

func _unlocked_zones()->Array:
	var out:Array=["reef"]
	if bool(lab.data.get("bell_unlocked",false)):out.append("bell")
	if bool(lab.data.get("furnace_unlocked",false)):out.append("furnace")
	if bool(lab.data.get("spire_unlocked",false)):out.append("spire")
	if bool(lab.data.get("chamber_unlocked",false)):out.append("chamber")
	if bool(lab.data.get("endless_unlocked",false)):out.append("endless")
	return out

func _zone_title(z:String)->String:
	return {"reef":"Ⅰ 泄压肉渠","bell":"Ⅱ 骨钟工坊","furnace":"Ⅲ 炼血熔炉","spire":"Ⅳ 灵视菌塔","chamber":"Ⅴ 造物主心室","endless":"∞ 无尽深渊"}.get(z,z)

func _zone_launch_label(z:String)->String:
	return {"reef":"泄压肉渠 · 出战","bell":"骨钟工坊 · 出战","furnace":"炼血熔炉 · 出战","spire":"灵视菌塔 · 出战","chamber":"造物主心室 · 出战","endless":"无尽深渊 · 出战"}.get(z,"泄压肉渠 · 出战")

func display_parts():
	if tab=="try":return trial.duplicate()
	if Rect2(384,808,334,58).has_point(mouse):return lab.circuit_parts()
	var equipped=lab.preset_parts()
	if tab=="bag" and Rect2(1133,661,133,57).has_point(mouse) and not selected().is_empty():
		var part=int(selected().part)
		equipped[LabStore.part_slot(part)]=part
	return equipped

func draw_body_panel():
	var preset=int(lab.data.active_preset)
	_plaque(21,20,718,78)
	write("血 肉 锻 炉",44,71,32,H,0,true)
	if tab=="try":
		action("fit_reset",352,35,210,45,"恢复原配装")
	else:
		action("tab_hub",238,35,112,45,"基地长廊",false,18)
		action("tab_gallery",358,35,126,45,"六席玻璃舱",tab=="gallery",18)
		action("tab_seeds",492,35,98,45,"基因手术",tab=="seeds",17)
	action("home",598,35,122,45,"主界面",false,18)
	var anchors=[Vector2(105,375),Vector2(650,375),Vector2(650,190),Vector2(105,190),Vector2(650,554),Vector2(105,554)]
	shown_parts=display_parts()
	var effects=lab.combat_effects()
	var hovering=tab=="bag" and Rect2(1133,661,133,57).has_point(mouse) and not selected().is_empty()
	if hovering:
		var part=int(selected().part)
		var slot=LabStore.part_slot(part)
		effects[slot]=lab.organ_effects(selected(),slot)
	for s in effects.keys():
		if effects[s].part!=shown_parts[s]:effects.erase(s)
	var cur_ab:int=try_aberration if tab=="try" else lab.aberration_tier()
	var ab_press:float=[0.0,0.30,0.65,1.0][clampi(cur_ab,0,3)]
	var pose={"mirror":true,"skeleton":displayed_skeleton(),"gene_seeds":try_seeds if tab=="try" else lab.data.get("gene_seeds",{}),"aberration_tier":cur_ab,"pressure":ab_press,"mild_gore":mild_gore or blood_level<=0}
	if tab=="try":
		pose["lineage"]=try_lineage
		pose["body"]=try_body
		pose["head"]=try_head
		pose["grafted"]=try_grafted
	var tall=pose.gene_seeds.get("frame","")!=""
	glow(Vector2(370,391),286,Color("0c2523ad"),1.25)
	var bench_feet:=Vector2(365,616)
	var is_crawler:bool=str(pose.skeleton)=="crawler"
	var is_hover:bool=str(pose.skeleton)=="hover"
	var bench_zoom:float=(0.78 if tall else 0.84) if is_crawler else ((0.80 if tall else 0.86) if is_hover else (.84 if tall else .92))
	if DisplayServer.get_name()!="headless":
		if hero_rig==null:
			hero_rig=AberrationRig.new(Vector2i(760,760),Vector2(380.0,620.0),true)
			add_child(hero_rig)
		hero_rig.configure(shown_parts,bench_zoom,time,mouse-bench_feet,pose,effects,AberrationDraw.shader_params_for_tier(cur_ab))
		draw_texture(hero_rig.get_processed_texture(),bench_feet-hero_rig.feet_offset)
		hero_rig.sync_joints_to(diver,bench_feet)
	else:
		diver.draw(self,shown_parts,bench_feet,bench_zoom,time,mouse,pose,effects)
	var circuit_preview=tab!="try" and Rect2(384,808,334,58).has_point(mouse)
	for s in 6:
		var p=anchors[s]
		var end=diver.joints[s]
		var mid=Vector2(p.x+(end.x-p.x)*.55,p.y)
		var part=shown_parts[s]
		var uid=lab.slot_uid(preset,s)
		var area=Rect2(p-Vector2(89,48),Vector2(178,136))
		var hover=area.has_point(mouse)
		var borrowed=part!=lab.equipped_part(preset,s)
		if hover or (borrowed and tab!="try"):
			for col in [INK,GOLD]:
				ln(p,mid,col,5 if col==INK else 2)
				ln(mid,end,col,5 if col==INK else 2)
			rivet(end,7)
			ring(end,16+3*sin(time*5),GOLD,2)
		if uid>=0 and tab!="try":buttons["unequip"+str(s)]=area
		disk(p,45,INK)
		disk(p,41,TEAL if uid>=0 or borrowed else Color("38281d"))
		ring(p,42,H if hover else G,4)
		ring(p,37,G,1.4)
		var slot_app=effects[s].get("appearance",{}) if effects.has(s) else {}
		if slot_app is Dictionary and not slot_app.is_empty():
			OrganDraw.draw_organ(self,slot_app,p,.30 if part==0 else .44,0.0,time,.28)
		elif part in [0,2]:specimen(0 if part==0 else 1,p,73)
		elif part==6:specimen(3,p,65)
		elif part==-1 and s==5:specimen(5,p,65)
		elif part>=0 and diver.has_piece(part):diver.icon(self,part,p,64)
		elif part==-1 and s==0:diver.icon(self,"claw",p,65)
		else:write("触" if part==3 else "◇",p.x,p.y+12,33,GOLD,1,true)
		_panel(p.x-86,p.y+38,172,55,TEAL if hover else Color("413021"),Color("1d1813fa"),G,6)
		var badge="补位" if circuit_preview and borrowed else "预览" if borrowed else "+%d"%lab.data.sockets[s]
		if tab=="try":
			if part<0:
				badge="短钳" if s==0 else "空槽"
			elif not fitting_only and lab.has_organ_part(part):
				badge="已持有·试穿"
			else:
				badge="仅预览"
		write(LabStore.SLOTS[s]+"  "+badge,p.x,p.y+60,17 if tab=="try" else 18,GOLD if badge!="仅预览" else Color("e0b37a"),1)
		var custom_nm=str(effects[s].get("custom_name","")) if effects.has(s) else ""
		var name_text=custom_nm if custom_nm!="" else (LabStore.part_name(part) if part>=0 else ("初始短钳" if s==0 else "空槽"))
		if hover and uid>=0 and tab!="try":name_text="点击卸下"
		var wid:=str(effects.get(s,{}).get("weapon",""))
		if tab!="try" and ArmWeapons.LIST.has(wid):
			ArmWeapons.draw_icon(self,wid,p+Vector2(38,-22),0.78,-0.5)
			if tab=="weapons" and not hover:name_text=ArmWeapons.LIST[wid][1]
		write(name_text,p.x,p.y+83,18,P,1)
	if tab!="try":
		var cl:Dictionary=lab.custom_link()
		if not cl.is_empty():
			var p_s:Vector2=anchors[int(cl.src)]
			var p_d:Vector2=anchors[int(cl.dst)]
			var ctrl:Vector2=(p_s+p_d)*0.5+Vector2(375.0-(p_s.x+p_d.x)*0.5,370.0-(p_s.y+p_d.y)*0.5)*0.45
			var prev_pt:Vector2=p_s
			for seg in range(1,17):
				var tt:float=float(seg)/16.0
				var cur_pt:Vector2=(1.0-tt)*(1.0-tt)*p_s+2.0*(1.0-tt)*tt*ctrl+tt*tt*p_d
				ln(prev_pt,cur_pt,Color("4ef0d0cc"),4.0)
				ln(prev_pt,cur_pt,GOLD,1.6)
				prev_pt=cur_pt
			var mid_pt:Vector2=0.25*p_s+0.5*ctrl+0.25*p_d
			if absf(p_s.x-p_d.x)<40.0:
				mid_pt.x+=62.0 if p_s.x<370.0 else -62.0
				mid_pt.y=(p_s.y+p_d.y)*0.5+14.0
			_panel(mid_pt.x-72,mid_pt.y-15,144,28,Color("102e28f2"),Color("081917f2"),Color("5ef2d6"),5)
			write("管路 %s→%s"%[LabStore.SLOTS[int(cl.src)],LabStore.SLOTS[int(cl.dst)]],mid_pt.x,mid_pt.y+5,13,Color("9efce8"),1)
	# 站台正下方独立体架切换条（请出左下出战框，位于左右底槽之间的留白区，零重叠）
	if tab!="try":
		var cur_sk=displayed_skeleton()
		var sk_btns=[["humanoid","直立"],["crawler","虫兽"],["hover","悬浮"]]
		for si in sk_btns.size():
			action("skel_"+sk_btns[si][0],232+si*90,624,82,28,"试穿中" if preview_skeleton==sk_btns[si][0] else sk_btns[si][1],cur_sk==sk_btns[si][0],14)
	# 10 号 §3.2：工坊手术台显性引擎共鸣徽章条（只读，最多展示 5 枚 active/near）
	var res_all=Circuit.compute_resonances(shown_parts,effects,str(lab.data.get("heart","heart_embryo")),pose.gene_seeds,true,true)
	var shown_res:Array=[]
	for item in res_all:
		if str(item.state)=="active":shown_res.append(item)
	for item in res_all:
		if str(item.state)=="near" and shown_res.size()<5:shown_res.append(item)
	if shown_res.size()>5:shown_res=shown_res.slice(0,5)
	var rx=26.0
	for item in shown_res:
		var bw=134.0
		var box=Rect2(rx,660,bw,24)
		var is_act=str(item.state)=="active"
		var bcol:Color=item.color if is_act else Color("9e8a6c")
		var hov=box.has_point(mouse)
		rect(box.position.x,box.position.y,bw,24,Color("1a1511ea") if not is_act else Color(bcol.r*0.20,bcol.g*0.20,bcol.b*0.20,0.92))
		var border=bcol if (is_act or hov) else Color(bcol.r,bcol.g,bcol.b,0.45)
		ln(box.position,box.position+Vector2(bw,0),border,1.5 if is_act else 1.0)
		ln(box.position+Vector2(0,24),box.position+Vector2(bw,24),border,1.5 if is_act else 1.0)
		write(("● " if is_act else "○ ")+str(item.name),rx+bw*.5,677,14,bcol if is_act else Color("cdbda0"),1)
		if hov:
			var tip_txt=str(item.name)+(" · 已点亮" if is_act else (" · "+str(item.missing_hint)))
			notice=tip_txt
		rx+=bw+9.0
	# 左下角清爽三行主面板：1) 纯状态栏  2) 下潜章节与压强选择器  3) 大尺寸主行动按钮
	_plaque(21,700,718,184)
	if UiChrome.draw_bag_icon(self,"icon_flask_nutrient",Vector2(36,724),26.0):
		write("营养液  %d"%lab.data.nutrition,54,732,21,H)
	else:
		write("营养液  %d"%lab.data.nutrition,46,732,21,H)
	write("胜场  %d"%lab.data.boss_wins,245,732,20,P)
	var hunt=int(lab.data.hunt)
	write("追猎   "+(LabStore.part_name(hunt) if hunt>=0 else "未标记"),415,732,19,GOLD if hunt>=0 else Color("a8b8b4"),0,false,295)
	ln(Vector2(38,746),Vector2(722,746),Color(G,.38),1.2)
	if tab=="try":
		var owned_n:=0
		var prev_n:=0
		for sp in shown_parts:
			if int(sp)<0:continue
			if not fitting_only and lab.has_organ_part(int(sp)):owned_n+=1
			else:prev_n+=1
		var try_stat:String=("试穿池：10 件基础体验 · 仅预览外形，不写入存档" if fitting_only else "当前试穿：已持有 %d 件 · 仅外观预览 %d 件 · 正式装配请往「仓库」"%[owned_n,prev_n])
		write(try_stat,380,782,16,GOLD,1,false,672)
		action("done",42,808,676,58,"结束试穿 · 返回主界面" if fitting_only else "结束试穿 · 恢复配装",true,22)
		return
	# 第 2 行：章节切换器（◀ Ⅰ 泄压肉渠 ▶）+ 常压/加压 + 自由试穿
	var cur_z:=str(lab.data.get("dive_zone","reef"))
	var uz:=_unlocked_zones()
	if uz.size()>1:
		action("zone_prev",42,756,36,38,"◀",false,15)
		action("tab_map",82,756,226,38,_zone_title(cur_z)+" · 选图",tab=="map",16)
		action("zone_next",312,756,36,38,"▶",false,15)
	else:
		action("tab_map",42,756,306,38,_zone_title(cur_z)+" · 解剖选图",tab=="map",16)
	var max_p:int=lab.max_pressure_for(cur_z) if cur_z!="endless" else 1
	if cur_z!="endless" and max_p>=2:
		var cur_p=int(lab.data.get("dive_pressure",1))
		var plabels=["","常压","加压","超压","禁忌"]
		var bw:float=(154.0-float(max_p-1)*4.0)/float(max_p)
		for pi in range(1,max_p+1):
			action("press_%d"%pi,372.0+float(pi-1)*(bw+4.0),756,bw,38,plabels[pi],cur_p==pi,14 if max_p>=3 else 16)
	else:
		_panel(372,756,154,38,Color("132828"),Color("091718"),Color(G,.32),6)
		write("无尽递增" if cur_z=="endless" else "常压模式",449,781,15,Color("9ab0ac"),1)
	action("try",548,756,170,38,"自由试穿",false,17)
	# 第 3 行：破拆试炼 + 试样台 + 宽大出战主按钮
	action("dive",42,808,156,58,"破拆试炼",false,20)
	action("tab_hybrid",210,808,156,58,"试样台",tab=="hybrid",20)
	action("circuit",384,808,334,58,_zone_launch_label(cur_z) if lab.data.boss_wins>0 else "首胜后开放肉渠",true,22)

func draw_fitting():
	var fit_sub:="试穿纳入已解锁件；标注「✓」为仓库已持有，其余仅外观预览，不改写仓库与六席。" if not fitting_only else "体验版自由试穿（10 件基础器官）：仅预览外形与表型，不保存或改写进度。"
	heading("自 由 试 穿",fit_sub)
	for slot in 6:
		var y=222+slot*50
		var pool=lab.fitting_parts_for_slot(slot,FIT_OPTIONS[slot],fitting_only)
		var total_p=maxi(1,ceili(float(pool.size())/3.0))
		var cur_p=clampi(int(fit_slot_pages[slot]),0,total_p-1)
		fit_slot_pages[slot]=cur_p
		write(LabStore.SLOTS[slot],835,y+24,19,INK,0,true)
		if total_p>1:
			write("%d/%d"%[cur_p+1,total_p],835,y+40,12,NOTE)
			action("fit_sprev_%d"%slot,892,y+2,28,36,"‹",false,16)
			action("fit_snext_%d"%slot,1490,y+2,28,36,"›",false,16)
			var slice=pool.slice(cur_p*3,mini((cur_p+1)*3,pool.size()))
			var w=560.0/float(maxi(1,slice.size()))
			for j in slice.size():
				var id=int(slice[j])
				var owned_mark:String=("✓ " if (id>=0 and not fitting_only and lab.has_organ_part(id)) else "")
				var label=(owned_mark+LabStore.Registry.short_of(id)) if id>=0 else ("短钳" if slot==0 else "素体")
				action("fit_%d_%d"%[slot,id],926+j*w,y,w-8,38,label,trial[slot]==id,15)
		else:
			var w=615.0/float(maxi(1,pool.size()))
			for j in pool.size():
				var id=int(pool[j])
				var owned_mark:String=("✓ " if (id>=0 and not fitting_only and lab.has_organ_part(id)) else "")
				var label=(owned_mark+LabStore.Registry.short_of(id)) if id>=0 else ("短钳" if slot==0 else "素体")
				action("fit_%d_%d"%[slot,id],907+j*w,y,w-10,38,label,trial[slot]==id,15)
	write("基因种子体态异化（实时生效）：",835,536,15,SEAL)
	var s_keys=["seed_ossmodula","seed_chitin_limb","seed_pustule_sac","seed_black_carapace"]
	for i in s_keys.size():
		var sid=s_keys[i]
		var sdef=LabStore.GENE_SEEDS[sid]
		var on=str(try_seeds.get(sdef.slot,""))==sid
		action("fitseed_"+sid,835+i*171,544,164,34,str(sdef.short),on,15)
	write("六系触手与活体表型：",835,598,15,SEAL)
	var lins=[["flesh","血肉"],["insect","虫族"],["sacred","神圣"],["demon","恶魔"],["biomech","机巧"],["spine","血脊禁忌"]]
	for i in lins.size():
		action("fitlin_"+lins[i][0],835+i*114,606,108,32,lins[i][1],try_lineage==lins[i][0],14)
	write("禁忌人骸与试穿体架（仅预览不存盘）：",835,658,15,SEAL)
	action("fitbody_diver",835,666,86,32,"深潜素体",try_body=="diver",13)
	action("fitbody_embryo",925,666,86,32,"苍白人骸",try_body=="embryo",13)
	action("fithead_helmet",1017,666,70,32,"铜盔",try_head=="helmet",13)
	action("fithead_servo",1091,666,76,32,"圣骸颅",try_head=="servo",13)
	action("fithead_twin",1171,666,76,32,"双生颅",try_head=="twin",13)
	action("fitgraft",1251,666,78,32,"接肢臂",try_grafted,13)
	var cur_try_sk=displayed_skeleton()
	var sk_try=[["humanoid","直立"],["crawler","虫兽"],["hover","悬浮"]]
	for si in sk_try.size():
		action("fit_skel_"+sk_try[si][0],1335+si*62,666,58,32,sk_try[si][1],cur_try_sk==sk_try[si][0],13)
	write("禁忌改造深度  ·  蠕动血管、搏动肉瘤与寄生异眼",835,720,15,SEAL)
	for ti in 4:
		action("fitab_%d"%ti,835+ti*171,728,164,34,LabStore.ABERRATION_NAMES[ti],try_aberration==ti,14)

func draw_seeds():
	if seed_view=="hearts":
		heading("心 脏 灌 流 槽","全身唯一内部装备槽：专管压力供能曲线与全局 Buff 转化，随六席独立保存。")
		action("sview_seeds",836,226,240,40,"基因种子手术（12 枚）",false,15)
		action("sview_hearts",1086,226,240,40,"内部心脏槽（7 颗蓝图）",true,15)
		action("spage_toggle",1336,226,176,40,"第 %d / 2 页 ▸"%(seed_page%2+1),false,15)
		var cur_h=str(lab.data.get("heart","heart_embryo"))
		var h_all=["heart_embryo","heart_brass","heart_frenzy","heart_rot","heart_ichor","heart_abyss","heart_mimic"]
		var h_start=0 if (seed_page%2)==0 else 4
		var h_end=mini(h_all.size(),h_start+4)
		for row_i in range(h_start,h_end):
			var hid=h_all[row_i]
			var hdef:Dictionary=LabStore.HEARTS[hid]
			var y=278+(row_i-h_start)*108
			var unlocked=lab.heart_unlocked(hid)
			var equipped=cur_h==hid
			if equipped:
				_panel(826,y,696,98,Color("24544b"),Color("102f2c"),G)
			else:
				_panel(826,y,696,98,Color("ffedc7"),Color("f0d1a0"),Color("aa7747"))
			var p=Vector2(876,y+49)
			disk(p,32,Color("4b1720") if equipped else Color("3d2519"))
			ring(p,31,GOLD if equipped else G,2)
			if not UiChrome.draw_heart_icon(self,hid,p,58.0,Color.WHITE if unlocked else Color("9e9690")):
				write("心",p.x,p.y+10,26,H if equipped else GOLD,1,true)
			write(str(hdef.name),926,y+34,21,H if equipped else INK,0,true)
			write(str(hdef.desc),926,y+68,15,P if equipped else NOTE,0,false,430)
			if unlocked:
				action(hid,1376,y+28,124,42,"已灌流" if equipped else "灌流",equipped,17)
			else:
				write("尚未解锁",1438,y+42,16,SEAL,1)
				write(str(hdef.unlock_hint),1438,y+68,13,NOTE,1,false,150)
		return
	heading("基 因 种 子 手 术","骨骸、表皮与腺体各可植入一枚种子（全 12 枚）。再次点击已植入种子即可卸下。")
	action("sview_seeds",836,226,240,40,"基因种子手术（12 枚）",true,15)
	action("sview_hearts",1086,226,240,40,"心脏灌流槽（7 颗）",false,15)
	action("spage_toggle",1336,226,176,40,"第 %d / 3 页 ▸"%(seed_page%3+1),false,15)
	var cur_seeds:Dictionary=lab.data.get("gene_seeds",{})
	var all_keys=["seed_ossmodula","seed_chitin_limb","seed_fetal_coil","seed_pustule_sac","seed_black_carapace","seed_vent_spines","seed_sacred_porcelain","seed_magma_hide","seed_furnace_gland","seed_shoulder_maw","seed_ocular_node","seed_leech_nest"]
	var start_idx=(seed_page%3)*4
	var end_idx=mini(all_keys.size(),start_idx+4)
	for row_i in range(start_idx,end_idx):
		var sid=all_keys[row_i]
		var sdef:Dictionary=LabStore.GENE_SEEDS[sid]
		var y=278+(row_i-start_idx)*108
		var unlocked=lab.seed_unlocked(sid)
		var equipped=str(cur_seeds.get(sdef.slot,""))==sid
		if equipped:
			_panel(826,y,696,98,Color("24544b"),Color("102f2c"),G)
		else:
			_panel(826,y,696,98,Color("ffedc7"),Color("f0d1a0"),Color("aa7747"))
		var p=Vector2(878,y+49)
		disk(p,34,Color("3d2519"))
		ring(p,33,GOLD if equipped else G,2)
		glow(p,34,Color("eba45166"))
		if sid in ["seed_ossmodula","seed_chitin_limb","seed_pustule_sac","seed_black_carapace"]:
			diver.graft_icon(self,sid,p,62,Color.WHITE if unlocked else Color("aba49c"))
		elif AberrationDraw.draw_seed_icon(self,sid,p,58,Color.WHITE if unlocked else Color("aba49c")):
			pass
		elif UiChrome.draw_seed_sprite(self,sid,p,58.0,0.0,Color.WHITE if unlocked else Color("aba49c")):
			pass
		else:
			var glyph={"seed_fetal_coil":"胎","seed_vent_spines":"刺","seed_sacred_porcelain":"瓷","seed_magma_hide":"熔","seed_furnace_gland":"炉","seed_shoulder_maw":"颚","seed_ocular_node":"瞳","seed_leech_nest":"蛭"}.get(sid,"种")
			write(glyph,p.x,p.y+10,26,H if equipped else GOLD,1,true)
		var title_color=H if equipped else INK
		var body_color=P if equipped else NOTE
		write(sdef.name,930,y+32,21,title_color)
		var slbl="骨 骸" if sdef.slot=="frame" else ("表 皮" if sdef.slot=="dermal" else "腺 体")
		write(slbl,1342,y+32,15,GOLD if equipped else NOTE,2)
		var desc=str(sdef.desc)
		var split_at=desc.rfind(" · ")
		if split_at>0:
			write(desc.left(split_at),930,y+58,15,body_color,0,false,420)
			write(desc.substr(split_at+3),930,y+82,15,body_color,0,false,420)
		else:
			write(desc,930,y+64,15,body_color,0,false,420)
		if unlocked:
			var hover=Rect2(1372,y+28,126,42).has_point(mouse)
			action("seed_"+sid,1372,y+28,126,42,("卸下" if hover else "已植入") if equipped else "植入",equipped,17)
		else:
			write("尚未解锁",1437,y+40,16,SEAL,1)
			var hint=str(sdef.unlock_hint).trim_suffix("自动解锁")
			write(hint,1437,y+68,14,NOTE,1,false,155)
	# 底部独立禁忌改造深度控制条（与上方 4 行种子卡片零重叠，随六席独立保存）
	var cur_ab_s:int=lab.aberration_tier()
	_panel(826,718,696,72,Color("3c1820") if cur_ab_s>0 else Color("ffedc7"),Color("220c12") if cur_ab_s>0 else Color("f0d1a0"),GOLD if cur_ab_s>0 else Color("aa7747"))
	write("禁忌改造深度",846,748,19,H if cur_ab_s>0 else INK,0,true)
	write("随六席收藏独立保存",846,773,13,Color("d8a7a7") if cur_ab_s>0 else NOTE)
	for ti in 4:
		action("abtier_%d"%ti,1006+ti*126,735,118,38,LabStore.ABERRATION_NAMES[ti],cur_ab_s==ti,15)

func draw_bag():
	if ReportUI.valid(lab.data.get("last_review")):action("review",1350,122,162,46,"上场战报  R",false,17)
	var organs=lab.data.organs
	if organs.is_empty():
		heading("器 官 仓 库","选择标本后装入当前身体，同槽换装保留接驳位阶级")
		UiChrome.draw_bag_icon(self,"icon_vault",Vector2(1042,152),38.0)
		specimen(0,Vector2(1070,423),224)
		specimen(1,Vector2(1315,423),202)
		write("尚未带回标本",1174,602,32,INK,1,true)
		write("挑战司闸官，拆下钻臂或闸盾后即可入库。",1174,655,21,NOTE,1)
		return
	UiChrome.draw_bag_icon(self,"icon_vault",Vector2(1042,152),38.0)
	write("器 官 仓 库",1174,165,37,INK,1,true)
	rule(182)
	var counts:Dictionary=lab.organ_counts()
	var auto_set:Dictionary=_bag_auto_cand_set()
	var list:Array=filtered_bag_organs()
	var total_pages:int=maxi(1,ceili(float(list.size())/PER_PAGE))
	page=clampi(page,0,total_pages-1)
	# 顶部筛选与排序条（y=192..226，零重叠）
	var slot_lbl:String="槽位："+("全部" if bag_slot_filter<0 else LabStore.SLOTS[bag_slot_filter])
	var rar_lbl:String="品质："+("全部" if bag_rarity_filter=="" else str(LabStore.RARITY_NAME.get(bag_rarity_filter,bag_rarity_filter)))
	var state_names:={"all":"全部","salvageable":"可分解","auto_cand":"待清理","protected":"受保护","locked":"已锁定","used":"在用中"}
	var sort_names:={"default":"入库","newest":"最新","rarity":"品质↓","slot":"槽位","salvage":"可拆"}
	var filter_dirty:bool=(bag_slot_filter>=0 or bag_rarity_filter!="" or bag_state_filter!="all" or bag_sort!="default")
	action("bag_f_slot",828,192,122,34,slot_lbl,bag_slot_filter>=0,14)
	action("bag_f_rar",956,192,114,34,rar_lbl,bag_rarity_filter!="",14)
	action("bag_f_state",1076,192,132,34,"状态："+str(state_names.get(bag_state_filter,"全部")),bag_state_filter!="all",14)
	action("bag_sort",1214,192,126,34,"排序："+str(sort_names.get(bag_sort,"入库")),bag_sort!="default",14)
	action("bag_f_reset",1346,192,70,34,"重置",filter_dirty,14)
	write("%d/%d 件"%[list.size(),organs.size()],1510,215,15,NOTE,2,false,88)
	var o=selected()
	if list.is_empty():
		cut(828,246,274,160,Color("c78a4620"),NOTE,8)
		write("当前筛选条件下无标本",965,314,18,NOTE,1)
		action("bag_f_reset",885,342,160,40,"清除筛选",true,16)
	else:
		for i in range(page*PER_PAGE,mini((page+1)*PER_PAGE,list.size())):
			var item=list[i]
			var uid=int(item.uid)
			var y=246+(i%PER_PAGE)*82
			var box=Rect2(828,y,274,73)
			buttons["pick"+str(uid)]=box
			var chosen=pick==uid
			cut(828,y,274,73,TEAL if chosen else Color("ffedbf") if box.has_point(mouse) else Color("c78a4628"),NOTE,8)
			var ic_pos=Vector2(860,y+36.5)
			var r_col:Color={"purple":Color("c96bff"),"blue":Color("58b4ff")}.get(str(item.get("rarity","white")),Color("cbbba3"))
			disk(ic_pos,23,Color("1b120e" if chosen else "2b1c15"))
			ring(ic_pos,23,GOLD if chosen else r_col,2.0)
			var row_app=item.get("appearance",{})
			var row_part:int=int(item.part)
			if row_app is Dictionary and not row_app.is_empty():
				OrganDraw.draw_organ(self,row_app,ic_pos,0.34,0.0,time,0.2)
			else:
				var row_ic_key="helmet" if row_part==6 else row_part
				diver.icon(self,row_ic_key,ic_pos,40)
			write(lab.organ_display_name(item),892,y+29,20,H if chosen else INK,0,false,154)
			write("#%03d"%uid,1092,y+28,15,GOLD if chosen else NOTE,2)
			var use:=where_used(uid,counts)
			if use=="":
				use="待清理" if auto_set.has(uid) else "可拆"
			var innate=LabStore.TRAITS.get(item.innate_trait,[""])[0]
			var meta_parts:Array=[LabStore.RARITY_NAME.get(item.rarity,"")]
			if innate!="":meta_parts.append(innate)
			meta_parts.append(use)
			write("  ".join(meta_parts),892,y+56,15,P if chosen else NOTE,0,false,200)
	if page>0:action("prev",828,674,85,40,"上一页",false,17)
	if page+1<total_pages:action("next",1017,674,85,40,"下一页",false,17)
	write("%d / %d"%[page+1,total_pages],965,700,19,NOTE,1)
	var blk_reason:String=""
	var s_gain:int=0
	if not o.is_empty():
		var part=int(o.part)
		var slot=LabStore.part_slot(part)
		var x=1323
		write(lab.organ_display_name(o),x,270,31,INK,1,true,390)
		var manual_lock:=bool(o.get("locked",false))
		blk_reason=lab.salvage_block_reason(pick,counts)
		s_gain=lab.salvage_yield_of(o)
		if blk_reason!="":
			write("保护："+blk_reason,1133,313,14,SEAL,0,false,268)
		else:
			var red_lbl:String=("待自动清理 (+%d营)" if auto_set.has(pick) else "冗余 · 可拆 (+%d营)")%s_gain
			write(red_lbl,1133,313,14,TEAL,0,false,268)
		action("toggle_lock",1412,291,104,36,"解除锁定" if manual_lock else "锁定实物",manual_lock,15)
		var app=o.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			OrganDraw.draw_organ(self,app,Vector2(x,382),1.25 if part==0 else 1.45,0.0,time,.32)
		elif part in [0,2]:specimen(0 if part==0 else 1,Vector2(x,382),236 if part==0 else 205)
		else:diver.icon(self,part,Vector2(x,391),165)
		write("%s   ·   %s   ·   冷却 %.1f 秒"%[LabStore.SLOTS[slot],LabStore.RARITY_NAME[o.rarity],LabStore.part_cd(part)],x,510,19,SEAL,1)
		var source={"boss":"司闸官战利品","clone":"定向克隆","drop":"下潜战利品","culture":"基因培养","chaos":"混沌缝合","purify":"基因提纯"}.get(str(o.origin),str(o.origin))
		var instinct=str(LabStore.instinct_info(str(o.active_instinct))[0])
		write("%s    ·    本能 %s"%[source,instinct],x,544,18,NOTE,1)
		if app is Dictionary and not app.is_empty():
			write(OrganGen.summary_text(app),x,574,16,TEAL,1,false,400)
		else:
			var labels: Array=[]
			for key in LabStore.Registry.chaos_actions(str(o.get("sub_action",""))):
				labels.append(LabStore.Registry.CHAOS_LABELS[key])
			if not labels.is_empty():write("  /  ".join(labels),x,574,16,TEAL,1,false,400)
		var trait_info=LabStore.TRAITS.get(o.innate_trait,["无",""])
		write("先天词缀   "+trait_info[0],x,602,18,INK,1)
		write(trait_info[1],x,628,16,NOTE,1,false,399)
		var options=LabStore.BRANCH3.get(part,[])
		if not options.is_empty() and int(lab.data.sockets[slot])>=3:
			for opt in options:
				if opt[0]==o.choices.get("3",options[0][0]):write("+3   "+opt[1],x,641,18,SEAL,1,false,400)
		var equipped=lab.slot_uid(int(lab.data.active_preset),slot)==pick
		action("equip",1133,661,133,57,"已装入身体" if equipped else "装入"+LabStore.SLOTS[slot],true,17)
		action("tab_weapons",1274,661,103,57,"武装",false,19)
		action("tab_bench",1385,661,127,57,"12/45s 对照",false,16)
	# 底部进阶自动分解与手动分解条（位于 y=728..784，5 键零重叠）
	_panel(828,728,684,56,Color("f3d8ad"),Color("e4c08b"),Color("9a6a3c"),6)
	var can_s_one:bool=(not o.is_empty() and blk_reason=="")
	action("salvage_one",836,737,144,38,"分解 #%03d (+%d)"%[pick,s_gain] if can_s_one else "受保护·不可拆",can_s_one,14)
	var asv:Dictionary=lab.data.get("auto_salvage",{})
	var asv_en:bool=bool(asv.get("enabled",false))
	var mr:String=str(asv.get("max_rarity","white"))
	var kt:bool=bool(asv.get("keep_traited",true))
	action("asalv_enabled",986,737,116,38,"返航自动："+("开" if asv_en else "关"),asv_en,14)
	action("asalv_rarity",1108,737,114,38,"品级：白+蓝" if mr=="blue" else "品级：仅素白",mr=="blue",14)
	action("asalv_trait",1228,737,102,38,"留词缀："+("开" if kt else "关"),kt,14)
	var cands:Array=lab.salvage_candidates()
	var sum_y:int=0
	for c in cands:sum_y+=int(c.yield)
	action("asalv_run",1336,737,168,38,"清理 %d件 (+%d营)"%[cands.size(),sum_y],not cands.is_empty(),14)

func _weapon_slots()->Array:
	var parts:=lab.preset_parts()
	var out:=[]
	for s in [0,1,4]:
		if parts[s]>=0 and LabStore.Registry.slot_of(parts[s]) in [0,1] and (s!=4 or parts[2]==32):
			out.append(s)
	return out

func _show_equipped_family():
	var family:=ArmWeapons.family_of(lab.weapon_at(weapon_slot))
	if family!="":weapon_family=ArmWeapons.FAMILIES.find(family)
func draw_weapons():
	if weapon_evolving and lab.weapon_at(weapon_slot)!="":
		draw_weapon_evolution(lab.weapon_at(weapon_slot))
		return
	heading("手 臂 武 装","随臂自然出手，各型号冷却独立并吃 50% 加速。攻击主臂跨房冷却上限 20%。")
	var slots:=_weapon_slots()
	if slots.is_empty():
		write("先在仓库装入一件主臂或副臂",1174,432,25,NOTE,1)
		action("tab_bag",1020,478,308,54,"前往仓库",true)
		return
	if weapon_slot not in slots:weapon_slot=slots[0]
	for n in slots.size():
		var s:int=slots[n]
		var part:int=lab.equipped_part(int(lab.data.active_preset),s)
		action("wslot_"+str(s),830+230*n,230,222,39,("裂变臂" if s==4 else LabStore.SLOTS[s])+" · "+LabStore.Registry.short_of(part),s==weapon_slot,17)
	var equipped:=lab.weapon_at(weapon_slot)
	for i in ArmWeapons.FAMILIES.size():
		var label:String=ArmWeapons.FAMILIES[i]
		if label==ArmWeapons.family_of(equipped):label="◆ "+label
		action("wfamily_"+str(i),830+115*i,276,110,37,label,i==weapon_family,16)
	var n:=0
	var q_ring:={"white":Color("f3deac"),"green":Color("6fd68a"),"blue":Color("68d6ff"),"purple":Color("e0a2ff"),"gold":Color("ffbe42"),"crimson":Color("ff3b5c")}
	var q_txt:={"white":NOTE,"green":Color("1f6f3c"),"blue":Color("135681"),"purple":Color("75317c"),"gold":Color("8c5a08"),"crimson":Color("9e1c34")}
	for id in ArmWeapons.LIST:
		var item:Array=ArmWeapons.LIST[id]
		if item[0]!=ArmWeapons.FAMILIES[weapon_family]:continue
		var x:=830+(n%2)*348
		var y:=318+(n/2)*64
		var rect:=Rect2(x,y,337,58)
		buttons["wset_"+id]=rect
		var chosen:bool=id==equipped
		var over:=rect.has_point(mouse)
		_panel(x,y,337,58,TEAL if chosen else Color("fff0c9") if over else Color("f6dfb7"),Color("123837") if chosen else Color("e8bb7c"),G if chosen else NOTE,7)
		var center:=Vector2(x+32,y+29)
		var info:=lab.weapon_info(id)
		var grade_color:Color=q_ring.get(info.quality,Color("f3deac"))
		disk(center,23,INK)
		ring(center,22,grade_color,2.4)
		ArmWeapons.draw_icon(self,id,center,0.76,-0.56)
		write(item[1],x+64,y+22,15,H if chosen else INK,0,true,146)
		var grade_text:Color=grade_color if chosen else q_txt.get(info.quality,NOTE)
		write(("已装·" if chosen else "")+LabStore.RARITY_NAME.get(info.quality,info.quality)+" +%d/%d"%[info.level,info.cap],x+327,y+22,12,grade_text,2)
		write("%.1fs · %s"%[info.cd,info.description],x+64,y+46,12,P if chosen else NOTE,0,false,262)
		n+=1
	_plaque(830,582,685,73)
	write("锻材  %d"%lab.data.weapon_scrap,850,611,19,GOLD,0,true)
	write("同款共享强化",850,637,15,P)
	if equipped!="":
		var current:=lab.weapon_info(equipped)
		var item:Array=ArmWeapons.LIST[equipped]
		write("%s · %s +%d/%d · %.1fs"%[item[0],item[1],current.level,current.cap,current.cd],985,611,16,H,0,true,275)
		var stat:="基础直伤"
		if ArmWeapons.is_ward(equipped):stat="基础护膜"
		elif equipped in ["mirror","thorn","evo_carapace_shield"]:stat="反击伤害"
		elif equipped in ["cleaver","mortar","volley","coil","evo_magma_axe"]:stat="主目标伤害"
		if current.cost>0:
			write("%s  %s → %s"%[stat,String.num(current.power,1),String.num(current.next_power,1)],985,637,15,P)
			var can_pay:bool=lab.data.weapon_scrap>=current.cost
			var up_w:=128 if current.promote_cost>0 else 208
			action("weapon_upgrade",1268,596,up_w,44,"强化 +%d · %d"%[current.level+1,current.cost] if current.promote_cost>0 else "强化 +%d  ·  %d 锻材"%[current.level+1,current.cost],can_pay,15 if current.promote_cost>0 else 17)
		else:
			write("%s  %s"%[stat,String.num(current.power,1)],985,637,15,P)
			write("强化已满",1330 if current.promote_cost>0 else 1392,626,18,GOLD,1,true)
		if current.promote_cost>0:
			var can_pro:bool=lab.data.weapon_scrap>=current.promote_cost
			action("weapon_promote",1402,596,104,44,"升品 · %d"%current.promote_cost,can_pro,15)
	else:
		write("点选上方武器装备，可在此强化",1010,626,19,P)
	action("wset_",830,669,160,48,"卸下武器" if equipped!="" else "未装武器",false,17)
	if equipped!="":
		var state:=lab.weapon_info(equipped)
		var pending:bool=(equipped in WeaponEvolution.SPECIAL and state.level>=10 and not state.picks.has("10")) or (state.level>=3 and not state.picks.has("3")) or (state.level>=5 and not state.picks.has("5"))
		action("weapon_evolve",1000,669,174,48,"质变 · 待选择" if pending else "武器质变",pending,17)
		action("tab_bench",1184,669,160,48,"武器对照",false,17)
	else:write("装上武器后可查看质变和对照",1170,701,17,NOTE,1)
	action("tab_bag",1354,669,160,48,"返回仓库",true,17)
	var mount:Dictionary=lab.mount_info(weapon_slot)
	if not mount.is_empty():
		var label:String=LabStore.MountCatalog.LABELS[mount.socket]+" · "+mount.pose
		if mount.ready:
			var name_text:String="共用动作" if mount.code=="" else mount.code+" "+mount.title
			write(label+"   "+name_text,834,750,17,INK,0,true,450)
			action("arm_visual",1290,722,224,37,"通用演出  ·  恢复" if mount.visual=="" else "切换通用  ·  仅演出",false,16)
		else:
			write(label+"   ·   通用演出",1174,748,17,NOTE,1)
	else:
		write("精英必掉，首领和裂隙保底蓝品。高品质自动替换，旧件和重复件回收为锻材。",1174,748,16,NOTE,1,false,686)

func draw_weapon_evolution(id:String):
	var info:=lab.weapon_info(id)
	var item:Array=ArmWeapons.LIST[id]
	var guide:="每档任选一项，各档同时生效。同款共享，可免费改选或再次点击取消。"
	var pairs:Dictionary=ArmWeapons.Mastery.Traits.PAIRS
	var receiver:String=pairs.get(id,id)
	if receiver in pairs.values():
		var partner:String=pairs.get(id,pairs.find_key(id))
		var combo:Array=ArmWeapons.Mastery.Traits.COMBOS[receiver]
		guide="双专精 · %s（4 秒）%s"%[ArmWeapons.LIST[partner][1],combo[1]]
	heading("武 器 质 变",guide)
	_plaque(830,232,685,76)
	disk(Vector2(878,270),28,INK)
	ring(Vector2(878,270),27,Color(item[3]),2.0)
	ArmWeapons.draw_icon(self,id,Vector2(878,270),0.95,-0.56)
	write("%s  ·  %s +%d/%d  ·  冷却 %.1f 秒"%[item[1],LabStore.RARITY_NAME.get(info.quality,info.quality),info.level,info.cap,info.cd],921,263,20,H,0,true)
	write(("基础 · " if info.picks.has("10") else "")+info.description,921,290,16,P,0,false,550)
	var advanced:=id in WeaponEvolution.SPECIAL
	var h:=78 if advanced else 111
	for tier in WeaponEvolution.tiers_for(id):
		var y:=346+[3,5,10].find(tier)*112 if advanced else (352 if tier==3 else 513)
		var unlocked:bool=info.level>=tier
		var picked:String=info.picks.get(str(tier),"")
		write("+%d   %s"%[tier,{3:"初次质变",5:"深层质变",10:"形态专精"}[tier]],832,y-10,20,INK,0,true)
		write(("待选择" if picked=="" else "已启用 · "+WeaponEvolution.option(id,tier,picked)[0]) if unlocked else "强化至 +%d 解锁"%tier,1512,y-10,16,TEAL if unlocked else NOTE,2)
		for n in 2:
			var key:String=["a","b"][n]
			var spec:=WeaponEvolution.option(id,tier,key)
			var x:=830+n*348
			var rect:=Rect2(x,y,337,h)
			var chosen:=picked==key
			var hover:=unlocked and rect.has_point(mouse)
			if unlocked:buttons["wevolve_%d_%s"%[tier,key]]=rect
			_panel(x,y,337,h,TEAL if chosen else Color("fff0c9") if hover else Color("f6dfb7"),Color("123837") if chosen else Color("e8bb7c") if unlocked else Color("dbc6a2"),G if chosen else NOTE)
			if advanced:
				write(spec[0],x+14,y+23,18,H if chosen else INK,0,true)
				write("已启用" if chosen else ("选择" if unlocked else "未解锁"),x+320,y+22,14,GOLD if chosen else NOTE,2)
				write(spec[1] if tier==10 else WeaponEvolution.EVENTS[spec[1]],x+14,y+46,15,P if chosen else NOTE)
				write("+15  "+spec[2] if tier==10 else WeaponEvolution.describe(spec,info.evo_scale),x+14,y+68,15,H if chosen else INK,0,false,309)
				continue
			write(spec[0],x+17,y+32,21,H if chosen else INK,0,true)
			write("已启用" if chosen else ("选择" if unlocked else "未解锁"),x+319,y+31,15,GOLD if chosen else NOTE,2)
			write(WeaponEvolution.EVENTS[spec[1]],x+17,y+62,16,P if chosen else NOTE)
			write(WeaponEvolution.describe(spec,info.evo_scale),x+17,y+91,17,H if chosen else INK,0,false,304)
	var tip:="伤害、破韧、护膜随武器品质与强化缩放（当前 %.2f×）。首击条件在命中前判定。"%info.evo_scale
	if id in ["tower","ram","halo","aegis"]:tip="破膜仅在直击打碎本武器的护膜时触发。护膜到期和再生膜破裂均不触发。"
	elif id=="disc":tip="弹射只打其他敌人。环身锯阵每隔 0.6 秒飞出一枚锯片，每枚造成 3 伤。"
	if not advanced:write(tip,1174,653,16,NOTE,1)
	if info.cost>0:
		action("weapon_upgrade",830,669,231,48,"强化 +%d · %d 锻材"%[info.level+1,info.cost],lab.data.weapon_scrap>=info.cost,17)
	else:write("已达强化上限",945,700,18,NOTE,1)
	action("tab_bench",1073,669,210,48,"武器对照",false,17)
	action("weapon_evolve",1295,669,220,48,"返回武装",true,17)
	var hint:String=ArmWeapons.Mastery.Traits.HINTS.get(id,"追加攻击不会再次触发质变")
	write("锻材 %d    ·    %s"%[lab.data.weapon_scrap,hint],1174,747,16,NOTE,1,true,678)

func draw_grow():
	heading("接 驳 位 蜕 变","阶级保留在接驳位上，当前最高可升至 +%d"%lab.tier_cap())
	if lab.gift_ready():
		var slot=int(lab.data.gift_slot)
		write("首胜赠礼   ·   %s免费升至 +3"%LabStore.SLOTS[slot],1174,261,24,SEAL,1)
		var uid=lab.slot_uid(int(lab.data.active_preset),slot)
		if uid<0:uid=lab.slot_uid(1,slot)
		var opts=LabStore.BRANCH3.get(int(lab.organ(uid).get("part",-1)),[])
		if opts.is_empty():action("gift_",1000,281,350,51,"领取免费 +3",true)
		for i in opts.size():
			action("gift_"+opts[i][0],831+i*350,281,337,51,opts[i][1],true,19)
	else:
		var sel=selected()
		var sp_part=int(sel.get("part",-1))
		var sp_slot=lab.instance_slot(pick)
		var choices:Dictionary=sel.get("choices",{})
		if sp_slot>=0 and lab.slot_uid(-1,sp_slot)==pick:
			choices=lab._preset_slot_settings(int(lab.data.active_preset)).get(str(sp_slot),{}).get("choices",choices)
		var sp_tier=int(lab.data.sockets[sp_slot]) if sp_slot>=0 else 0
		var opts=LabStore.branch_options(sp_part,3) if sp_part>=0 else []
		var opts5=LabStore.branch_options(sp_part,5) if sp_part>=0 else []
		var opts8=LabStore.branch_options(sp_part,8) if sp_part>=0 else []
		if not opts.is_empty() and sp_tier>=3:
			var hdr_tag:String="+3" + (" / +5" if sp_tier>=5 and not opts5.is_empty() else "") + (" / +8" if sp_tier>=8 and not opts8.is_empty() else "")
			write(LabStore.part_name(sp_part)+"   ·   "+hdr_tag+" 分支",1174,244,19,SEAL,1)
			var row_h:int=28 if (sp_tier>=8 and not opts8.is_empty()) else 36
			for i in opts.size():
				action("branch_"+str(opts[i][0]),831+i*350,252,337,row_h,"+3 "+str(opts[i][1]),str(opts[i][0])==str(choices.get("3",opts[0][0])),15)
			if sp_tier>=5 and not opts5.is_empty():
				for i in opts5.size():
					action("branch5_"+str(opts5[i][0]),831+i*350,252+row_h+4,337,row_h,"+5 "+str(opts5[i][1]),str(opts5[i][0])==str(choices.get("5",opts5[0][0])),14)
			if sp_tier>=8 and not opts8.is_empty():
				for i in opts8.size():
					action("branch8_"+str(opts8[i][0]),831+i*350,252+(row_h+4)*2,337,row_h,"+8 "+str(opts8[i][1]),str(opts8[i][0])==LabStore.resolved_branch8(opts8,str(choices.get("8",""))),14)
		else:write("在仓库选中已达 +3 / +5 / +8 的任意器官，可在此调整分支。",1174,285,20,NOTE,1)
	rule(353)
	var dots=maxi(3,lab.tier_cap())
	for s in 6:
		var y=368+s*60
		var tier=int(lab.data.sockets[s])
		write("%s   +%d"%[LabStore.SLOTS[s],tier],839,y+33,21)
		var step_x=17 if dots>8 else (21 if dots>5 else (28 if dots>3 else 33))
		for j in dots:
			disk(Vector2(952+j*step_x,y+25),7 if dots>5 else (10 if dots>3 else 11),NOTE)
			disk(Vector2(952+j*step_x,y+25),5 if dots>5 else (7 if dots>3 else 8),TEAL if j<tier else Color("f6d196"))
		write("已投入 %d"%lab.data.spent[s],1145 if dots>5 else (1128 if dots>3 else 1107),y+32,17,NOTE)
		if lab.gift_ready() and s==int(lab.data.gift_slot):write("上方领取免费 +3",1383,y+33,19,SEAL,1)
		elif tier<lab.tier_cap():action("up"+str(s),1261,y+2,245,45,"升阶   ·   营养液 %d"%lab.upgrade_cost(s),false,19)
		else:write("已达上限" if tier>0 else "首胜后开放",1383,y+33,19,SEAL,1)

func _contract_eligible_parts()->Array:
	var out:Array=[]
	for pid in LabStore.Registry.enabled_ids():
		var m:=str(LabStore.Registry.get_def(pid).get("source",{}).get("method",""))
		if m=="blueprint" and pid not in lab.data.get("unlocked_blueprints",[]):continue
		if m=="research" and pid not in lab.data.get("claimed_research",[]):continue
		out.append(pid)
	return out

func _hunt_entries_for_zone(z:String)->Array:
	var out:Array=[]
	var seen:={}
	for row in LabStore.Registry.HUNT_TABLE:
		if str(row.chapter)!=z:continue
		for key_info in [[int(row.normal_id),"常规"],[int(row.variant_id),"变体"]]:
			var pid:int=key_info[0]
			if seen.has(pid) or not LabStore.Registry.is_enabled(pid):continue
			seen[pid]=true
			out.append({"part":pid,"host":str(row.host),"tag":key_info[1],"need":LabStore.Registry.clone_need(pid)})
	return out

func draw_hunt():
	heading("追 猎 与 克 隆","全章 50 件可拆器官均可标记追猎并集齐样本定向克隆（首次免费，后续 10 营养液）。")
	var zlist=[["reef","Ⅰ 肉渠"],["bell","Ⅱ 骨钟"],["furnace","Ⅲ 熔炉"],["spire","Ⅳ 灵视"],["chamber","Ⅴ 心室"]]
	for zi in zlist.size():
		action("hzone_"+zlist[zi][0],832+zi*110,228,104,34,zlist[zi][1],hunt_zone==zlist[zi][0],14)
	action("tab_map",1384,228,134,34,"解剖·12件图鉴",false,14)
	var entries:=_hunt_entries_for_zone(hunt_zone)
	var per_p:int=3
	var total_p:int=maxi(1,ceili(float(entries.size())/float(per_p)))
	hunt_page=clampi(hunt_page,0,total_p-1)
	for idx in range(hunt_page*per_p,mini((hunt_page+1)*per_p,entries.size())):
		var item:Dictionary=entries[idx]
		var part:int=int(item.part)
		var need:int=maxi(1,int(item.need))
		var n:int=lab.samples_of(part)
		var marked:bool=(int(lab.data.hunt)==part)
		var route_h:Dictionary=lab.part_source_route(part)
		var st_lbl:String="✓已持有" if bool(route_h.get("owned",false)) else ("★已收录" if bool(route_h.get("ever_owned",false)) else ("○已登记" if bool(route_h.get("registered",false)) else "未收集"))
		var y:int=272+(idx%per_p)*112
		cut(832,y,686,102,Color("ffedc7") if not marked else Color("dff4eb"),TEAL if marked else NOTE,8)
		diver.icon(self,part,Vector2(886,y+51),68)
		write(LabStore.part_name(part),934,y+34,21,INK,0,true,240)
		write("%s · %s · %s"%[str(item.host),str(item.tag),st_lbl],934,y+62,15,TEAL if bool(route_h.get("owned",false)) else NOTE,0,false,248)
		write("样本 %d / %d"%[n,need],934,y+88,16,SEAL)
		var pct:float=clampf(float(n)/float(need),0.0,1.0)
		rect(1038,y+76,144,12,Color("bb905c"))
		rect(1038,y+76,144.0*pct,12,TEAL)
		action("goto_src_%d"%part,1190,y+26,100,48,"直达来源",false,14)
		action("hunt"+str(part),1296,y+26,104,48,"取消追猎" if marked else "标记追猎",marked,15)
		action("clone"+str(part),1406,y+26,104,48,"免费克隆" if lab.clone_cost()==0 else "克隆·%d液"%lab.clone_cost(),n>=need,14)
	if hunt_page>0:action("hunt_prev",832,612,110,34,"上一页",false,15)
	write("第 %d / %d 页"%[hunt_page+1,total_p],1000,635,16,NOTE,1)
	if hunt_page+1<total_p:action("hunt_next",1060,612,110,34,"下一页",false,15)
	if bool(lab.data.get("bell_unlocked",false)):
		var tb:Dictionary=lab.ensure_tide_bounty()
		if not tb.is_empty():
			var tb_acc:bool=bool(tb.get("accepted",false))
			var tb_z:String=_zone_title(str(tb.get("zone","reef")))
			var tb_e:String={"bell":"钟摆","furnace":"血池","spire":"潮汐"}.get(str(tb.get("echo","bell")),"回响")
			action("toggle_bounty",1186,612,332,34,"潮汐悬赏：%s·%s [%s]"%[tb_z,tb_e,"已接取" if tb_acc else "点击接取"],tb_acc,14)
	rule(656)
	if bool(lab.data.get("endless_unlocked",false)):
		var active_c=lab.contract_active()
		write("无尽追猎契约 · 25 营养液（击败精英或首领必出目标）",840,682,16,SEAL,0,true)
		if active_c:
			var hc:Dictionary=lab.data.hunt_contract
			var r_lbl=" · "+str(LabStore.RELIC_POWERS[str(hc.relic)][0]) if str(hc.get("relic",""))!="" else ""
			write("当前契约：%s · %s%s"%[LabStore.part_name(int(hc.part)),str(LabStore.FACTION_VARIANTS[str(hc.faction)][0]),r_lbl],840,718,18,TEAL)
			action("contract_clear",1330,692,176,42,"取消契约",false,16)
		else:
			action("contract_part",840,692,170,40,"器官："+LabStore.part_name(contract_part).substr(0,4),false,15)
			action("contract_faction",1018,692,160,40,"变体："+str(LabStore.FACTION_VARIANTS[contract_faction][0]).substr(0,4),false,15)
			action("contract_relic",1186,692,168,40,"威能："+(str(LabStore.RELIC_POWERS[contract_relic][0]).substr(0,4) if contract_relic!="" else "无"),false,15)
			action("contract_sign",1362,692,144,40,"签发 · 25",int(lab.data.nutrition)>=LabStore.CONTRACT_COST,16)
	else:
		write("克隆只获得基础件；通关造物主心室后开放「无尽追猎契约」。",1174,704,17,NOTE,1)

func draw_active():
	heading("活 性 槽 · 本 能 与 管 路","连胜 1/2 段学物种本能，3 段睁眼解锁稀有个体本能；三层起可自改 1 根管路。")
	var o=selected()
	if int(lab.data.boss_wins)==0:
		write("击败司闸官后开放活性槽",1174,316,25,SEAL,1)
	elif not lab.growth_active():
		if o.is_empty():write("请先在仓库选择器官",1174,316,23,NOTE,1)
		else:
			write(organ_line(o),1174,284,21,INK,1)
			action("put",1004,316,340,52,"放入活性槽",true,20)
	else:
		var growing=lab.organ(int(lab.data.growth.uid))
		var steps=int(lab.data.growth.steps)
		write(organ_line(growing),1174,256,20,INK,1)
		for k in 3:
			var x=840+k*226
			cut(x,274,209,50,TEAL if k<steps else Color("dfb77d"),NOTE,7)
			write(["细齿","感知环","睁眼 · 稀有本能"][k],x+105,307,19,H if k<steps else NOTE,1)
		var opts=lab.growth_candidates()
		for i in opts.size():
			var key=str(opts[i])
			var nm:String=str(LabStore.instinct_info(key)[0])
			var lbl:String=("固化稀有「%s」"%nm) if LabStore.is_rare_instinct(key) else ("固化「%s」"%nm)
			var bw:int=164 if opts.size()>=3 else 209
			action("solid"+key,840+i*(bw+8),340,bw,46,lbl,true,16 if opts.size()>=3 else 19)
		action("take",1364,340,148,46,"取回不固化",false,16)
		if opts.is_empty():
			var learned=lab.species_instincts(growing.part)
			write("连胜 3 段可解锁稀有个体本能" if learned.size()>=2 else ("连胜两段可学「嫉妒」" if "irritable" in learned else "再赢一段可解锁「暴躁」"),848,370,18,NOTE)
	rule(404)
	write("物 种 档 案",841,440,22,INK,0,true)
	var row=0
	for part in LabStore.Registry.all_ids():
		var keys=lab.species_instincts(part)
		if keys.is_empty():continue
		if row>=4:break
		var names=[]
		for key in keys:names.append(str(LabStore.instinct_info(str(key))[0]))
		write(LabStore.part_name(part)+" · "+"、".join(names),841+340*(row%2),472+24*floori(row/2.),16,TEAL,0,false,330)
		row+=1
	if row==0:write("固化后的普通本能由同物种共享；稀有个体本能仅归属单件并自动锁定。",841,472,17,NOTE)
	# 所选标本本能切换 + 第四层诱变研究闭环
	if not o.is_empty():
		var enz_cnt:int=int(lab.data.get("mutagen_enzyme",0))
		write("当前标本：%s #%03d   ·   诱变酶 %d"%[LabStore.part_name(int(o.part)),int(o.uid),enz_cnt],841,540,17,INK,0,true,430)
		if lab.mutagen_unlocked():
			action("mutagen_roll",1278,514,236,36,"诱变研究（1酶+8营）",enz_cnt>=LabStore.MUTAGEN_COST and int(lab.data.nutrition)>=LabStore.MUTAGEN_NUTRIENT,15)
		else:
			write("灵视菌塔开放诱变研究",1512,538,15,NOTE,2)
		action("inst_none",840,560,92,38,"原生",o.active_instinct=="",15)
		var ix=940
		for key in lab.species_instincts(int(o.part)):
			var ks:=str(key)
			action("inst_"+ks,ix,560,104,38,str(LabStore.instinct_info(ks)[0]),o.active_instinct==ks,15)
			ix+=110
		for rkey in lab.organ_rare_instincts(o):
			var rks:=str(rkey)
			if ix+118>1520:break
			action("inst_"+rks,ix,560,118,38,"★"+str(LabStore.instinct_info(rks)[0]),o.active_instinct==rks,15)
			ix+=124
	# 自动战斗策略条（持久化并同步到局内战斗）
	var ap:Dictionary=lab.data.get("auto_policy",{})
	var p_nut:bool=bool(ap.get("reserve_nutrient",false))
	var p_burn:bool=bool(ap.get("keep_burn_for_boiler",false))
	var p_boost:int=int(ap.get("boost_slot",-1))
	action("policy_nut",840,612,216,36,"策略·留养料："+("开" if p_nut else "关"),p_nut,15)
	action("policy_burn",1064,612,216,36,"策略·留火引爆："+("开" if p_burn else "关"),p_burn,15)
	action("policy_boost",1288,612,226,36,"分流目标："+("自动" if p_boost<0 else LabStore.SLOTS[p_boost]),p_boost>=0,15)
	# 编辑 1 根自改管路（第三层开放，同步至实战与六席收藏）
	_panel(836,662,678,120,Color("f3d8ad"),Color("e4c08b"),Color("9a6a3c"),7)
	write("自 改 管 路 （1 根）",852,690,18,INK,0,true)
	var cur_cl:Dictionary=lab.custom_link()
	if not lab.link_unlocked():
		write("击败骨钟首领 / 开放炼血熔炉后解锁替换 1 根管路",852,732,17,SEAL)
	else:
		var cl_desc:String="当前：默认躯干管路"
		if not cur_cl.is_empty():
			var ck:String=str(cur_cl.kind)
			cl_desc="当前生效：%s → %s · %s"%[LabStore.SLOTS[int(cur_cl.src)],LabStore.SLOTS[int(cur_cl.dst)],str(LabStore.LINK_KINDS[ck][0])]
		write(cl_desc,1502,690,15,TEAL if not cur_cl.is_empty() else NOTE,2)
		write(str(LabStore.LINK_KINDS[link_kind][1]),852,714,14,NOTE,0,false,646)
		action("link_src",848,728,124,40,"源:"+LabStore.SLOTS[link_src],false,15)
		action("link_dst",980,728,124,40,"终:"+LabStore.SLOTS[link_dst],false,15)
		action("link_kind",1112,728,154,40,str(LabStore.LINK_KINDS[link_kind][0]),false,14)
		action("link_apply",1274,728,122,40,"应用管路",true,15)
		action("link_clear",1404,728,98,40,"恢复默认",false,14)

func _work_render_data(index:int, use_snapshot:bool=false)->Dictionary:
	if index<0 or index>=lab.data.gallery.size() or lab.data.gallery[index]==null:return {}
	var body=lab.data.gallery[index]
	if use_snapshot and body.has("snapshot") and body.snapshot is Dictionary:
		var snap:Dictionary=body.snapshot
		var sp_raw:Array=snap.get("parts",[-1,-1,-1,-1,-1,-1])
		var sp_parts:=[-1,-1,4,6,7,-1]
		for s in 6:
			var pval:int=int(sp_raw[s]) if s<sp_raw.size() else -1
			if pval>=0:sp_parts[s]=pval
		var sp_fx:={}
		var raw_fx=snap.get("effects",{})
		if raw_fx is Dictionary:
			for k in raw_fx:
				sp_fx[int(k)]=raw_fx[k]
		return {
			"parts":sp_parts,
			"effects":sp_fx,
			"gene_seeds":snap.get("gene_seeds",{"frame":"","dermal":"","gland":""}),
			"aberration_tier":clampi(int(snap.get("aberration_tier",0)),0,3),
			"skeleton":str(snap.get("skeleton","humanoid")),
		}
	var w_parts=[-1,-1,4,6,7,-1]
	var w_fx={}
	var slot_settings=body.get("slot_settings",{})
	for s in 6:
		var sk:=str(s)
		var ref=str(body.slots.get(sk,""))
		if ref!="":
			var o=lab.organ(int(ref))
			if not o.is_empty():
				w_parts[s]=int(o.part)
				var ov:Dictionary=slot_settings.get(sk,{}) if (slot_settings is Dictionary and slot_settings.get(sk,{}) is Dictionary) else {}
				var fx=lab.organ_effects(o,s,ov)
				if ov.is_empty() and body.get("settings",{}) is Dictionary and body.settings.has(ref):
					var ch=body.settings[ref][0]
					if ch.has("3"):fx["branch"]=str(ch["3"])
					if ch.has("5"):fx["branch5"]=str(ch["5"])
					fx["instinct"]=str(body.settings[ref][1])
				w_fx[s]=fx
	var w_seeds=body.get("gene_seeds",{"frame":"","dermal":"","gland":""})
	var w_ab=clampi(int(body.get("aberration_tier",0)),0,3)
	var w_sk=str(body.get("skeleton","humanoid"))
	return {"parts":w_parts,"effects":w_fx,"gene_seeds":w_seeds,"aberration_tier":w_ab,"skeleton":w_sk}

func _draw_vessel(cx,y,w,h,active,empty):
	glow(Vector2(cx,y+h*.975),w*.78,Color("090806df"),.14)
	if active:glow(Vector2(cx,y+h*.5),w*.88,Color("ffca6d77"),1.85)
	var tint=Color("809a9c") if empty else Color.WHITE
	if vessel:
		draw_texture_rect_region(vessel,Rect2(cx-w*.5,y,w,h),Rect2(64,0,667,1983),tint)
	if not empty:
		glow(Vector2(cx,y+h*.074),w*.17,Color("7bfff4",.45+.18*sin(time*2)))
		glow(Vector2(cx,y+h*.84),w*.46,Color("51fae94e"),.26)

func _glass_light(cx,y,w,h,idx):
	# 水中折光叠在角色上方，气泡避开人脸。
	var left=cx-w*.427
	var right=cx+w*.427
	var top=y+h*.124
	var bottom=y+h*.862
	var sheen=Color("9dffea",.17+.035*sin(time*1.6+idx))
	var deep=Color("17adae12")
	draw_polygon(PackedVector2Array([Vector2(left,top),Vector2(right,top),Vector2(right,bottom),Vector2(left,bottom)]),PackedColorArray([sheen,deep,sheen,deep]))
	for b in 12:
		var u=fposmod(time*(.095+.024*(b%3))+b*.21+idx*.17,1.0)
		var offset=(.24+.12*sin(b*13.1+time*.8+idx))*(1 if b%2 else -1)
		var p=Vector2(cx+w*offset,lerpf(bottom,top,u))
		var r=w*(.005+.004*(b%3))
		var alpha=sin(PI*u)*.64
		ring(p,r,Color("aafaea",alpha),.8)
		disk(p-Vector2(.35,.42)*r,.38*r,Color(1,1,1,alpha))

func _draw_glass_tank(cx,y,w,h,idx,full,use_snapshot=true):
	var work=_work_render_data(idx,use_snapshot)
	var empty=work.is_empty()
	var selected=full and gallery_focus==idx
	var box=Rect2(cx-w*.5,y,w,h)
	var focus=selected or (full and box.has_point(mouse))
	_draw_vessel(cx,y,w,h,focus,empty)
	if not empty:
		var feet=Vector2(cx+w*.015,y+h*((.777 if full else .722)+.012*sin(time*1.5+idx*1.1)))
		var w_ab:int=int(work.get("aberration_tier",0))
		var w_press:float=[0.0,0.30,0.65,1.0][clampi(w_ab,0,3)]
		var pose={"skeleton":str(work.get("skeleton","humanoid")),"gene_seeds":work.gene_seeds,"aberration_tier":w_ab,"pressure":w_press,"mild_gore":mild_gore or blood_level<=0}
		var zoom=minf(w*.00192,h*.00112)
		if full and w_ab>0 and DisplayServer.get_name()!="headless":
			if not tank_rigs.has(idx):
				var trig:=AberrationRig.new(Vector2i(520,560),Vector2(260.0,450.0),true)
				add_child(trig)
				tank_rigs[idx]=trig
			var trig:Node2D=tank_rigs[idx]
			trig.configure(work.parts,zoom,time+idx*.7,Vector2(w*.5,-h*.35),pose,work.effects,AberrationDraw.shader_params_for_tier(w_ab))
			draw_texture(trig.get_processed_texture(),feet-trig.feet_offset)
		else:
			diver.draw(self,work.parts,feet,zoom,time+idx*.7,Vector2(cx+w*.5,y+h*.4),pose,work.effects)
		_glass_light(cx,y,w,h,idx)
	elif full:
		write("空  舱",cx,y+h*.5,22,Color("c2ddd5"),1,true)
	else:
		write("0%d"%(idx+1),cx,y+h*.5,15,Color("b3e3dbbb"),1)
	if not full:return
	var body=lab.data.gallery[idx] if idx<lab.data.gallery.size() else null
	var is_locked:bool=(body is Dictionary and bool(body.get("locked",false)))
	var missing:Array=lab.work_missing_slots(idx) if not empty else []
	var is_broken:bool=not missing.is_empty()
	var is_active_work:bool=(body is Dictionary and str(body.get("work_id",""))!="" and str(body.get("work_id",""))==str(lab.data.get("active_work_id","")) and not bool(lab.data.get("active_work_dirty",false)))
	if not empty:
		var badge_y=y+18
		if is_broken:
			cut(cx-58,badge_y,116,24,Color("5c1919e6"),Color("ff8a7a"),5)
			write("⚠ 待修复 · 缺%d"%missing.size(),cx,badge_y+17,13,Color("ffd4cc"),1)
		elif is_locked:
			cut(cx-46,badge_y,92,24,Color("3c2f14e6"),GOLD,5)
			write("已锁定",cx,badge_y+17,13,GOLD,1)
		elif is_active_work:
			cut(cx-46,badge_y,92,24,Color("0e3d38e6"),A,5)
			write("★ 出战中",cx,badge_y+17,13,A,1)
	buttons["gpick"+str(idx)]=box
	var base=y+h+8
	_plaque(cx-120,base,240,148,focus)
	if not empty:
		write("0%d · %s"%[idx+1,lab.work_name(idx)],cx,base+24,18,H if focus else P,1,false,216)
		var ms:Dictionary=body.get("milestones",{}) if body is Dictionary else {}
		var wins_n:int=int(ms.get("wins",0))
		var w_ab_lbl:int=int(work.get("aberration_tier",0))
		if is_broken:
			write("缺 %d 件 · 需修复后载入"%missing.size(),cx,base+45,14,Color("ff8a7a"),1,false,216)
		elif wins_n>0:
			var dz:String=str(ms.get("deepest_zone",""))
			var dz_short:String=str({"reef":"肉渠","bell":"骨钟","furnace":"熔炉","spire":"菌塔","chamber":"心室","endless":"无尽"}.get(dz,"深渊"))
			write("胜 %d 段 · 最深 %s"%[wins_n,dz_short],cx,base+45,14,Color("8fe3cb"),1,false,216)
		else:
			var dermal=LabStore.GENE_SEEDS.get(work.gene_seeds.get("dermal",""),{}).get("short","原生表皮")
			var sub_txt:String=str(dermal)+((" · "+LabStore.ABERRATION_NAMES[w_ab_lbl]) if w_ab_lbl>0 else "")
			write(sub_txt,cx,base+45,14,Color("ff9e92") if w_ab_lbl>=2 else Color("8fe3cb"),1,false,216)
		var organs=lab.work_label(idx).substr(7)
		if font.get_string_size(organs,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>214:
			organs=organs.left(14)+"…"
		write(organs,cx,base+65,13,P,1,false,214)
		if is_broken:
			action("grepair"+str(idx),cx-110,base+75,106,30,"修复缺件",true,14)
			action("ginspect"+str(idx),cx+4,base+75,106,30,"细看管理",false,14)
		else:
			action("wear"+str(idx),cx-110,base+75,70,30,"载入",false,14)
			action("weargo"+str(idx),cx-35,base+75,70,30,"出战",true,14)
			action("ginspect"+str(idx),cx+40,base+75,70,30,"细看",false,14)
		if idx>0:action("gmove_l_"+str(idx),cx-110,base+110,32,28,"‹",false,15)
		else:
			cut(cx-110,base+110,32,28,Color("1c282a88"),M,5)
			write("‹",cx-94,base+129,14,MUTED,1)
		action("glock"+str(idx),cx-74,base+110,52,28,"解锁" if is_locked else "锁席",is_locked,13)
		action("savework"+str(idx),cx-18,base+110,56,28,"确认" if overwrite==idx else ("已锁" if is_locked else "更新"),overwrite==idx,13)
		if idx<5:action("gmove_r_"+str(idx),cx+42,base+110,32,28,"›",false,15)
		else:
			cut(cx+42,base+110,32,28,Color("1c282a88"),M,5)
			write("›",cx+58,base+129,14,MUTED,1)
		action("gdel"+str(idx),cx+78,base+110,32,28,"删" if gallery_confirm_remove==idx else "×",gallery_confirm_remove==idx,13)
	else:
		write("0%d  /  待收藏"%(idx+1),cx,base+26,18,H if focus else P,1)
		write("保留当前器官、原貌与基因",cx,base+60,15,Color("b8d2c8"),1)
		action("savework"+str(idx),cx-106,base+88,212,40,"收藏当前身体",false,16)

func _zone_label_short(z:String) -> String:
	return {"reef":"Ⅰ 泄压肉渠","bell":"Ⅱ 骨钟工坊","furnace":"Ⅲ 炼血熔炉","spire":"Ⅳ 灵视菌塔","chamber":"Ⅴ 造物主心室","endless":"∞ 无尽深渊"}.get(z,"尚未出战")

func _draw_gallery_inspect(idx:int):
	var body=lab.data.gallery[idx] if idx>=0 and idx<lab.data.gallery.size() else null
	if not (body is Dictionary):
		gallery_inspect_idx=-1
		return
	if gallery_photo_mode:
		_draw_glass_tank(800,66,348,708,idx,false,gallery_view_snapshot)
		_plaque(470,792,660,72,true)
		write("0%d · %s   ·   %s"%[idx+1,lab.work_name(idx),"收藏原貌快照" if gallery_view_snapshot else "当前实时状态"],500,836,20,H)
		action("gphoto_toggle",952,806,158,44,"恢复界面 (Esc)",true,16)
		return
	_plaque(26,18,1548,75)
	write("六 席 细 看   /   0%d · %s"%[idx+1,lab.work_name(idx)],56,66,28,H,0,true,560)
	action("ginspect_prev",650,31,110,46,"‹ 上一席",false,16)
	action("ginspect_next",768,31,110,46,"下一席 ›",false,16)
	action("gphoto_toggle",888,31,134,46,"隐藏铭牌",false,16)
	action("ginspect_close",1032,31,150,46,"← 返回全景",true,17)
	action("tab_hub",1192,31,148,46,"基地长廊",false,17)
	action("tab_bag",1350,31,116,46,"手术台",false,17)
	action("home",1476,31,82,46,"主界面",false,16)
	# 左侧大型标本舱与原貌/实时切换
	action("gview_snap",84,112,184,38,"收藏原貌快照",gallery_view_snapshot,16)
	action("gview_live",276,112,184,38,"当前实时预览",not gallery_view_snapshot,16)
	_draw_glass_tank(272,162,312,642,idx,false,gallery_view_snapshot)
	write("原貌保持收藏瞬间样貌，不随升级/缺件改变" if gallery_view_snapshot else "实时读取当前仓库实物与接驳位阶级",272,824,14,Color("b8d2c8"),1)
	# 右侧管理与战绩面板
	_plaque(516,112,1054,714,true)
	var is_locked:bool=bool(body.get("locked",false))
	var rev:int=int(body.get("revision",1))
	var wid:String=str(body.get("work_id",""))
	var created:String=str(body.get("created_at",""))
	var meta_txt:String="v%d  ·  %s  ·  收藏于 %s%s"%[rev,wid,created,"  ·  🔒 已锁定" if is_locked else ""]
	write(lab.work_name(idx),546,154,28,H,0,true,420)
	write(meta_txt,1542,152,16,GOLD if is_locked else Color("b8d2c8"),2)
	# 改名与展位管理栏
	if gallery_renaming:
		cut(544,170,420,38,Color("061317f5"),H,6)
		write(gallery_rename_buf+"|",558,196,20,P,0,false,392)
		action("grename_commit",976,170,174,38,"确认保存 (Enter)",true,15)
		action("grename_cancel",1160,170,126,38,"取消 (Esc)",false,15)
	else:
		action("grename_start",544,170,120,38,"键盘改名",false,15)
		action("grename_roll",672,170,112,38,"随机雅名",false,15)
		if idx>0:action("gmove_l_"+str(idx),794,170,86,38,"← 左移",false,15)
		else:
			cut(794,170,86,38,Color("1c282a88"),M,5)
			write("← 左移",837,195,14,MUTED,1)
		if idx<5:action("gmove_r_"+str(idx),888,170,86,38,"右移 →",false,15)
		else:
			cut(888,170,86,38,Color("1c282a88"),M,5)
			write("右移 →",931,195,14,MUTED,1)
		action("glock"+str(idx),984,170,122,38,"解除锁定" if is_locked else "锁定席位",is_locked,15)
		action("savework"+str(idx),1116,170,124,38,"确认覆盖" if overwrite==idx else ("已锁定" if is_locked else "更新此作"),overwrite==idx,15)
		action("gdel"+str(idx),1250,170,132,38,"确认移出" if gallery_confirm_remove==idx else "移出展馆",gallery_confirm_remove==idx,15)
	var missing:Array=lab.work_missing_slots(idx)
	var sec_y:int=222
	if not missing.is_empty():
		var rep_h:int=54+mini(missing.size(),3)*44
		cut(544,sec_y,998,rep_h,Color("381715eb"),Color("ff8a7a"),8)
		write("⚠ 缺件待修复（%d 槽）· 禁止静默替换，请选择替代件、留空或标记追猎"%missing.size(),562,sec_y+30,17,Color("ffd4cc"))
		action("grepair_auto_"+str(idx),1296,sec_y+8,232,34,"按推荐一键修复",true,15)
		for mi in mini(missing.size(),3):
			var m:Dictionary=missing[mi]
			var ry:int=sec_y+50+mi*44
			var s_idx:int=int(m.slot)
			write("%s · 原「%s」缺失"%[LabStore.SLOTS[s_idx],str(m.orig_name)],562,ry+23,16,P,0,false,266)
			var cands:Array=m.candidates
			for ci in mini(cands.size(),2):
				var cuid:int=int(cands[ci])
				var co:Dictionary=lab.organ(cuid)
				var clbl:String="换:%s"%LabStore.Registry.short_of(int(co.part))
				action("grepair_slot_%d_%d_%d"%[idx,s_idx,cuid],838+ci*166,ry,158,34,clbl,ci==0,14)
			if cands.is_empty():
				write("仓库无同槽件",842,ry+23,15,Color("ff9e92"))
			action("grepair_slot_%d_%d_empty"%[idx,s_idx],1176,ry,92,34,"留空此槽",false,14)
			var op:int=int(m.orig_part)
			if op>=0:
				var hunted:bool=(int(lab.data.hunt)==op)
				action("grepair_hunt_%d"%op,1276,ry,152,34,"✓ 已追猎" if hunted else "标记追猎原件",hunted,14)
		sec_y+=rep_h+14
	else:
		cut(544,sec_y,998,58,Color("0f2d30dd"),A,8)
		write("作品配装完好 · 载入将复制方案到工坊工作身体，六席原作保持不变",562,sec_y+36,17,Color("b8e5dc"))
		action("wear"+str(idx),1116,sec_y+8,186,42,"载入工坊",false,16)
		action("weargo"+str(idx),1314,sec_y+8,214,42,"切换并出战",true,16)
		sec_y+=72
	# 六槽对照 + 原貌差异
	var mid_h:int=214
	cut(544,sec_y,488,mid_h,Color("08191fe0"),M,7)
	write("六 槽 构 筑 明 细",562,sec_y+26,17,H,0,true)
	var snap:Dictionary=body.get("snapshot",{}) if body.get("snapshot") is Dictionary else {}
	var snap_p:Array=snap.get("parts",[-1,-1,-1,-1,-1,-1])
	var snap_s:Array=snap.get("sockets",[0,0,0,0,0,0])
	var gslots:Dictionary=body.get("slots",{})
	for s in 6:
		var sy:int=sec_y+54+s*25
		var ref:=str(gslots.get(str(s),""))
		var cur_txt:String="素体"
		var cur_col:Color=MUTED
		if ref!="":
			var o:=lab.organ(int(ref))
			if o.is_empty():
				var op2:int=int(snap_p[s]) if s<snap_p.size() else -1
				cur_txt=(LabStore.Registry.short_of(op2) if op2>=0 else "器官")+"（缺失）"
				cur_col=Color("ff8a7a")
			else:
				cur_txt=lab.organ_display_name(o)
				cur_col=P
		var st_old:int=int(snap_s[s]) if s<snap_s.size() else 0
		var st_cur:int=int(lab.data.sockets[s]) if s<lab.data.sockets.size() else 0
		var tier_s:String=("+%d → +%d"%[st_old,st_cur]) if st_cur!=st_old else "+%d"%st_cur
		write("%s  ·  %s"%[LabStore.SLOTS[s],cur_txt],562,sy,15,cur_col,0,false,320)
		write(tier_s,1014,sy,14,GOLD if st_cur>st_old else Color("9db7b2"),2)
	cut(1046,sec_y,496,mid_h,Color("08191fe0"),M,7)
	write("原 貌 快 照 vs 当 前 变 化",1064,sec_y+26,17,H,0,true)
	var diffs:Array=lab.work_diff_from_snapshot(idx)
	if diffs.is_empty():
		write("当前实物、阶级与收藏原貌完全一致。",1064,sec_y+62,15,Color("8fe3cb"))
	else:
		for di in mini(diffs.size(),6):
			write("· "+str(diffs[di]),1064,sec_y+56+di*25,14,Color("ffd79a"),0,false,462)
	sec_y+=mid_h+14
	# 历史战绩回放
	var ms_h:int=maxi(110,814-sec_y)
	cut(544,sec_y,998,ms_h,Color("08191fe0"),G,7)
	var ms:Dictionary=body.get("milestones",{}) if body.get("milestones") is Dictionary else {}
	var dz_lbl:String=_zone_label_short(str(ms.get("deepest_zone","")))
	var fb_lbl:String=str(ms.get("first_boss",""))
	if fb_lbl=="":fb_lbl="无"
	write("历 史 战 绩 回 放",562,sec_y+26,17,H,0,true)
	write("胜段 %d   ·   首领击杀 %d   ·   最深抵达 %s   ·   首胜首领：%s"%[int(ms.get("wins",0)),int(ms.get("boss_kills",0)),dz_lbl,fb_lbl],1526,sec_y+26,15,A,2)
	var hist:Array=ms.get("history",[]) if ms.get("history") is Array else []
	if hist.is_empty():
		write("尚无正式出战战绩 · 载入或切换此作品出战通关后自动记入（试穿与靶场不计）。",562,sec_y+62,15,Color("9db7b2"))
	else:
		var max_rows:int=mini(hist.size(),maxi(1,int((ms_h-44)/24)))
		for hi in max_rows:
			var hrec:Dictionary=hist[hi]
			var hz:=_zone_label_short(str(hrec.get("zone","reef")))
			var hd:=int(hrec.get("depth",1))
			var hp_lbl:String=("无尽 %d 层"%hd) if str(hrec.get("zone",""))=="endless" else ["","常压","加压","超压","禁忌"][clampi(hd,1,4)]
			var hb:=str(hrec.get("boss",""))
			var line:String="%s  ·  %s（%s） ·  击破 %s  [v%d]"%[str(hrec.get("date","")),hz,hp_lbl,hb if hb!="" else "段尾首领",int(hrec.get("rev",1))]
			write(line,562,sec_y+56+hi*24,14,P if hi==0 else Color("b8d2c8"),0,false,960)

func draw_gallery_full():
	_load_hub_art()
	if conservatory:draw_texture_rect(conservatory,Rect2(-540,0,2700,900),false,Color("5b7777"))
	rect(0,0,1600,900,Color("051c22a5"))
	glow(Vector2(800,310),1080,Color("32897d57"),.51)
	if gallery_inspect_idx>=0:
		_draw_gallery_inspect(gallery_inspect_idx)
		if not gallery_photo_mode:
			var ihint="Esc 返回全景 · ← / → 切换席位 · 原貌快照不随后续升阶或缺件变动"
			txt(notice.get_slice("\n",0) if notice!="" else ihint,800,865,17,H if notice!="" else P,1)
		return
	_plaque(26,18,1548,75)
	write("六 席 玻 璃 展 馆",56,67,32,H,0,true)
	var occupied=lab.data.gallery.filter(func(body):return body!=null).size()
	write("收藏  %02d / 06"%occupied,384,63,19,P)
	action("tab_hub",1030,31,148,46,"← 基地长廊",false,18)
	action("tab_bag",1188,31,132,46,"手术台",false,18)
	action("tab_seeds",1330,31,124,46,"基因手术",false,18)
	action("home",1464,31,88,46,"主界面",false,17)
	for i in 6:
		_draw_glass_tank(165+i*254,110,248,552,i,true,true)
	var hint="点击「细看」可改名、对照原貌/实时、查看战绩与修复缺件；下排可左右排序、锁席或移出。"
	txt(notice.get_slice("\n",0) if notice!="" else hint,800,861,17,H if notice!="" else P,1)

func _draw_hub_top_bar():
	_plaque(20,16,1560,68)
	write("圣 骸 温 室 基 地",44,61,28,H,0,true)
	action("hubgo_gallery",310,28,142,44,"六席玻璃展馆",false,16)
	action("hubgo_bench",460,28,132,44,"手术改造台",false,16)
	action("tab_seeds",600,28,116,44,"基因手术",false,16)
	action("hubgo_culture",724,28,128,44,"培养与杂交",false,16)
	action("tab_forge",860,28,116,44,"工坊合成",false,16)
	action("tab_hunt",984,28,116,44,"追猎 · 克隆",false,16)
	action("try",1108,28,116,44,"自由试穿",false,16)
	action("hubgo_shaft",1232,28,196,44,"深潜升降井 · 出战",true,17)
	action("home",1436,28,124,44,"主界面",false,16)

func _next_step()->Array:
	if int(lab.data.boss_wins)==0:return ["先通过司闸官破拆试炼，解锁肉渠","dive","前往试炼"]
	if lab.gift_ready():return ["领取首胜赠礼，免费提升接驳位至 +3","tab_grow","前往蜕变"]
	var parts=lab.circuit_parts()
	for o in lab.data.organs:
		var slot=LabStore.part_slot(int(o.part))
		if slot>=0 and slot<6 and parts[slot]<0:
			return ["仓库里有可装入%s的器官，选中后装备"%LabStore.SLOTS[slot],"tab_bag","打开仓库"]
	for i in 6:
		var cost=lab.upgrade_cost(i)
		if parts[i]>=0 and int(lab.data.sockets[i])<lab.tier_cap() and cost>=0 and cost<=int(lab.data.nutrition):
			return ["营养液足够，花 %d 点可提升%s接驳位"%[cost,LabStore.SLOTS[i]],"tab_grow","前往蜕变"]
	if not lab.growth_active() and parts.max()>=0:return ["选择已装备的器官放入活性槽，积累本能","tab_active","前往本能"]
	if int(lab.data.hunt)<0:return ["标记想要的器官，下潜选路时查看追猎标记","tab_hunt","前往追猎"]
	return ["已标记追猎目标，前往仓库确认配装后下潜","tab_bag","查看配装"]

func draw_hub():
	_load_hub_art()
	var ox=-hub_cam_x
	# 背景移动 1100 像素，设施随地面移动 2000 像素。
	if conservatory:
		draw_texture_rect(conservatory,Rect2(ox*.55,0,2700,900),false,Color("e7edeb"))
	var shade=Color("0b1a2473")
	var clear=Color("0b1a2400")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1600,0),Vector2(1600,900),Vector2(0,900)]),PackedColorArray([clear,clear,shade,shade]))
	for i in 6:
		var tx=ox+155+i*130
		if tx>-80 and tx<1680:_draw_glass_tank(tx,343,131,346,i,false)
	var bx=ox+1380
	if stations and bx>-270 and bx<1870:
		glow(Vector2(bx,686),330,Color("1a0f0adf"),.14)
		draw_texture_rect_region(stations,Rect2(bx-235,281,470,409),Rect2(0,192,962,832))
		glow(Vector2(bx-85,372),89,Color("ffdb7580"),.64)
	var cx=ox+2280
	if cx>-250 and cx<1850:
		var curs=lab.active_cultures()
		for k in 2:
			var vx=cx-107+k*214
			_draw_vessel(vx,241,199,447,k<curs.size(),k>=curs.size())
			if k<curs.size():
				var c=curs[k]
				OrganDraw.draw_organ(self,c.appearance,Vector2(vx,445+sin(time+k)*6),.5,0.0,time+k,.35)
				_glass_light(vx,241,199,447,k)
				txt("%d / %d"%[int(c.progress),int(c.target)],vx,585,18,H,1)
			else:
				write("空闲培养舱 %d"%(k+1),vx,461,16,P,1)
	var sx=ox+3140
	if stations and sx>-200 and sx<1800:
		glow(Vector2(sx,683),210,Color("0a0907df"),.18)
		draw_texture_rect_region(stations,Rect2(sx-136,171,272,522),Rect2(1002,0,534,1024))
		glow(Vector2(sx,391),116,Color("72ffe9",.28+.12*sin(time*2)))
	for i in 44:
		var p=Vector2(fposmod(ox*.74+i*137+sin(time+i)*14,1660)-30,730-fposmod(i*121+time*(9+i%17),644))
		glow(p,8+i%5,Color(1,.78,.32,.43))
		disk(p,1.6,Color(H,.8))
	var hero_screen_x=ox+hub_x
	var hero_pose={"mirror":hub_facing<0,"skeleton":lab.current_skeleton(),"walk":hub_stride,"walk_phase":hub_walk_phase,"gene_seeds":lab.data.get("gene_seeds",{}),"pustules":4,"aberration_tier":lab.aberration_tier(),"mild_gore":mild_gore or blood_level<=0}
	glow(Vector2(hero_screen_x,753),220,Color("20140dcc"),.16)
	glow(Vector2(hero_screen_x,525),245,Color("09232580"),1.25)
	diver.draw(self,lab.preset_parts(),Vector2(hero_screen_x,752),.75,time,Vector2(hero_screen_x+hub_facing*220,540),hero_pose,lab.combat_effects())
	var near=_nearest_hub_zone()
	for z in HUB_ZONES:
		var zx=ox+float(z.x)
		if zx<-180 or zx>1780:continue
		var is_near=near.get("id","")==z.id
		_plaque(zx-177,124,354,78,is_near)
		write(z.name,zx,157,23,H if is_near else P,1)
		write(z.sub,zx,184,15,Color("c1ddd1"),1,false,319)
		if is_near:
			action(z.action,zx-98,210,196,39,"E  ·  进入设施",true,17)
		else:
			buttons["sign_"+z.id]=Rect2(zx-177,124,354,78)
	_plaque(24,820,1552,60)
	var step=_next_step()
	write("下一步",50,858,18,H,0,true)
	write(step[0],126,858,18,P,0,false,468)
	action("guide_next",606,829,144,42,step[2],true,17)
	write("A / D 移动   ·   E 进入",778,858,16,P)
	if ReportUI.valid(lab.data.get("last_review")):action("review",992,829,166,42,"上场战报  R",false,17)
	write("营养液  %d     ·     %s"%[lab.data.nutrition,{"reef":"Ⅰ 泄压肉渠","bell":"Ⅱ 骨钟工坊","furnace":"Ⅲ 炼血熔炉","spire":"Ⅳ 灵视菌塔","chamber":"Ⅴ 造物主心室","endless":"∞ 无尽深渊"}.get(str(lab.data.get("dive_zone","reef")),"Ⅰ 泄压肉渠")],1546,857,18,GOLD,2)
	_draw_hub_top_bar()

func draw_hybrid():
	heading("活 体 试 样","首拆登记后可试用 12 秒。借用标准母体，不扣费、不入库。")
	for i in 4:
		var y=242+i*99
		var key=str(i)
		var part=[1,2,9,3][i]
		var known=lab.data.genes.has(key)
		write(["血镰螺旋钻","换壳闸盾","雾囊跳足","修复腺体"][i],839,y+30,23,INK,0,true)
		write(["进水口 · 螳臂","剥壳浅滩 · 蟹壳","毒囊池 · 毒囊","母虫 · 腺体"][i],839,y+65,18,NOTE)
		write("研究 %d  ·  %s"%[lab.data.research.get(key,0),"已登记" if known else "未拆下"],1060,y+31,18,SEAL)
		if known and i<3:action("trial"+key,1255,y,248,48,"试用 · "+["收钻追加流血","蜕壳挡下一击","落地腐蚀雾"][i],true,18)
		if i in [0,2,3]:
			var n=lab.samples_of(part)
			var need=12 if i==3 else 6
			action("clone"+str(part),1070,y+47,432,41,"克隆%s   %d/%d  ·  %d 营养液"%[LabStore.part_name(part),n,need,lab.clone_cost()],n>=need,17)
		else:write("蟹壳样本计入锯盾克隆进度",1060,y+77,17,NOTE)
	action("tab_culture",840,659,340,56,"进入培养台 · 基因融合",true,20)
	action("tab_wall",1195,659,310,56,"12 件螺旋颚对照墙",false,19)

func draw_culture():
	heading("实 验 培 养 台","母体定骨架，供体给副动作，可选第三基因只改外层外观。")
	var await_p=lab.awaiting_culture()
	if not await_p.is_empty():
		var rec=OrganGen.recipe(str(await_p.recipe_id))
		write("异常胚胎成熟 · 请选择最终定型（%s）"%rec.name,1174,252,22,SEAL,1,true)
		var stable_app=await_p.appearance.duplicate(true)
		stable_app["grade"]="stable"
		cut(840,275,320,280,Color("c78a4628"),NOTE,8)
		write("稳定版 · 无副作用",1000,304,19,INK,1,true)
		OrganDraw.draw_organ(self,stable_app,Vector2(1000,408),1.05,0.0,time,.32)
		write(OrganGen.summary_text(stable_app),1000,518,15,NOTE,1,false,295)
		action("cab_%s:0"%await_p.project_id,860,570,280,50,"确认稳定版入库",false,19)
		cut(1188,275,320,280,Color("9d351e22"),SEAL,8)
		write("异常版 · 高变体演出",1348,304,19,SEAL,1,true)
		OrganDraw.draw_organ(self,await_p.appearance,Vector2(1348,408),1.05,0.0,time,.48)
		write(OrganGen.summary_text(await_p.appearance),1348,518,15,SEAL,1,false,295)
		action("cab_%s:1"%await_p.project_id,1208,570,280,50,"确认异常版入库",true,19)
		action("tab_hybrid",840,664,210,48,"返回活体试样",false,18)
		return
	var rids=OrganGen.recipe_ids()
	for i in rids.size():
		var rid=rids[i]
		var rec=OrganGen.recipe(rid)
		var ok=lab.recipe_unlocked(rid)
		var col_i=i%3
		var row_i=int(i/3)
		action("crec_"+rid,836+col_i*226,224+row_i*42,218,36,rec.name+("" if ok else " (未解锁)"),culture_recipe==rid,15)
	var rec=OrganGen.recipe(culture_recipe)
	var rec_ok=lab.recipe_unlocked(culture_recipe)
	var ph=null if culture_ph_id=="" else {"id":culture_ph_id,"strength":culture_ph_strength}
	var samples=OrganGen.preview_samples(culture_recipe,ph)
	var preview_app=samples[culture_preview_idx%samples.size()] if not samples.is_empty() else {}
	cut(836,310,356,192,Color("211713eb"),GOLD,9)
	write("可能外形 %d / 3 · 预览不扣费"%[culture_preview_idx+1],1014,334,15,GOLD,1)
	OrganDraw.draw_organ(self,preview_app,Vector2(1014,410),0.96 if rec.part==0 else 1.15,0.0,time,.36)
	write(OrganGen.summary_text(preview_app),1014,488,13,P,1,false,338)
	for i in 3:
		action("cpre_"+str(i),836+i*121,508,113,32,"样貌 %d"%(i+1),culture_preview_idx==i,14)
	# 右侧三栏信息：必继 / 概率与畸变液催化 / 第三表型 / 脐带塑形
	write("必定继承：%s + %s"%[rec.mother,rec.sub_name],1208,324,16,INK,0,true,305)
	write(rec.sub_desc if rec_ok else ("解锁条件："+str(rec.get("unlock_hint","登记对应基因后开放"))),1208,348,14,NOTE if rec_ok else SEAL,0,false,305)
	var is_tut=not bool(lab.data.culture_tutorial_used)
	var use_fluid:int=0 if is_tut else culture_fluid
	write("品级概率：" + OrganGen.grade_summary_text(culture_recipe,is_tut,use_fluid),1208,374,14,SEAL,0,false,305)
	var fl_cnt:int=lab.catalyst_count("aberrant_fluid")
	write("畸变液(%d)："%fl_cnt,1208,405,14,INK)
	if is_tut:
		write("教学稳定 100%，不消耗畸变液",1296,405,13,NOTE)
	else:
		for fd in 3:
			var flbl=["不加","+1份","+2份"][fd]
			action("cfluid_%d"%fd,1296+fd*70,384,64,28,flbl,culture_fluid==fd,13)
	write("第三表型（仅改外观，无战斗加成）：",1208,430,14,INK)
	action("cph_none",1208,438,56,28,"无",culture_ph_id=="",13)
	var crab_ok=lab.phenotype_unlocked("crab_shell")
	var tox_ok=lab.phenotype_unlocked("toxic_veins")
	var hand_ok=lab.phenotype_unlocked("clinging_hands")
	var face_ok=lab.phenotype_unlocked("face_relief")
	action("cph_crab_shell:subtle",1268,438,76,28,"蟹壳·轻" if crab_ok else "蟹壳",culture_ph_id=="crab_shell" and culture_ph_strength=="subtle",12)
	action("cph_crab_shell:bold",1348,438,76,28,"蟹壳·明" if crab_ok else "蟹壳",culture_ph_id=="crab_shell" and culture_ph_strength=="bold",12)
	action("cph_toxic_veins:bold",1428,438,78,28,"毒脉·明" if tox_ok else "毒脉",culture_ph_id=="toxic_veins",12)
	action("cph_clinging_hands:subtle",1208,470,96,28,"攀附手·轻" if hand_ok else "攀附手",culture_ph_id=="clinging_hands" and culture_ph_strength=="subtle",12)
	action("cph_clinging_hands:bold",1308,470,96,28,"攀附手·明" if hand_ok else "攀附手",culture_ph_id=="clinging_hands" and culture_ph_strength=="bold",12)
	action("cph_face_relief:bold",1408,470,98,28,"沉睡人面" if face_ok else "人面",culture_ph_id=="face_relief",12)
	write("脐带塑形（每波首达 +5，3 波显纹）：",1208,512,14,INK)
	var umbs=[["none","无"],["break","破拆"],["burn","灼烧"],["bleed","流血"],["block","格挡"]]
	for i in umbs.size():
		var ukey=umbs[i][0]
		var active_u=(culture_umbilical=="" and ukey=="none") or culture_umbilical==ukey
		action("cumb_"+ukey,1208+i*60,520,56,28,umbs[i][1],active_u,13)
	var curs=lab.active_cultures()
	var max_slots=lab.culture_slots()
	if not curs.is_empty():
		var w_each=670 if curs.size()==1 and max_slots==1 else 328
		for ci in curs.size():
			var cur=curs[ci]
			var crec=OrganGen.recipe(str(cur.recipe_id))
			var cx=836+ci*342
			cut(cx,560,w_each,84,Color("102e28f2"),GOLD,8)
			write("舱%d · %s %d/%d"%[ci+1,crec.name,int(cur.progress),int(cur.target)],cx+16,594,17 if w_each<400 else 19,GOLD,0,false,w_each-30)
			var pct=clampf(float(cur.progress)/maxf(1.0,float(cur.target)),0.0,1.0)
			rect(cx+16,612,w_each-32,14,Color("0a1916"))
			rect(cx+16,612,(w_each-32)*pct,14,Color("5ec4aa"))
		if curs.size()<max_slots:
			var cost=lab.culture_cost()
			var fl_tag:String=(" + %d畸变液"%use_fluid) if use_fluid>0 else ""
			action("cstart",836+342,568,328,68,"开启 2 号舱（%d 营养液%s）"%[cost,fl_tag],true,17)
	else:
		var cost=lab.culture_cost()
		var fl_tag:String=(" + %d 畸变液"%use_fluid) if use_fluid>0 else ""
		var btn_txt="开始教学培养（免费 · 70 进度）" if cost==0 else "开始培养（营养液 %d%s · 240 进度 · %d/%d 舱）"%[cost,fl_tag,curs.size(),max_slots]
		action("cstart",836,568,670,58,btn_txt,true,20)
	if 28 in lab.circuit_parts():
		var selected:=lab.selected_embryo()
		var label:="空舱" if selected.is_empty() else "%d 号舱 ×3"%(curs.find(selected)+1)
		action("carrier",1307,660,202,48,"背囊 · "+label,not selected.is_empty(),16)
	action("tab_hybrid",836,660,210,48,"返回活体试样",false,18)
	action("tab_wall",1060,660,235,48,"12 件螺旋颚对照墙",false,18)
	var off_rep:String=str(lab.data.get("last_offline_report",""))
	write(off_rep if off_rep!="" else "离线补时：离线每 3 分钟 +1 胚胎进度（单次上限 +60，保留最后 1 点待战后揭晓）",836,736,14,TEAL if off_rep!="" else NOTE,0,false,674)

func draw_wall():
	heading("同 配 方 轮 廓 对 照 墙","12 件「噬岩螺旋颚」稳定档个体：关闭颜色后仍可凭轮廓区分不同个体。")
	if wall_samples.is_empty():rebuild_wall()
	for i in wall_samples.size():
		var col=i%4
		var row=i/4
		var x=836+col*169
		var y=228+row*140
		cut(x,y,161,132,Color("1c1918f0") if wall_mono else Color("241a14eb"),NOTE,7)
		var app=wall_samples[i].duplicate(true)
		if wall_mono:
			app["palette"]="abyss"
		OrganDraw.draw_organ(self,app,Vector2(x+76,y+58),.48,0.0,time+i*.3,.35)
		write("#%02d %s"%[i+1,OrganGen.JAW_NAMES.get(str(app.jaw),"")],x+80,y+118,14,P,1)
	action("wall_reroll",836,660,220,48,"重新生成 12 件",true,18)
	action("wall_mono",1070,660,220,48,"恢复局部配色" if wall_mono else "统一色板检视轮廓",false,17)
	action("tab_culture",1304,660,202,48,"返回培养台",false,18)

func draw_forge():
	heading("工 坊 合 成 与 改 造 台","蓝图制作 · 研究复造 · 词缀洗练 · 阵营转系 · 基因提纯 · 混沌缝合")
	# 顶部 6 种触媒库存栏
	var cat_keys=["blood_crystal","rot_gland","ember_slag","frost_core","ichor_gold","aberrant_fluid"]
	var cat_short={"blood_crystal":"血晶","rot_gland":"脓腺","ember_slag":"炉渣","frost_core":"霜核","ichor_gold":"金膏","aberrant_fluid":"畸变液"}
	for ci in cat_keys.size():
		var ck:String=cat_keys[ci]
		var cnt:int=lab.catalyst_count(ck)
		var cx:float=832.0+float(ci)*115.0
		cut(cx,226,110,30,Color("183834") if forge_cat==ck else Color("dfba80"),GOLD if forge_cat==ck else NOTE,5)
		write("%s %d"%[cat_short[ck],cnt],cx+55.0,247,15,H if forge_cat==ck else INK,1)
		buttons["forge_cat_"+ck]=Rect2(cx,226,110,30)
	# 5 个改造台子页按钮
	var fviews=[["bp","蓝图/研究"],["reroll","词缀洗练"],["faction","阵营转系"],["purify","基因提纯"],["chaos","混沌缝合"]]
	for fi in fviews.size():
		action("fview_"+fviews[fi][0],832+fi*138,264,132,36,fviews[fi][1],fview==fviews[fi][0],15)
	if fview=="bp":
		var items:Array=[]
		var bp_ids:Array=LabStore.Registry.BLUEPRINTS.keys()
		bp_ids.sort()
		for pid in bp_ids:
			items.append({"kind":"bp","part":int(pid)})
		for rpid in lab.data.get("claimed_research",[]):
			items.append({"kind":"res","part":int(rpid)})
		var per_p:int=4
		var total_p:int=maxi(1,ceili(float(items.size())/float(per_p)))
		forge_page=clampi(forge_page,0,total_p-1)
		for idx in range(forge_page*per_p,mini((forge_page+1)*per_p,items.size())):
			var it:Dictionary=items[idx]
			var pid:int=int(it.part)
			var y:int=310+(idx%per_p)*92
			cut(832,y,686,84,Color("ffedc7"),NOTE,7)
			diver.icon(self,pid,Vector2(878,y+42),56)
			write(LabStore.part_name(pid),920,y+30,20,INK,0,true,280)
			if it.kind=="bp":
				var chk:Dictionary=lab.can_craft_blueprint(pid)
				var bp:Dictionary=LabStore.Registry.BLUEPRINTS[pid]
				var route_bp:Dictionary=lab.part_source_route(pid)
				write(str(bp.get("desc","固定蓝图")) if bool(chk.ok) else str(chk.reason),920,y+62,15,TEAL if bool(chk.ok) else SEAL,0,false,385)
				if not bool(chk.ok) and not (route_bp.get("research_missing",[]) as Array).is_empty():
					action("goto_src_%d"%pid,1322,y+20,182,44,str(route_bp.action_label),false,14)
				elif not bool(chk.ok) and str(chk.get("missing_catalyst",""))!="":
					var mcid:String=str(chk.get("missing_catalyst",""))
					action("goto_cat_"+mcid,1322,y+20,182,44,"去刷"+str(cat_short.get(mcid,mcid)),false,15)
				else:
					action("craft_bp_%d"%pid,1322,y+20,182,44,"合成蓝图",bool(chk.ok),16)
			else:
				write("章节研究已解锁 · 消耗 2 份本章触媒复造",920,y+62,15,TEAL,0,false,385)
				action("recraft_%d"%pid,1322,y+20,182,44,"触媒复造",true,16)
		if forge_page>0:action("fp_prev",832,684,110,38,"上一页",false,16)
		write("第 %d / %d 页"%[forge_page+1,total_p],1000,709,17,NOTE,1)
		if forge_page+1<total_p:action("fp_next",1060,684,110,38,"下一页",false,16)
	elif fview=="reroll":
		var pr=lab.data.get("pending_reroll",{})
		if pr is Dictionary and not pr.is_empty():
			var ro:=lab.organ(int(pr.uid))
			write("词缀洗练结果 · 请二选一（%s）"%lab.organ_display_name(ro),1174,352,23,SEAL,1,true)
			var old_t:String=str(pr.get("old_trait",""))
			var new_t:String=str(pr.get("new_trait",""))
			var old_n:String=str(LabStore.TRAITS.get(old_t,["无","无词缀"])[0])
			var new_n:String=str(LabStore.TRAITS.get(new_t,["无",""])[0])
			cut(848,386,312,180,Color("ffedc7"),NOTE,8)
			write("原词缀："+old_n,1004,432,22,INK,1,true)
			write(str(LabStore.TRAITS.get(old_t,["","无先天词缀"])[1]),1004,478,16,NOTE,1,false,280)
			action("forge_reroll_keep",878,510,252,44,"保留原词缀",false,17)
			cut(1188,386,312,180,Color("dff4eb"),TEAL,8)
			write("新词缀："+new_n,1344,432,22,TEAL,1,true)
			write(str(LabStore.TRAITS.get(new_t,["",""])[1]),1344,478,16,TEAL,1,false,280)
			action("forge_reroll_accept",1218,510,252,44,"应用新词缀",true,17)
		else:
			var o:=selected()
			if o.is_empty():
				write("请先在「仓库」选中要洗练词缀的器官。",1174,420,22,NOTE,1)
			else:
				write("当前选中："+organ_line(o),1174,354,22,INK,1,true)
				write("点击上方触媒条选择投入触媒（需骨钟首胜 · 消耗 1 触媒 + 4 营养液）",1174,394,16,NOTE,1)
				write("当前选择触媒：%s（库存 %d）"%[cat_short.get(forge_cat,forge_cat),lab.catalyst_count(forge_cat)],1174,434,19,TEAL,1)
				var can_rr:bool=(int(lab.data.get("bell_wins",0))>0 and lab.catalyst_count(forge_cat)>=1 and int(lab.data.nutrition)>=4)
				action("forge_reroll",980,476,388,56,"开始词缀洗练（新旧二选一）",can_rr,20)
	elif fview=="faction":
		var o:=selected()
		if o.is_empty():
			write("请先在「仓库」选中要转系的器官。",1174,420,22,NOTE,1)
		else:
			write("当前选中："+lab.organ_display_name(o)+"  ·  当前阵营："+str(LabStore.FACTION_VARIANTS.get(str(o.get("faction_variant","wild")),["野生"])[0]),1174,342,20,INK,1,true)
			write("需熔炉首胜 · 消耗 3 份对应触媒 + 6 营养液（替换上次阵营改造）",1174,376,16,NOTE,1)
			var f_rows=[["blood_crystal","渎神堕化","heretic_lab"],["rot_gland","腐生庭园","rot_garden"],["ember_slag","黄铜修会","brass_order"],["frost_core","深海异族","deep_abyss"],["ichor_gold","白骨圣庭","bone_court"]]
			for ri in f_rows.size():
				var cid:String=f_rows[ri][0]
				var y:int=396+ri*64
				var cnt:int=lab.catalyst_count(cid)
				var ok_c:bool=(int(lab.data.get("furnace_wins",0))>0 and cnt>=3 and int(lab.data.nutrition)>=6)
				cut(832,y,686,56,Color("ffedc7"),NOTE,7)
				write("%s（%s %d/3）"%[f_rows[ri][1],cat_short[cid],cnt],854,y+35,19,INK)
				action("forge_faction_"+cid,1318,y+8,184,40,"转系改造",ok_c,16)
	elif fview in ["purify","chaos"]:
		var is_p:bool=(fview=="purify")
		write(("基因提纯：勾选 3 件同槽同品质非紫冗余件 + 2 份普通触媒（白→蓝→紫）" if is_p else "混沌缝合：勾选 2–3 件不同生态冗余件 + 1 份禁忌畸变液（合成紫品质跨系副机制）"),1174,328,16,NOTE,1,false,680)
		var cands:Array=[]
		var counts:=lab.organ_counts()
		for o in lab.data.organs:
			var uid:int=int(o.uid)
			if lab.is_organ_protected(uid,counts):continue
			if is_p and str(o.rarity)=="purple":continue
			cands.append(o)
		var per_p:int=6
		var total_p:int=maxi(1,ceili(float(cands.size())/float(per_p)))
		forge_page=clampi(forge_page,0,total_p-1)
		if cands.is_empty():
			write("暂无冗余件。唯一、锁定、使用中、待洗练与带稀有本能的实物已保护。",1174,450,21,NOTE,1)
		else:
			for idx in range(forge_page*per_p,mini((forge_page+1)*per_p,cands.size())):
				var o:Dictionary=cands[idx]
				var uid:int=int(o.uid)
				var rel:int=idx%per_p
				var cx:int=832+(rel%2)*348
				var cy:int=346+int(rel/2)*86
				var sel_on:bool=(uid in forge_picks)
				cut(cx,cy,338,76,Color("dff4eb") if sel_on else Color("ffedc7"),TEAL if sel_on else NOTE,7)
				diver.icon(self,int(o.part),Vector2(cx+38,cy+38),50)
				write(lab.organ_display_name(o),cx+74,cy+30,18,TEAL if sel_on else INK,0,true,175)
				write("%s · %s · %s"%[LabStore.SLOTS[LabStore.part_slot(int(o.part))],LabStore.RARITY_NAME.get(str(o.rarity),""),LabStore.Registry.race_of(int(o.part))],cx+74,cy+58,14,NOTE,0,false,190)
				action("forge_pick_%d"%uid,cx+258,cy+18,70,40,"已选" if sel_on else "勾选",sel_on,15)
		var materials:Array=[]
		for uid in forge_picks:
			var picked:=lab.organ(int(uid))
			if picked.is_empty():continue
			materials.append("#%03d %s"%[uid,LabStore.Registry.short_of(int(picked.part))])
		write("消耗顺序  "+"  →  ".join(materials) if not materials.is_empty() else "只显示冗余件，第一件决定成品。唯一件和锁定件受保护。",1174,692,17,INK,1,false,680)
		if not is_p:
			var chance:="三件投入时，单机制 75% · 双机制 25%" if forge_picks.size()!=2 else "两件投入时，单机制 100%"
			write(chance+"    ·    主动每次自然出手触发，反应与被动每秒至多一次",1174,721,15,TEAL,1,false,680)
		if forge_page>0:action("fp_prev",832,620,96,36,"上一页",false,15)
		if forge_page+1<total_p:action("fp_next",936,620,96,36,"下一页",false,15)
		if is_p:
			action("forge_do_purify",1052,614,466,48,"执行基因提纯（已选 %d/3 · 触媒 %s %d/2）"%[forge_picks.size(),cat_short.get(forge_cat,forge_cat),lab.catalyst_count(forge_cat)],forge_picks.size()==3 and lab.catalyst_count(forge_cat)>=2,16)
		else:
			action("forge_do_chaos",1052,614,466,48,"执行混沌缝合（已选 %d/3 · 畸变液 %d/1）"%[forge_picks.size(),lab.catalyst_count("aberrant_fluid")],forge_picks.size()>=2 and lab.catalyst_count("aberrant_fluid")>=1,16)

func _refresh_bench():
	bench_result=BenchCompare.run_compare(lab.circuit_parts(),lab.combat_effects(),bench_slot,bench_scenario,bench_duration,str(lab.data.get("heart","heart_embryo")),lab.data.get("gene_seeds",{}),lab.data.get("auto_policy",{}),42,lab.custom_link(),bench_weapon)

func _draw_anatomy_organ_glyph(zid: String, center: Vector2, unlocked: bool, is_sel: bool):
	var pulse: float = 0.5 + 0.5 * sin(time * 3.2)
	var col: Color = H if is_sel else (Color("5fd4c4") if unlocked else Color("5e6b70"))
	var dim: Color = Color(col.r, col.g, col.b, 0.34 if unlocked else 0.16)
	if is_sel:
		glow(center, 34.0 + pulse * 6.0, Color(H.r, H.g, H.b, 0.30))
	elif unlocked:
		glow(center, 22.0, Color(col.r, col.g, col.b, 0.16))
	match zid:
		"chamber": # 圣骸头冠与中枢颅腔
			var crown := PackedVector2Array([
				center + Vector2(-18, 12), center + Vector2(-22, -6), center + Vector2(-11, -22),
				center + Vector2(0, -27), center + Vector2(11, -22), center + Vector2(22, -6), center + Vector2(18, 12),
				center + Vector2(8, 20), center + Vector2(-8, 20)
			])
			draw_colored_polygon(crown, dim)
			crown.append(crown[0])
			draw_polyline(crown, col, 2.0 if is_sel else 1.4, true)
			ring(center + Vector2(0, -2), 10.0, col, 1.6)
			disk(center + Vector2(0, -2), 4.0, H if is_sel else col)
			ln(center + Vector2(-14, -22), center + Vector2(-22, -30), col, 1.3)
			ln(center + Vector2(14, -22), center + Vector2(22, -30), col, 1.3)
		"spire": # 脊髓灵廊与双侧神经枝
			ln(center + Vector2(0, -26), center + Vector2(0, 26), col, 3.0)
			for dy in [-14, 0, 14]:
				disk(center + Vector2(0, dy), 4.2, col)
				ln(center + Vector2(0, dy), center + Vector2(-22, dy - 7), col, 1.5)
				ln(center + Vector2(0, dy), center + Vector2(22, dy - 7), col, 1.5)
				disk(center + Vector2(-22, dy - 7), 2.6, col)
				disk(center + Vector2(22, dy - 7), 2.6, col)
		"furnace": # 心泵炉室与双侧主动脉
			var heart := PackedVector2Array([
				center + Vector2(0, -22), center + Vector2(19, -10), center + Vector2(21, 8),
				center + Vector2(0, 24), center + Vector2(-21, 8), center + Vector2(-19, -10)
			])
			draw_colored_polygon(heart, Color(0.95, 0.42, 0.25, 0.34) if unlocked else dim)
			heart.append(heart[0])
			draw_polyline(heart, Color("ff8c52") if (unlocked and not is_sel) else col, 2.0 if is_sel else 1.5, true)
			ln(center + Vector2(-10, -18), center + Vector2(-24, -26), col, 1.6)
			ln(center + Vector2(10, -18), center + Vector2(24, -26), col, 1.6)
			ring(center, 7.5 + (pulse * 2.0 if is_sel else 0.0), H if is_sel else Color("ff9e66"), 1.6)
		"bell": # 肋骨钟腔与中央钟摆
			for dy in [-14, -2, 10]:
				ln(center + Vector2(-24, dy - 3), center + Vector2(-8, dy + 3), col, 2.0)
				ln(center + Vector2(24, dy - 3), center + Vector2(8, dy + 3), col, 2.0)
			ln(center + Vector2(0, -22), center + Vector2(0, 14), H if is_sel else col, 1.8)
			disk(center + Vector2(0, 16), 6.5, H if is_sel else col)
			ring(center + Vector2(0, 16), 9.5, dim, 1.2)
		"reef": # 腹腔导流管与骨盆拱弧
			var pelvis := PackedVector2Array([
				center + Vector2(-23, -10), center + Vector2(-12, 16), center + Vector2(0, 22),
				center + Vector2(12, 16), center + Vector2(23, -10), center + Vector2(13, -16),
				center + Vector2(0, -6), center + Vector2(-13, -16)
			])
			draw_colored_polygon(pelvis, dim)
			pelvis.append(pelvis[0])
			draw_polyline(pelvis, col, 1.9 if is_sel else 1.4, true)
			ln(center + Vector2(-8, -16), center + Vector2(-8, 12), col, 1.8)
			ln(center + Vector2(8, -16), center + Vector2(8, 12), col, 1.8)
			disk(center + Vector2(0, 4), 4.5, H if is_sel else col)
		"endless": # 心室底渊漩涡裂环
			ring(center, 19.0, col, 1.8 if is_sel else 1.3)
			ring(center, 11.5, Color(col.r, col.g, col.b, 0.72), 1.4)
			disk(center, 5.0, H if is_sel else col)
			for ang in [0.4, 2.5, 4.6]:
				var a: float = float(ang) + (float(time) * 0.6 if unlocked else 0.0)
				ln(center + Vector2(cos(a), sin(a)) * 12.0, center + Vector2(cos(a + 0.5), sin(a + 0.5)) * 22.0, col, 1.4)

func draw_anatomy_map():
	heading("圣 骸 解 剖 选 图","点击左侧圣骸解剖部位查看生态、稳定触媒与 12 件产物图鉴；未解锁区域可预览条件。")
	if map_inspect_zone=="":
		map_inspect_zone=str(lab.data.get("dive_zone","reef"))
	# 左侧展开圣骸解剖剖面画布（x=824..1078，左半 x=830..914 为圣骸解剖剪影，右半 x=918..1072 为节点卡）
	cut(824,226,254,500,Color("08171af2"),G,9)
	for gx in [846,872,898]:
		ln(Vector2(gx,234),Vector2(gx,718),Color(G,.10),1.0)
	for gy in [272,350,428,506,584,662]:
		ln(Vector2(832,gy),Vector2(914,gy),Color(G,.12),1.0)
	var order_z=["chamber","spire","furnace","bell","reef","endless"]
	# 中轴脊柱脉动连线（按相邻节点解锁状态分段点亮）
	for zi in range(order_z.size()-1):
		var y1:float=272.0+float(zi)*78.0
		var y2:float=272.0+float(zi+1)*78.0
		var both_ok:bool=lab.zone_unlocked(order_z[zi]) and lab.zone_unlocked(order_z[zi+1])
		ln(Vector2(872,y1),Vector2(872,y2),Color("5fd4c4") if both_ok else Color(G,.24),3.0 if both_ok else 1.8)
	for zi in order_z.size():
		var zid:String=order_z[zi]
		var zinfo:Dictionary={}
		for az in LabStore.ANATOMY_ZONES:
			if str(az.id)==zid:
				zinfo=az
				break
		var unlocked:bool=lab.zone_unlocked(zid)
		var is_sel:bool=(map_inspect_zone==zid)
		var y:int=239+zi*78
		var org_center:=Vector2(872.0,float(y)+33.0)
		buttons["mzone_"+zid]=Rect2(830,y,242,66)
		_draw_anatomy_organ_glyph(zid,org_center,unlocked,is_sel)
		# 解剖部位到标签卡的引导线
		ln(Vector2(900,y+33),Vector2(918,y+33),H if is_sel else (Color("5fd4c4") if unlocked else Color(M,.45)),2.0 if is_sel else 1.2)
		var fill:=Color("1b4b45ec") if is_sel else (Color("11282cd8") if unlocked else Color("141b1ec8"))
		var rim:=H if is_sel else (A if unlocked else M)
		cut(918,y,154,66,fill,rim,6)
		write(str(zinfo.get("title",zid)),927,y+28,15,H if is_sel else (P if unlocked else MUTED),0,true,138)
		var prog:Dictionary=lab.zone_collection_progress(zid)
		var sub_l:String=(str(zinfo.get("organ_site",""))+"·%d/%d"%[int(prog.collected),int(prog.total)]) if zid!="endless" else ("最高 %d 层"%int(lab.data.get("endless_best",0)) if unlocked else "心室通关开放")
		write(sub_l if unlocked else "未解锁·预览",927,y+52,13,Color("98d8cc") if unlocked else Color("9e8a7c"),0,false,138)
	# 右侧章节情报 / 本章 12 件产物图鉴双视图
	var sel_info:Dictionary={}
	for az in LabStore.ANATOMY_ZONES:
		if str(az.id)==map_inspect_zone:
			sel_info=az
			break
	var sel_ok:bool=lab.zone_unlocked(map_inspect_zone)
	cut(1090,226,434,500,Color("ffedc7f4"),NOTE,9)
	if map_view=="codex" and map_inspect_zone!="endless":
		var sp_c:Dictionary=lab.zone_collection_progress(map_inspect_zone)
		write(str(sel_info.get("title",map_inspect_zone))+" · 12件产物",1110,259,21,INK,0,true,286)
		action("map_toggle_codex",1408,236,104,32,"返回情报",true,14)
		write("已收集 %d/%d  ·  已登记 %d/%d  ·  点击直达追猎或去登记"%[int(sp_c.collected),int(sp_c.total),int(sp_c.registered),int(sp_c.total)],1110,282,13,TEAL,0,false,400)
		var entries_c:Array=lab.chapter_codex_entries(map_inspect_zone)
		var per_c:int=4
		var total_cp:int=maxi(1,ceili(float(entries_c.size())/float(per_c)))
		map_codex_page=clampi(map_codex_page,0,total_cp-1)
		for ci in range(map_codex_page*per_c,mini((map_codex_page+1)*per_c,entries_c.size())):
			var ce:Dictionary=entries_c[ci]
			var cpid:int=int(ce.part)
			var cy:int=292+(ci%per_c)*92
			var is_hunted:bool=(int(lab.data.get("hunt",-1))==cpid)
			var is_res:bool=(str(ce.method)=="research")
			cut(1106,cy,404,84,Color("dff4eb") if is_hunted else (Color("f8ebd1") if is_res else Color("fff4dc")),TEAL if is_hunted else (SEAL if is_res else NOTE),7)
			diver.icon(self,cpid,Vector2(1140,cy+42),52)
			var m_tag:String={"normal":"常规","variant":"异体","research":"研究"}.get(str(ce.method),str(ce.method))
			var own_tag:String="✓已持有" if bool(ce.owned) else ("★已收录" if bool(ce.ever_owned) else ("○仅登记" if bool(ce.registered) else "未收集"))
			write(str(ce.name),1174,cy+27,17,INK,0,true,184)
			write("%s · %s"%[m_tag,own_tag],1174,cy+50,13,TEAL if bool(ce.ever_owned) else (SEAL if is_res else NOTE),0,false,204)
			var sub_desc:String=""
			if is_res:
				var mreqs:Array=ce.get("research_missing",[])
				if bool(ce.claimed):
					sub_desc="研究已完成 · 工坊可复造"
				elif bool(ce.needs_culture):
					sub_desc="条件：常规培养 1 次 + 通关心室"
				elif not mreqs.is_empty():
					var rnames:Array=[]
					for rid in mreqs:rnames.append(LabStore.Registry.short_of(int(rid)))
					sub_desc="缺登记："+"、".join(rnames)
				else:
					sub_desc="条件已齐 · 通关本章常压领取"
			else:
				sub_desc="%s·%s · 样%d/%d"%[str(ce.host),str(ce.part_name),int(ce.samples),int(ce.clone_need)]
			write(sub_desc,1174,cy+72,13,NOTE,0,false,204)
			var btn_lbl:String=str(ce.action_label)
			if str(ce.method) in ["normal","variant"]:
				btn_lbl="已标追猎" if is_hunted else ("直达追猎" if bool(ce.chapter_unlocked) else "未解锁")
			elif is_res and not bool(ce.claimed) and not bool(ce.needs_culture) and (ce.get("research_missing",[]) as Array).is_empty():
				btn_lbl="前往通关" if bool(ce.chapter_unlocked) else "未解锁"
			action("goto_src_%d"%cpid,1384,cy+20,118,44,btn_lbl,is_hunted or bool(ce.claimed),13)
		if map_codex_page>0:action("map_codex_prev",1106,668,94,38,"上一页",false,14)
		write("%d / %d"%[map_codex_page+1,total_cp],1236,693,15,NOTE,1)
		if map_codex_page+1<total_cp:action("map_codex_next",1270,668,94,38,"下一页",false,14)
		if sel_ok:
			action("circuit",1372,668,138,38,"出发·"+str(sel_info.get("title","")).substr(0,4),true,14)
		return
	# 概览视图（map_view == "overview"）
	write(str(sel_info.get("title",map_inspect_zone)),1110,259,24,INK,0,true,210)
	if map_inspect_zone!="endless":
		var sp:Dictionary=lab.zone_collection_progress(map_inspect_zone)
		write("收 %d/%d"%[int(sp.collected),int(sp.total)],1398,258,15,TEAL,2)
		action("map_toggle_codex",1408,236,104,32,"12件图鉴",false,14)
	write("解剖位："+str(sel_info.get("organ_site",""))+"   ·   触媒："+lab.zone_catalyst_summary(map_inspect_zone),1110,288,14,SEAL,0,false,400)
	write("生态："+str(sel_info.get("env","")),1110,314,14,INK,0,false,400)
	write(("首通奖励：" if sel_ok else "解锁要求：")+str(sel_info.get("first_clear" if sel_ok else "unlock_req","")),1110,340,14,TEAL if sel_ok else SEAL,0,false,400)
	# 压强档位选择
	if sel_ok and map_inspect_zone!="endless":
		var max_p:int=lab.max_pressure_for(map_inspect_zone)
		var cur_p:int=int(lab.data.get("dive_pressure",1))
		var plabels=["","Ⅰ 常压","Ⅱ 加压","Ⅲ 超压","Ⅳ 禁忌"]
		var bw:float=(400.0-float(maxi(1,max_p)-1)*6.0)/float(maxi(1,max_p))
		for pi in range(1,max_p+1):
			action("press_%d"%pi,1110.0+float(pi-1)*(bw+6.0),356,bw,36,plabels[pi],cur_p==pi,14)
	else:
		cut(1110,356,400,36,Color("dfbe8c"),NOTE,6)
		write("无尽逐层递增压强" if map_inspect_zone=="endless" else "通关前序章节后开放压强选择",1310,380,15,NOTE,1)
	# 追猎目标与按当前检视章节的跨章错配提示（拉开按钮间距）
	var hunt_p:int=int(lab.data.get("hunt",-1))
	var mm:Dictionary=lab.hunt_zone_mismatch(map_inspect_zone)
	cut(1110,404,400,136,Color("f7d9d2") if bool(mm.get("mismatch",false)) else Color("e9f5ef"),SEAL if bool(mm.get("mismatch",false)) else TEAL,7)
	if hunt_p>=0:
		var hr:Dictionary=lab.part_source_route(hunt_p)
		write("当前追猎："+str(hr.get("name",LabStore.part_name(hunt_p))),1126,430,17,INK,0,true,210)
		write(str(hr.get("brief","")),1498,430,13,TEAL,2,false,164)
		write("宿主：%s · 部位：%s · 样本 %d/%d"%[str(hr.get("host","")),str(hr.get("part_name","")),int(hr.get("samples",0)),int(hr.get("clone_need",0))],1126,456,14,NOTE,0,false,370)
		if bool(mm.get("mismatch",false)):
			write("⚠ 检视章节无此目标（产自 %s）"%str(mm.target_zone_name),1126,482,14,SEAL,0,false,370)
			if bool(mm.get("can_switch",false)):
				action("map_fix_zone",1126,500,214,30,"切回 "+str(mm.target_zone_name),true,13)
		elif str(hr.get("variant_hint",""))!="":
			write("★ "+str(hr.variant_hint),1126,492,14,SEAL,0,false,370)
		else:
			write("✓ 本章可遭遇目标宿主，首岔路至少一边可达。",1126,492,14,TEAL,0,false,370)
	else:
		write("尚未标记追猎目标",1126,446,18,NOTE,0,true)
		write("点击右上「12件图鉴」或在「追猎」页点「直达来源」即可标记。",1126,480,14,NOTE,0,false,370)
	# 潮汐悬赏
	if bool(lab.data.get("bell_unlocked",false)):
		var tb:Dictionary=lab.ensure_tide_bounty()
		if not tb.is_empty():
			var tb_acc:bool=bool(tb.get("accepted",false))
			var tb_z:String=_zone_title(str(tb.get("zone","reef")))
			var tb_e:String={"bell":"钟摆","furnace":"血池","spire":"潮汐"}.get(str(tb.get("echo","bell")),"回响")
			action("toggle_bounty",1110,550,400,36,"潮汐悬赏：%s·%s [%s]"%[tb_z,tb_e,"已接取" if tb_acc else "点击接取"],tb_acc,14)
	# 底部出发与返回
	if sel_ok:
		action("circuit",1110,598,400,54,"按此配置出发 · "+str(sel_info.get("title","")),true,19)
	else:
		cut(1110,598,400,54,Color("d8b98c"),NOTE,7)
		write("该区域尚未解锁 · 无法出发",1310,632,18,SEAL,1,true)
	action("tab_hunt",1110,666,194,42,"返回追猎图鉴",false,15)
	action("tab_bench",1316,666,194,42,"12/45s 靶场对照",false,15)
	if sel_ok and (map_inspect_zone=="endless" or int(lab.data.get("dive_pressure",1))>=2):
		var blind_on:bool=lab.boss_blind_enabled(map_inspect_zone)
		var blind_txt:String="首领情报：暗牌悬赏（未知首领 · 胜得诱变酶 +1）" if blind_on else "首领情报：明牌探索（开局可见首领 · 可切换暗牌）"
		action("toggle_boss_blind",1110,714,400,34,blind_txt,blind_on,13)

func draw_bench():
	if bench_weapon:
		var wid:=lab.weapon_at(bench_slot)
		var info:=lab.weapon_info(wid)
		if not info.is_empty():
			var choices:=WeaponEvolution.names(wid,info.picks)
			heading("武 装 对 照","%s · %s +%d   /   %s"%[ArmWeapons.LIST[wid][1],LabStore.RARITY_NAME[info.quality],info.level,"保留器官与其他武器，仅卸下本件再打一场。" if choices=="" else choices+"  ·  仅卸本件对照"])
		else:heading("武 装 对 照","请先装备武器")
	else:
		heading("靶 场 同 装 对 照","固定种子 42 只读仿真：同配装关闭选中槽位对照，不重复计伤、不消耗材料。")
	if bench_result.is_empty():
		_refresh_bench()
	for s in 6:
		if bench_weapon and lab.weapon_at(s)=="":continue
		var label:String=ArmWeapons.LIST[lab.weapon_at(s)][1] if bench_weapon else LabStore.SLOTS[s]
		action("bslot_%d"%s,828+s*116,224,110,34,label,bench_slot==s,14)
	for si in BenchCompare.SCENARIOS.size():
		var sc:Dictionary=BenchCompare.SCENARIOS[si]
		action("bscen_"+str(sc.id),828+si*128,266,122,34,str(sc.name),bench_scenario==str(sc.id),14)
	action("bdur_12",1344,266,84,34,"12 秒",bench_duration==12,14)
	action("bdur_45",1434,266,84,34,"45 秒",bench_duration==45,14)
	var r:Dictionary=bench_result
	var on_m:Dictionary=r.get("on",{})
	var off_m:Dictionary=r.get("off",{})
	cut(828,310,690,248,Color("ffedc7f5"),NOTE,8)
	write("%s · %s（%d 秒 · 施放 %d 次 · 等候 %.1fs）"%[LabStore.SLOTS[bench_slot],str(r.get("part_name","")),int(r.get("duration_sec",12)),int(on_m.get("casts",0)),float(on_m.get("wait_sec",0.0))],848,340,19,INK,0,true,650)
	ln(Vector2(848,354),Vector2(1498,354),Color("ab743f"),1.2)
	var net_d:int=int(r.get("net_total_dmg",0))
	var team_d:int=int(r.get("team_boost_dmg",0))
	write("开 / 关总伤：%d / %d（净增 %+d）"%[int(on_m.get("total_dealt",0)),int(off_m.get("total_dealt",0)),net_d],848,386,17,TEAL if net_d>=0 else SEAL)
	write("本件直伤：%d（基线 %d）"%[int(r.get("direct_dmg",0)),int(r.get("off_direct_dmg",0))],848,418,16,INK)
	write("对队友增伤（去重）：%+d"%team_d,848,448,16,TEAL if team_d>0 else NOTE)
	write("有效破拆：%d（%+d）  ·  打断：%d（%+d）"%[int(on_m.get("breaks",0)),int(r.get("break_delta",0)),int(on_m.get("interrupts",0)),int(r.get("interrupt_delta",0))],848,480,15,INK)
	write("有效治疗：%.1f（%+0.1f）  ·  溢出：%.1f"%[float(on_m.get("effective_heal",0.0)),float(r.get("heal_delta",0.0)),float(on_m.get("overflow_heal",0.0))],1186,386,15,INK,0,false,320)
	write("护膜/镜面挡伤：%.1f（%+0.1f）"%[float(on_m.get("blocked_dmg",0.0)),float(r.get("blocked_delta",0.0))],1186,418,15,TEAL if float(r.get("blocked_delta",0.0))>0 else INK,0,false,320)
	write("充压总量：%d（%+d）"%[int(on_m.get("pressure_gain",0)),int(r.get("pressure_delta",0))],1186,448,15,INK,0,false,320)
	write("结余生命：%d / %d（用时 %.1fs）"%[int(on_m.get("end_hp",0)),int(on_m.get("max_hp",100)),float(on_m.get("clock_sec",0.0))],1186,480,15,NOTE,0,false,320)
	write("校验恒等：净总伤 = 本件直伤差 + 对队友增伤，绝不重复计伤。",848,538,14,NOTE)
	# 触发失败与低效原因诊断
	cut(828,568,690,104,Color("f7e4d4f5"),SEAL,8)
	write("触发失败与收益诊断",848,594,17,SEAL,0,true)
	var reasons:Array=r.get("fail_reasons",[])
	if reasons.is_empty():
		write("✓ 本件在当前场景稳定触发，无明显阻塞或治疗溢出浪费。",848,628,15,TEAL)
	else:
		for ri in mini(reasons.size(),2):
			write("· "+str(reasons[ri]),848,622+ri*24,14,SEAL,0,false,654)
	action("brun",828,682,216,42,"重新测算",true,16)
	action("tab_map",1064,682,216,42,"解剖选图出发",false,16)
	if bench_weapon:action("tab_weapons",1302,682,216,42,"返回武装",false,16)
	else:action("tab_bag",1302,682,216,42,"返回仓库",false,16)

func draw_jaw():
	heading("噬 岩 螺 旋 颚","杂交样品    /    暴胀肉钻臂  ×  巨口吞噬胃囊")
	specimen(2,Vector2(1174,416),385)
	write("活吞吐骨炮",1174,619,29,SEAL,1,true)
	write("钻穿残血目标后将其吞下，收钻时吐出高伤骨炮。",1174,666,21,INK,1)
	write("吞噬与寄生器官的冷却推进 1.5 秒。",1174,705,20,NOTE,1)

func _draw():
	_draw_lab()
	if review_open:ReportUI.draw(self,lab.data.last_review)
	if lab.save_error!="":
		rect(345,814,910,46,Color("291312f5"))
		write(lab.save_error,800,845,19,H,1,true,880)

func _draw_lab():
	buttons.clear()
	if tab=="hub":
		draw_hub()
		return
	if tab=="gallery":
		draw_gallery_full()
		return
	if plate:draw_texture_rect(plate,Rect2(0,0,1600,900),false)
	else:rect(0,0,1600,900,Color("eed3aa"))
	for i in 34:
		var p=Vector2(fposmod(i*157+sin(time+i)*13,740),675-fposmod(i*117+time*(6+i%12),570))
		glow(p,11,Color(1,.82,.32,.39))
		disk(p,1.6,Color(H,.85))
	draw_body_panel()
	if tab=="try":
		action("fit_fire",804,24,345,57,"灼烧锅炉套",trial==Circuit.FIRE,23)
		action("fit_blood",1170,24,345,57,"流血母巢套",trial==Circuit.BROOD,23)
	else:
		for i in TABS.size():
			var tlbl:String=["   仓库","蜕变","追猎","本能","杂交","工坊"][i] if (i==0 and UiChrome.has_bag_icons()) else ["仓库","蜕变","追猎","本能","杂交","工坊"][i]
			action("tab_"+TABS[i][0],770+i*130,24,124,57,tlbl,tab==TABS[i][0],21)
			if i==0:
				UiChrome.draw_bag_icon(self,"icon_vault",Vector2(770+26,24+28.5),26.0,Color.WHITE if tab=="bag" else Color(0.92,0.88,0.82,0.95))
		var u_end:Array=lab.unlocked_endings()
		if not u_end.is_empty():
			var e_tags:Array=[]
			for eid in ["return","usurp","sever"]:
				if eid in u_end:
					e_tags.append(str(LabStore.ENDINGS[eid].title).replace(" ",""))
			write("终局 %d/3 · %s"%[u_end.size(),"/".join(e_tags)],742,50,15,GOLD,2,true)
	match tab:
		"try":draw_fitting()
		"bag":draw_bag()
		"weapons":draw_weapons()
		"grow":draw_grow()
		"hunt":draw_hunt()
		"active":draw_active()
		"hybrid":draw_hybrid()
		"forge":draw_forge()
		"culture":draw_culture()
		"wall":draw_wall()
		"jaw":draw_jaw()
		"seeds":draw_seeds()
		"map":draw_anatomy_map()
		"bench":draw_bench()
	var footer_y:int=804 if tab in ["seeds","try","bag","active","culture"] else (760 if tab=="weapons" else 741)
	rule(footer_y)
	var msg=notice if notice!="" else "数字键 1 – 6 切换手札    ·    Esc 返回司闸官"
	if tab=="weapons" and weapon_evolving and notice=="":msg="Esc 返回武装 · 仅按强化等级解锁，升品保留选择"
	elif tab=="weapons" and notice=="":msg="← → 切换武器类别 · ◆ 已装类别 · 掉落时有一半机会从已装型号中抽取"
	if tab=="seeds" and notice=="":msg="基因与禁忌深度随收藏独立保存    ·    Esc 返回基地长廊"
	if tab=="hybrid" and notice=="":msg="正式融合将在骨钟工坊后开放。登记与获得实物分别结算。" 
	if tab=="try":msg="Esc 退出试穿。正式换装请在仓库选择已获得的器官。"
	var lines=msg.split("\n",false)
	while lines.size()>3:
		lines[0]+="    "+lines[1]
		lines.remove_at(1)
	for i in lines.size():
		write(lines[i],831,(footer_y+24)+24*i,17 if tab in ["seeds","try"] else 18,SEAL if notice!="" else NOTE,0,false,686)
