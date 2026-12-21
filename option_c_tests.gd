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
	ok(not bool(l1.grafted) and str(l1.limb_part) == "reef:1" and int(l1.drop_part) == 2, "seat 1 应保留原生清理蟹对照（drop_part=2）")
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

func _init():
	_test_textures()
	_test_slice_3a_hive_crab()
	_test_slice_3b_matron_fusion()
	print("OPTION_C_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
