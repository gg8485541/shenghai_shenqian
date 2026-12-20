extends "res://circuit.gd"

const SPECIES=["血镰螳螂","清理蟹","毒蟾","修复母虫","铆骨司闸官"]
const LIMBS=["螳臂","蟹壳","毒囊","修复腺","肉钻","锯盾"]
var room=""
var creatures=[]
var torn=[]
var ward=0.0
var high=false
var side=4
var special=false
var grafts=[]
var sample=-1
var molted=false
var poison=0
var first_repair=400
var toughness=[]
var messages=[]
var reversed_at=-1
var counter=0
var flash_part=-1
var flash_tick=-1000
var assisted=true
var umb_tags={}

func enter(run):
	room=run.room
	high=int(run.depth)>1
	hp=int(run.hp)
	pressure=int(run.charge)
	ward=float(run.ward)
	creatures={"A":[0],"B":[1,0],"C":[0,2],"D":[0],"F":[1 if run.path=="B" else 2],"G":[0,3],"H":[4]}[room]
	if room=="D":
		if run.path=="B":ward=10
		else:poison=4
	if room=="H":side=int(run.side)
	if room=="C":focus=1
	first_repair=300 if high else 400
	next_heal=first_repair
	next_hit=470 if room=="H" else 350
	for i in 2:
		if i>=creatures.size():
			targets[i]=unit(1)
			targets[i].hp=0
			targets[i].respawn=99999999
			continue
		var species=creatures[i]
		var life=[248,330,235,400,1110][species]
		if room=="G" and i==0:life=360
		targets[i]=unit(roundi(life*(1.16 if high else 1.0)))
		targets[i].shell=[24,42,22,30,78][species]
		toughness.append(targets[i].shell)
	if run.cool.size()==6:
		for i in 6:
			if not effects.has(i) or effects[i].instinct!="irritable":cd[i]=int(run.cool[i])

func over():
	return hp<=0 or (not active(0) and not active(1))

func victim():
	return focus if active(focus) else (0 if active(0) else 1)

func part_at(i):
	return side if room=="H" else creatures[i]

func announce(s):
	messages.push_front(s)
	if messages.size()>3:messages.pop_back()
	note("graft",0,0,0,s)

func hit(i,damage,src,ctx=null,force=0):
	if not active(i):return
	var foe=targets[i]
	var before=foe.shell
	if i==victim() and src>=0:force+=ceili(damage*.23)
	if room=="H" and side==5 and foe.shell>0:damage*=.82
	if room=="B" and i==1 and targets[0].shell>0:damage*=.5
	super.hit(i,damage,src,ctx,force)
	if foe.hp<=0:foe.respawn=99999999
	if before>0 and foe.shell==0:
		var part=part_at(i)
		torn.append(part)
		umb_tags["break"]=true
		if part==3 and clock<first_repair:special=true
		grafts.append([part,maxi(clock+1,next_hit)])
		announce("拆下"+LIMBS[part]+"  ·  "+("自动接驳" if assisted else "按 E 借招"))

func mark(i,burn,amount):
	super.mark(i,burn,amount)
	if amount>0:umb_tags["burn" if burn else "bleed"]=true

func borrow():
	if grafts.is_empty():return
	var entry=grafts.pop_front()
	var part=entry[0]
	flash_part=part
	flash_tick=clock
	if part==4:
		reversed_at=entry[1]
		announce("夺钻成功  ·  继承蓄力")
		return
	match part:
		1,3,5:
			ward+=24 if part==5 else 10
			announce(LIMBS[part]+"  ·  护膜生成")
		_:
			announce(["逆斩","壳","毒液反喷","腺","逆转钻头"][part])
			for i in creatures.size():
				hit(i,94 if part==4 else 19,-1)

func enemy_step():
	if over():return
	if poison>0 and clock%100==0:
		poison-=1
		hit(0,targets[0].maximum*.025,-1)
	if not grafts.is_empty() and (assisted or clock>=grafts[0][1]):
		if assisted:borrow()
		else:grafts.pop_front()
	if reversed_at>=0 and clock>=reversed_at:
		reversed_at=-1
		next_hit=clock+350
		announce("逆转钻头  ·  贯穿反击")
		note("blast",0,0,94,"逆转钻头")
		hit(0,94,-1)
	if room=="G" and clock>=next_heal:
		next_heal+=400
		if active(0) and active(1) and targets[1].shell>0 and targets[1].drag<=clock and targets[0].shell>0:
			targets[0].shell=mini(toughness[0],targets[0].shell+16)
			note("repair",1,0,16)
			announce("母虫  ·  修复前排韧性")
	if clock<next_hit or over():return
	next_hit=clock+(350 if room=="H" else 390)
	var dmg=(13 if room=="H" else (8 if room=="G" else 5))+(3 if high else 0)
	if active(1) and creatures[1]==2 and targets[1].shell>0:dmg+=6
	if room=="H" and 4 in torn:dmg-=3
	# Every second ram shakes the pressure vessel even on a block.
	counter+=1
	if room=="H" and counter%2==0 and sample<0:
		var shock=8 if high else 4
		var cover=minf(ward,shock)
		ward-=cover
		var loss=ceili(shock-cover)
		hp=maxi(0,hp-loss)
		if loss>0:
			note("wound",-1,0,loss)
			announce("闸门震荡  ·  护膜可抵挡")
		if hp<=0:return
	if 0 in creatures and 0 in torn:dmg=maxi(1,dmg-1)
	if molted:
		molted=false
		announce("蜕壳吸收  ·  伤害 0")
		return
	if barrier!=null and clock<=shield_end:
		var ctx=barrier.source
		barrier=null
		umb_tags["block"]=true
		note("guard",1,0,0,"反锯")
		var off_sub=str(effects[1].get("sub_action","")) if effects.has(1) else ""
		if (sample==1 or off_sub=="molt_shell") and not special:
			molted=true
			special=true
			announce("换壳闸盾  ·  留下蜕壳")
		if effects.has(1):arm_attack(1,ctx)
		else:hit(victim(),12,1,ctx,6)
		send_signal(ctx,1,0,150)
		return
	if sample>=0:dmg=0
	var absorbed=minf(ward,dmg)
	ward-=absorbed
	var loss=ceili(dmg-absorbed)
	hp=maxi(0,hp-loss)
	if loss:note("wound",-1,0,loss)

func perform(slot,ctx,stored=0,joined=false):
	super.perform(slot,ctx,stored,joined)
	var sub=str(effects[slot].get("sub_action","")) if effects.has(slot) else ""
	if slot==0 and (sample==0 or sub=="retract_bleed"):
		announce("收钻  ·  血镰追加切割")
		mark(victim(),false,2)
		hit(victim(),14,0)
	if slot==0 and sub=="devour_bone":
		var v=victim()
		if active(v) and targets[v].hp*10<=targets[v].maximum*4:
			announce("噬岩螺旋颚  ·  活吞吐骨炮")
			hit(v,36,0)
	if sample==2 and slot==5:
		announce("落地  ·  腐蚀雾削弱目标")
		targets[victim()].weak=clock+330
