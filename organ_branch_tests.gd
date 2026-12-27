extends SceneTree

const Circuit=preload("res://circuit.gd")
const Fight=preload("res://reef_fight.gd")
const Lab=preload("res://lab_data.gd")
const Registry=preload("res://organ_registry.gd")
var failed:=0
var checked:=0

func check(ok:bool,label:String):
	checked+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func _init():
	call_deferred("run")

# 同阶、同一初态，对比只开一项与无分支的实际状态，排除战报文本和选项本身。
func probe(part:int,scenario:int,fx:Dictionary)->Array:
	var slot:=Registry.slot_of(part)
	var parts:=Circuit.FIRE.duplicate()
	parts[slot]=part
	if part==32:parts[4]=11
	var d=Circuit.new(parts,true,true,0,0,true,{slot:fx})
	d.clock=200
	d.next_hit=240 if scenario!=1 else 700
	d.hp=35 if scenario==0 else (100 if scenario==1 else 70)
	d.ichor_enabled=true
	d.ichor=18.0
	d.eggs=2
	d.spider_corpses=1
	d.pressure=92 if part==20 and scenario==0 else 10
	d.last_borrow_shape="single"
	d.player_statuses={"bleed":2,"blight":3}
	d.targets.clear()
	for j in (1 if scenario==1 else 4):
		var t=d.unit(400)
		t.row=j%2
		t.hp=100 if scenario==0 else 350
		if scenario==2 and j==1:t.hp=5
		t.shell=8 if scenario==2 else 60
		t.blood=5 if scenario==0 else 2
		t.burn=0 if scenario==1 else 3
		t.blight=2
		t.brand_judge_end=450 if scenario==0 else 0
		t.marked=300 if scenario==0 else 0
		t.shield=12 if scenario==2 else 0
		t.shield_end=600
		t.frost=4 if scenario==0 else 0
		t.freeze_end=300 if scenario==1 else 0
		t.stasis=4 if scenario==0 else 0
		d.targets.append(t)
	if part==21 and scenario==1:d.add_ward(150,"carry",0,0,false,false)
	if part==69:d.add_ward(14)
	if part==1 and scenario==2:d.targets[0].hp=115
	if part==26:d.targets[0].freeze_end=300
	if part==32:d.last[4]=195
	if part==44 and scenario==2:d.blood_gun_right=true
	if part==51 and scenario==2:d.next_hit=800
	if part==53 and scenario==0:d.targets[0].burn=0
	if part==63 and scenario==2:d.targets[0].shield=80
	var ctx=d.root_event(slot)
	match part:
		11:
			if scenario==0:
				var f=Fight.new(parts,true,true,0,0,true,{slot:fx})
				f.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
				f.targets[0].row=0
				f.targets[1].row=1
				f.targets[1].windup=80
				f.perform(0,f.root_event(0))
				return [f.targets[1].windup,f.pressure,f.targets[0].frost]
			d.perform(slot,ctx)
		28:
			var f=Fight.new(parts,true,true,0,0,true,{slot:fx})
			f.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
			f.incubator_hatch_blast=true
			f.incubator_has_embryo=false
			f._open_carrier()
			return [f.ward,f.dealt,f.cd,f.pressure]
		32:d.begin(0,0,d.root_event(0))
		39:d._on_projectile_hit_for_passive(d.root_event(4),0)
		47:d._on_cdr_overflow(150,0)
		51:
			d.wait_start[3]=0
			d._step_reactions_and_emergencies()
		55:
			d.apply_status(0,"blight")
			d._on_mycelial_debuff(0,"blight",d.root_event(1))
		56:d.deliver_enemy_projectile(1,0,32.0)
		61:
			d._add_ember_fuse(0,d.root_event(1))
			if scenario==0:d._detonate_ember_fuses(d.root_event(0))
		71:
			for n in 3:d._on_recoil_natural_attack(d.root_event(0),0)
		_:
			d.begin(slot,0,ctx)
			d.perform(slot,ctx)
	match part:
		2:d.arm_attack(1,ctx)
		6,35,37:
			if scenario==2:d.hit(0,1,slot,ctx,80)
		29:
			d.take_player_damage(4)
			d._detonate_brand_hex(0)
		22,48,50,54,59,69,70:
			if scenario==0:d.take_player_damage(26.0)
		33:d._try_prism_split(d.root_event(4),4,0,20,0)
		40,66,68:
			if scenario==0:d._on_enemy_displaced(0)
		42:
			if scenario==0:d._restore_enemy(d.nail_target,"hp",40)
		43:
			if scenario==0:
				var f=Fight.new(parts,true,true,0,0,true,{slot:fx})
				f.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
				f.perform(1,f.root_event(1))
				f.grafts=[[0,0]]
				f.borrow()
				return [f.pressure]
		45:
			if scenario==1:d.perform(slot,d.root_event(slot))
		49:
			if scenario!=1:d.hit(0,15,0,d.root_event(0),0)
	var early=[d.ward,d.shield_end,d.pain_hood_end,d.decoy_end,d.suture_borrow_end,d.frost_rail_end,d.frenzy_end,d.targets.duplicate(true)]
	for delta in [1,25,60,110,160,210,260,310,360,410,460,520,720]:
		d.clock=200+delta
		d.resolve_extras()
		d.impacts()
		d._step_reactions_and_emergencies()
		if delta==360:early.append(d.targets.duplicate(true))
	return [early,d.targets,d.next_hit,d.dealt,d.hp,d.ward,d.ichor,d.player_statuses,d.cd,d.eggs,d.molt_stacks,d.pressure,d.boiler_bonus,d.spider_corpses,d.overclock_end,d.requests,d.pending,d.balance_bank]

# 每槽 12 件轮换，同一件的四种 +3/+5 配对各跑一次自然时间线。

func full_loadouts():
	var pools:=[[],[],[],[],[],[]]
	for part in 72:pools[Registry.slot_of(part)].append(part)
	for index in 12:
		for combo in 4:
			var parts:=[]
			var fx:={}
			for s in 6:
				var part:int=pools[s][(index+s*combo)%12]
				parts.append(part)
				fx[s]={"part":part,"branch":Lab.branch_options(part,3)[combo%2][0],"branch5":Lab.branch_options(part,5)[combo/2][0],"tier":5,"innate":"","instinct":""}
			fx[0].weapon="swords"
			fx[1].weapon="disc"
			var f=Fight.new(parts,true,true,0,0,true,fx)
			f.enter({"zone":"furnace","room":"F","depth":2,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[],"seed":42})
			for tick in 1500:
				if f.over():break

				f.tick()
				if f.targets.any(func(t):return not t.has("sk_max") or not t.has("atk_max")):
					check(false,"实战中不可生成靶场假人 %s"%str(parts))
					break
			check((f.over() or f.clock==1500) and f.ward>=0 and f.eggs>=0 and f.eggs<=6,"配装时间线 %s / %d"%[str(parts),combo])
func run():
	var count:=0
	var lab=Lab.new("",false)
	lab.data.sockets=[5,5,5,5,5,5]
	for part in 72:
		var slot:=Registry.slot_of(part)
		var uid:=lab.add_organ(part)
		var base:=lab.organ_effects(lab.organ(uid),slot)
		base.branch=""
		base.branch5=""
		var baseline:=[]
		for scenario in 3:baseline.append(probe(part,scenario,base))
		for tier in [3,5]:
			for opt in Lab.branch_options(part,tier):
				count+=1
				lab.apply_branch(uid,opt[0],tier)
				var fx:=lab.organ_effects(lab.organ(uid),slot)
				check(fx["branch" if tier==3 else "branch5"]==opt[0],"选项 %d %s"%[part,opt[0]])
				fx["branch5" if tier==3 else "branch"]=""
				var changed:=false
				for scenario in 3:
					if probe(part,scenario,fx)!=baseline[scenario]:
						changed=true
						break
				check(changed,"实效 %d +%d %s %s"%[part,tier,opt[0],opt[1]])
	check(count==288,"应有 288 项")
	# +5 催槽空槽/被动槽兜底验证
	var hf:=Circuit.new([0,2,47,6,7,8],true,true)
	hf.cd=[100,200,0,300,150,250]
	hf._branch_haste(0,2,"催被动胸兜底")
	check(hf.cd[3]==240,"指定被动槽时自动转催剩余CD最长的主动槽")
	var hf2:=Circuit.new([0,2,4,6,7,8],true,true)
	hf2.cd=[100,200,0,300,150,250]
	hf2._branch_haste(0,2,"主动槽已就绪不转嫁")
	check(hf2.cd[3]==300,"指定主动槽已就绪时不抢摆轮胸转嫁生态")
	full_loadouts()
	print("ORGAN_BRANCH_TESTS options=",count," checks=",checked," failed=",failed)
	quit(1 if failed else 0)
