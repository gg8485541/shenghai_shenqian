extends RefCounted
const Fight=preload("res://reef_fight.gd")
const PARTS=[1,2,9,3,0,2]
const ROOMS={"A":"进水口","B":"剥壳浅滩","C":"毒囊池","D":"汇流井","E":"止血龛","F":"蜕壳巢","G":"修复母虫","H":"铆骨司闸官"}
var lab
var r={}
func _init(store):
	lab=store
	r=lab.data.reef
	if r.is_empty():
		if lab.growth_active():lab.data.growth.steps=0
		r={"phase":"start","room":"A","hp":100,"ward":0,"cool":[],"charge":0,"depth":1,
		"path":"","visited":"","side":5 if int(lab.data.hunt)==2 else 4,"log":[],"amount":0,"points":0,
		"seed":randi()%10000000,"route":0,"goal":-1,"stop":"","wins":0}

func checkpoint():
	lab.data.reef=r
	lab.save()

func start_room(key):
	lab.data.dive_active=false
	r.room=key
	if key in ["B","C"]:r.path=key
	if key=="E":
		r.ward=maxf(0,(r.hp-75)*.5)
		r.hp=mini(100,r.hp+25)
		r.visited+="E"
		r.room="G"
	elif key=="A":
		r.path=""
		r.visited=""
	r.phase="fight"
	checkpoint()

func reward(species,broken,complete=true):
	var part=PARTS[species]
	var key=str(species)
	var rng=RandomNumberGenerator.new()
	rng.seed=int(r.seed)+int(r.depth)*10000+r.room.unicode_at(0)*50+species
	var elite=species==3
	var boss=species>=4
	if broken and not lab.data.genes.has(key):
		lab.data.genes[key]=true
		r.stop="新登记 · "+Fight.LIMBS[species]
		r.log.push_front(r.stop)
	if complete:
		lab.data.research[key]=int(lab.data.research.get(key,0))+(5 if boss else (3 if elite else 1))
	var rate=(85 if broken else 55) if elite else (42 if broken else 18)
	if boss or rng.randi_range(1,100)<=rate:
		var rarity=lab.roll_rarity(rng.randi_range(1,50000),int(lab.data.boss_wins))
		var first=true
		for o in lab.data.organs:
			if int(o.part)==part:first=false
		lab.add_organ(part,rarity,lab.roll_trait(rng.randi_range(1,50000)) if boss else "","boss" if boss else "drop")
		r.log.push_front("入库  "+lab.NAMES[part])
		if first:r.stop="首次获得 · "+lab.NAMES[part]
	else:
		var n=rng.randi_range(4,6) if elite else rng.randi_range(1,2)
		lab.data.samples[str(part)]=lab.samples_of(part)+n
		r.log.push_front(lab.NAMES[part]+"  样本 +"+str(n))

func settle(f):
	if r.phase!="fight" or r.room!=f.room:return
	var win=f.hp>0
	r.hp=f.hp
	r.ward=0
	r.cool=f.cd.duplicate()
	r.charge=f.pressure
	r.visited+=r.room
	if r.room=="H":
		lab.data.boss_fights+=1
		var c_delta=10+(20 if f.targets[0].hp*2<=f.targets[0].maximum else 0)
		r.points+=c_delta
		var c_umb=str(lab.active_culture().get("umbilical",""))
		var c_res=lab.advance_culture("reef:%d:%d:%s"%[int(r.seed),int(r.depth),str(r.room)],c_delta,c_umb!="" and f.umb_tags.has(c_umb))
		if c_res.get("matured",false):r.log.push_front(lab.message)
		if win or f.torn.size():reward(f.side,f.torn.size()>0,win)
		if win:
			lab.data.boss_wins+=1
			var hunt=int(lab.data.hunt)
			if hunt in lab.BOSS_PARTS and PARTS[f.side]!=hunt:
				lab.data.samples[str(hunt)]=lab.samples_of(hunt)+5
				r.log.push_front(lab.NAMES[hunt]+"  追猎样本 +5")
			elif hunt==PARTS[f.side]:r.stop="首领追猎完成"
			lab.data.nutrition+=12
			r.amount+=12
			r.wins+=1
			lab.grow(true)
			if int(r.depth)==2:lab.data.deep_clear=true
	else:
		if win:
			r.points+=10
			var c_umb=str(lab.active_culture().get("umbilical",""))
			var c_res=lab.advance_culture("reef:%d:%d:%s"%[int(r.seed),int(r.depth),str(r.room)],10,c_umb!="" and f.umb_tags.has(c_umb))
			if c_res.get("matured",false):r.log.push_front(lab.message)
		for i in f.creatures.size():
			var sp=f.creatures[i]
			if not f.active(i) or sp in f.torn:reward(sp,sp in f.torn,not f.active(i))
		if f.special and not lab.data.genes.has("early"):
			lab.data.genes.early=true
			r.stop="首次登记 · 抑制修复"
			r.log.push_front(r.stop)
	if not win:
		lab.grow(false)
		r.phase="lost"
	else:
		r.phase={"A":"fork","B":"D","C":"D","D":"rest","F":"G","G":"H","H":"bell"}[r.room]
	checkpoint()

func deeper():
	if r.phase!="bell" or r.depth!=1:return
	r.depth=2
	r.cool=[]
	r.charge=0
	r.stop=""
	start_room("A")

func candidates():
	var out=[]
	if lab.growth_active():
		var part=lab.organ(int(lab.data.growth.uid)).part
		for option in lab.growth_candidates():
			if option not in lab.species_instincts(part):out.append(option)
	return out

func finish(instinct=""):
	if instinct!="" and instinct not in candidates():return
	var title="撤离 · 生长回退" if r.phase=="lost" else "返航 · 通过 %d 段"%r.wins
	lab.data.report=[title+"    营养液 +%d"%r.amount,"所得实物与样本已保留，杂交页查看登记"]
	lab.data.reef={}
	if instinct!="":
		lab.withdraw_growth(instinct)
		lab.data.report.append(lab.message)
	elif lab.growth_active():lab.data.growth.steps=0
	lab.save()
