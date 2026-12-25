extends SceneTree
# 选项 C 验证：拆件资源加载 + 切片 3A（加压肉渠修会蜂巢蟹）+ 切片 3B（泵房圣母半血抓取融合）

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const EnemyDraw = preload("res://enemy_draw.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _test_textures():
	var ed := EnemyDraw.new()
	var required := [
		"crab/torso.png","crab/shell.png","crab/hive.png","crab/lung.png","crab/socket.png","crab/upper.png","crab/lower.png","crab/far.png","crab/thigh.png","crab/foot.png","crab/drill.png","crab/stump.png",
		"sentinel/torso.png","sentinel/head.png","sentinel/main_arm.png","sentinel/blade.png","sentinel/arm_stump.png","sentinel/pauldron_closed.png","sentinel/plate_flap.png","sentinel/jaw_root.png","sentinel/jaw_upper.png","sentinel/jaw_lower.png","sentinel/slits_glow.png","sentinel/shoulder_stump.png","sentinel/thigh.png","sentinel/shin.png","sentinel/foot.png","sentinel/far_arm.png",
		"hound/torso.png","hound/jaw_neck.png","hound/jaw_upper.png","hound/jaw_lower.png","hound/slits_glow.png","hound/neck_stump.png","hound/graft_ring.png","hound/fore_upper.png","hound/fore_lower.png","hound/paw_front.png","hound/hind_thigh.png","hound/hind_shin.png","hound/paw_hind.png","hound/tail_base.png","hound/tail_tip.png",
		"matron/body.png","matron/upper.png","matron/pump.png","matron/open.png","matron/grip.png",
		"shared/atlas.png","shared/atlas-b.png","shared/shared_arms.png","shared/shared_organs.png","shared/tuning_bell.png","shared/tr_limb_regen.png","shared/tr_thorns_shell.png",
	]
	for p in required:
		var t := ed.tex(p)
		ok(t != null, "资源应可加载: art/rigs/" + p)

func _test_slice_3a_hive_crab():
	var s := Lab.new("", false)
	s.data.dive_zone = "reef"
	var r := Run.new(s)
	r.r.seed = 2026
	r.r.depth = 2 # 加压肉渠
	r.r.path = "B"
	r.start_room("F") # [1, 1, 0] -> 修会蜂巢蟹 + 原生清理蟹 + 血镰螳螂
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	ok(f.creatures[0] == 1 and f.creatures[1] == 1, "加压肉渠 F 房应包含两只巨蟹同屏")
	var l0: Dictionary = f.targets[0].limbs[0]
	var l1: Dictionary = f.targets[1].limbs[0]
	ok(bool(l0.grafted) and str(l0.limb_part) == "back_hive" and int(l0.drop_part) == 7 and str(l0.faction_variant) == "brass_order", "seat 0 应为修会蜂巢蟹（drop_part=7）")
	ok(not bool(l1.grafted) and str(l1.limb_part) == "reef:1" and int(l1.drop_part) == 59, "seat 1 应保留原生清理蟹对照（drop_part=59）")
	# 蜂巢蟹蓄力应发 hive_volley 而非 crab_shell
	f.targets[0].sk_cd = 1
	f.targets[0].atk_cd = 999
	f.targets[0].rate_acc = 0
	f.targets[1].sk_cd = 999
	f.targets[1].atk_cd = 999
	f.targets[2].sk_cd = 999
	f.targets[2].atk_cd = 999
	f.enemy_step()
	ok(str(f.targets[0].windup_kind) == "hive_volley", "修会蜂巢蟹应蓄力六联微弹齐射")
	# 蓄力途中拆掉蜂巢 -> 取消齐射且原生蟹不受影响
	f.targets[0].shell = 10
	f.hit(0, 15, 0, null, 40)
	ok(int(f.targets[0].windup) == 0 and int(f.targets[1].shell) > 0, "拆掉蜂巢应中断齐射且不影响原生蟹")

func _test_bell_break_events():
	var s := Lab.new("", false)
	s.data.bell_unlocked = true
	s.data.dive_zone = "bell"
	var r := Run.new(s)
	r.start_room("B")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	var seats := []
	f.pulse.connect(func(kind, _src, dst, _value, _label):
		if kind == "limb_break": seats.append(dst))
	# 模拟已有同种奖励；破拆表现仍需按实际席位派发。
	f.torn.append(f.part_at(1))
	f.targets[1].shell = 1
	f.hit(1, 1, 0, null, 50)
	ok(seats == [1] and f.torn.size() == 1, "骨钟重复部位只去重奖励，仍从第二席抛出")
	f.targets[1].shell = 1
	f.hit(1, 1, 0, null, 50)
	ok(seats == [1], "韧性恢复后不能再次抛出已拆部位")

func _test_slice_3b_matron_fusion():
	# 路线 1：抓取中破韧打断 -> 猎犬落回原位，不重试
	var s1 := Lab.new("", false)
	s1.data.dive_zone = "furnace"
	s1.data.furnace_unlocked = true
	var r1 := Run.new(s1)
	r1.r.seed = 3001
	r1.start_room("H")
	var f1 := Fight.new(Circuit.FIRE)
	f1.enter(r1.r)
	f1.targets[0].hp = int(f1.targets[0].maximum * 0.48)
	f1._step_boss_mechanics()
	ok(f1.matron_fuse_state == "waiting" and f1.matron_hound_uid != "", "圣母半血应召出猎犬并进入 waiting")
	f1.matron_wait_cd = 1
	f1.targets[0].atk_cd = 999
	f1.targets[0].sk_cd = 999
	f1.targets[0].sk2_cd = 999
	f1.targets[0].rate_acc = 0
	f1.enemy_step()
	ok(f1.matron_fuse_state == "grabbing" and f1.matron_grab_tick == 200, "应启动 2.0s 抓取窗口")
	f1._interrupt_enemy(0)
	ok(f1.matron_fuse_state == "cancelled" and f1.active(1), "抓取中破韧应取消融合且猎犬保持存活")

	# 路线 2：抓取前削伤至 70 耐久 + 锁定猎犬 -> 融合后带伤转移且锁定自动跟随圣母
	var s2 := Lab.new("", false)
	s2.data.dive_zone = "furnace"
	s2.data.furnace_unlocked = true
	var r2 := Run.new(s2)
	r2.r.seed = 3002
	r2.start_room("H")
	var f2 := Fight.new(Circuit.FIRE)
	f2.enter(r2.r)
	f2.targets[0].hp = int(f2.targets[0].maximum * 0.48)
	f2._step_boss_mechanics()
	f2.targets[1].shell = 18 # 模拟抓取前削伤
	f2.lock_target(1)
	var hound_uid := str(f2.targets[1].uid)
	f2.matron_wait_cd = 1
	f2.targets[0].atk_cd = 999; f2.targets[0].sk_cd = 999; f2.targets[0].sk2_cd = 999; f2.targets[0].rate_acc = 0
	f2.targets[1].atk_cd = 999; f2.targets[1].sk_cd = 999; f2.targets[1].rate_acc = 0
	f2.enemy_step() # -> grabbing
	f2.matron_grab_tick = 1
	f2.enemy_step() # -> fused
	ok(f2.matron_fuse_state == "fused" and f2.matron_shoulder_jaw, "抓取完成应提交融合")
	ok(f2.matron_shoulder_shell == 18, "融合后肩颚应继承供体剩余耐久（实际=%d）" % f2.matron_shoulder_shell)
	ok(f2.victim() == 0 and f2.locked_origin_uid == hound_uid, "锁定应随兽颚自动转移到圣母")
	ok(bool(f2.targets[1].swallowed) and not bool(f2.targets[1].killed), "被融合供体不得记击杀")

class AuditCanvas extends Node2D:
	var ed
	var drawn_ok := 0
	var fly_ok := 0
	var fly_expected := 0
	var done := false
	func _draw():
		var factions := ["wild", "brass_order", "brood_hive", "rot_garden", "bone_court", "heretic_lab", "deep_abyss"]
		var grafts := ["back_hive", "arm_drill", "arm_blade", "arm_shield", "gland_eye", "gland_venom"]
		var states := [
			{"broken": false, "traits": {}},
			{"broken": true, "traits": {}},
			{"broken": false, "traits": {"tr_thorns_shell": 1}},
			{"broken": true, "traits": {"tr_limb_regen": 1}},
		]
		var idx := 0
		for cid in EnemyDraw.FIRST_ROUND_10:
			for fv in factions:
				for st in states:
					var u := {
						"shell": 0 if bool(st.broken) else 50,
						"faction_variant": fv,
						"traits": st.traits,
						"limbs": [{"limb_part": "", "faction_variant": fv, "grafted": false, "broken": bool(st.broken)}],
					}
					var p := Vector2(200.0 + float(idx % 6) * 180.0, 200.0)
					_draw_chassis(cid, u, p)
					drawn_ok += 1
					idx += 1
			for g in grafts:
				var ug := {
					"shell": 50,
					"faction_variant": "brass_order",
					"traits": {},
					"limbs": [{"limb_part": g, "faction_variant": "brass_order", "grafted": true, "broken": false}],
				}
				_draw_chassis(cid, ug, Vector2(400.0, 400.0))
				drawn_ok += 1
		# Also draw sentinel (intact, arm-only broken, shoulder-only broken, both broken) & spider explicitly
		var us := {"shell": 50, "faction_variant": "bone_court", "traits": {}, "limbs": [{"socket_id": "arm_socket", "limb_part": "", "faction_variant": "bone_court", "grafted": false, "broken": false}]}
		ed.draw_sentinel(self, us, Vector2(400, 300), 0.7, 1.0, 0.0, 0.3)
		var us_arm_brk := {"shell": 40, "faction_variant": "bone_court", "windup_kind": "sentinel_shoulder_bite", "traits": {}, "limbs": [
			{"socket_id": "arm_socket", "limb_part": "furnace:1", "faction_variant": "bone_court", "grafted": false, "broken": true},
			{"socket_id": "shoulder_socket", "limb_part": "shoulder_jaw", "faction_variant": "bone_court", "grafted": true, "broken": false},
		]}
		var us_sh_brk := {"shell": 40, "faction_variant": "bone_court", "windup_kind": "arc_blade", "traits": {}, "limbs": [
			{"socket_id": "arm_socket", "limb_part": "furnace:1", "faction_variant": "bone_court", "grafted": false, "broken": false},
			{"socket_id": "shoulder_socket", "limb_part": "shoulder_jaw", "faction_variant": "bone_court", "grafted": true, "broken": true},
		]}
		ed.draw_sentinel(self, us_arm_brk, Vector2(460, 300), 0.7, 1.0, 0.0, 0.5)
		ed.draw_sentinel(self, us_sh_brk, Vector2(520, 300), 0.7, 1.0, 0.0, 0.5)
		ed.draw_spider(self, us, Vector2(500, 300), 0.7, 1.0, {"hit_f": 0.0, "wind": 0.3})
		drawn_ok += 4
		# Flying limbs: all native zone/species + 6 grafted parts + matron pump
		for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
			for sp in 4:
				fly_expected += 1
				if ed.draw_flying_limb(self, {"zone": z, "species": sp, "limb_part": "", "p": Vector2(300, 300), "rot": 0.4, "life": 0.8}):
					fly_ok += 1
		for g in grafts:
			fly_expected += 1
			if ed.draw_flying_limb(self, {"zone": "reef", "species": 1, "limb_part": g, "p": Vector2(360, 300), "rot": 0.2, "life": 0.7}):
				fly_ok += 1
		fly_expected += 1
		if ed.draw_flying_limb(self, {"zone": "furnace", "species": 4, "limb_part": "", "p": Vector2(420, 300), "rot": 0.5, "life": 0.9}):
			fly_ok += 1
		done = true
	func _draw_chassis(cid: String, u: Dictionary, p: Vector2):
		match cid:
			"ch_mantis": ed.draw_split_reef(self, 0, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_crab": ed.draw_crab(self, u, p, 0.5, 1.0, 0.0, 0.2)
			"ch_toad": ed.draw_split_reef(self, 2, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_brood": ed.draw_split_reef(self, 3, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_gear_guard": ed.draw_bell_chassis(self, 0, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_golem": ed.draw_bell_chassis(self, 1, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_vulture": ed.draw_bell_chassis(self, 2, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_tuner": ed.draw_bell_chassis(self, 3, u, p, 0.7, 1.0, 0.0, 0.2)
			"ch_abyss_hound": ed.draw_hound(self, u, p, 0.7, 1.0, 0.0, 0.2, false)
			"ch_sacred_seraph": ed.draw_sacred_seraph(self, 2, u, p, 0.7, 1.0, 0.0, 0.2)

func _rect_inside_tex(r: Rect2, t: Texture2D, label: String):
	if t == null:
		ok(false, "图集缺失: " + label)
		return
	var sz := t.get_size()
	ok(r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= sz.x and r.end.y <= sz.y and r.size.x > 0.0 and r.size.y > 0.0,
		"Rect2 越界 %s: %s vs %s" % [label, str(r), str(sz)])

func _test_first_round_10_chassis_audit():
	var ed := EnemyDraw.new()
	# 1. 首轮 10 套 + sentinel + spider 登记表核对
	var all_ids: Array = EnemyDraw.FIRST_ROUND_10.duplicate()
	all_ids.append("ch_sentinel")
	all_ids.append("ch_spider")
	for cid in all_ids:
		ok(EnemyDraw.CHASSIS_SPECS.has(cid), "CHASSIS_SPECS 应登记: " + str(cid))
		if not EnemyDraw.CHASSIS_SPECS.has(cid): continue
		var sp: Dictionary = EnemyDraw.CHASSIS_SPECS[cid]
		ok(str(sp.get("art_mode", "")) != "" and str(sp.get("socket_type", "")) != "", cid + " 应声明 art_mode 与 socket_type")
		ok(ed.tex(str(sp.get("stump_asset", ""))) != null, cid + " 断口纹理应可加载: " + str(sp.get("stump_asset", "")))
		var s_off: Vector2 = sp.get("skill_origin_local", Vector2.ZERO)
		ok(s_off.is_finite() and s_off.length() > 5.0, cid + " skill_origin_local 应有效且偏离中心")

	# 2. 图集裁切边界严格核对
	for fv in EnemyDraw.FACTION_REGIONS:
		var info: Dictionary = EnemyDraw.FACTION_REGIONS[fv]
		var tf := ed.tex(str(info.atlas))
		_rect_inside_tex(info.crest, tf, fv + ".crest")
		_rect_inside_tex(info.cap, tf, fv + ".cap")
		_rect_inside_tex(info.seam, tf, fv + ".seam")
	var t_arms := ed.tex("shared/shared_arms.png")
	for ak in EnemyDraw.SHARED_ARM_REGIONS:
		_rect_inside_tex(EnemyDraw.SHARED_ARM_REGIONS[ak].rect, t_arms, "shared_arms." + ak)
	var t_orgs := ed.tex("shared/shared_organs.png")
	for ok_k in EnemyDraw.SHARED_ORGAN_REGIONS:
		_rect_inside_tex(EnemyDraw.SHARED_ORGAN_REGIONS[ok_k].rect, t_orgs, "shared_organs." + ok_k)
	var t_reef := ed.tex("res://art/reef/enemies.png")
	for i in 4:
		_rect_inside_tex(EnemyDraw.REEF_BODY_REGIONS[i], t_reef, "reef.body.%d" % i)
		_rect_inside_tex(EnemyDraw.REEF_LIMB_REGIONS[i], t_reef, "reef.limb.%d" % i)
	var t_bell := ed.tex(EnemyDraw.BELL_ATLAS)
	for i in 4:
		var rig: Dictionary = EnemyDraw.BELL_RIGS[i]
		var spec: Dictionary = EnemyDraw.CHASSIS_SPECS[EnemyDraw.chassis_id_for("bell", i)]
		_rect_inside_tex(rig.body, t_bell, "bell.body.%d" % i)
		_rect_inside_tex(rig.organ, t_bell, "bell.organ.%d" % i)
		ok(spec.independent_socket and spec.bell_rig == i and not rig.body.intersects(rig.organ)
			and rig.organ.has_point(rig.pivot), "骨钟 %d 躯干和器官应分离，转轴在器官内" % i)
		for z in ["bell", "furnace", "spire", "chamber", "endless"]:
			if EnemyDraw.chassis_id_for(z, i) == EnemyDraw.chassis_id_for("bell", i):
				var native := ed.flying_limb_spec(z, i, "%s:%d" % [z, i])
				ok(native.path == EnemyDraw.BELL_ATLAS and native.region == rig.organ, "%s/%d 原生飞肢必须与装配一致" % [z, i])
		ok(ed.flying_limb_spec("bell", i, "arm_drill").path == "crab/drill.png", "嫁接件优先于骨钟原生飞肢")

	# 3. pack.gd 资源覆盖核对
	var pack_txt := FileAccess.get_file_as_string("res://pack.gd")
	var req_paths := ed.required_pack_paths()
	var missing_tex := 0
	var missing_pack := 0
	for p in req_paths:
		var ps := str(p)
		var load_p := ps if ps.begins_with("res://") else ("res://" + ps)
		if ed.tex(load_p) == null:
			missing_tex += 1
			printerr("MISSING TEX: " + load_p)
		if ps.begins_with("art/rigs/"):
			var sub := ps.split("/")[2]
			if not ("\"%s\"" % sub in pack_txt):
				missing_pack += 1
				printerr("MISSING PACK DIR: " + sub)
		else:
			if not (ps in pack_txt):
				missing_pack += 1
				printerr("MISSING PACK PATH: " + ps)
	ok(missing_tex == 0 and missing_pack == 0 and req_paths.size() >= 60,
		"打包资源清单应全部可加载且被 pack.gd 覆盖 (count=%d miss_tex=%d miss_pack=%d)" % [req_paths.size(), missing_tex, missing_pack])

	# 4. skill_origin 偏移核对
	for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		for sp in 4:
			var base_p := Vector2(1000.0, 500.0)
			var op := ed.skill_origin(z, sp, {}, base_p, 0.85)
			ok(op.is_finite() and op.distance_to(base_p) > 5.0, "skill_origin 应有效偏移: %s/%d" % [z, sp])

	# 5. 无头真实 _draw() 渲染验收：10 底盘 × 7 阵营 × 4 状态 + 6 嫁接 + 哨兵/蛛皇 + 全飞肢
	var cv := AuditCanvas.new()
	cv.ed = ed
	root.add_child(cv)
	cv.queue_redraw()
	await process_frame
	await process_frame
	ok(cv.done and cv.drawn_ok == (10 * (7 * 4 + 6) + 4), "全部 10 底盘/7 阵营/4 状态/6 嫁接及双部位哨兵半拆态应完成无头绘制 (got %d)" % cv.drawn_ok)
	ok(cv.fly_ok == cv.fly_expected and cv.fly_expected == 31, "全部原生与嫁接飞肢应绘制成功 (got %d/%d)" % [cv.fly_ok, cv.fly_expected])
	cv.queue_free()
	await process_frame

func _init():
	run.call_deferred()

func run():
	_test_textures()
	_test_slice_3a_hive_crab()
	_test_bell_break_events()
	_test_slice_3b_matron_fusion()
	await _test_first_round_10_chassis_audit()
	print("OPTION_C_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
