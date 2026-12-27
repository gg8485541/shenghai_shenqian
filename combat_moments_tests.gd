extends SceneTree
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
const Moments=preload("res://combat_moments.gd")
var checks:=0
var failures:=0
var events:Array=[]

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg," ",events)

func boss(zone:String,assisted:bool=true,side:int=4,mutations:Array=[]):
	events.clear()
	var f=Fight.new(Circuit.FIRE,true,true)
	f.enter({"zone":zone,"room":"H","depth":2,"hp":100,"charge":0,"ward":0.0,"path":"B","side":side,"cool":[],"seed":509,"mutations":mutations})
	f.assisted=assisted
	f.combat_moment.connect(func(key,idx,part):events.append([key,idx,part]))
	return f

func tear(f,left:int):
	f.targets[0].shell=1
	f.targets[0].windup=left
	f.targets[0].windup_max=200
	f.hit(0,1,0,null,90)

func _init():
	for zone in ["reef","bell","furnace","spire","chamber","endless"]:
		for ticks in [0,1,50,51]:
			var f=boss(zone,false)
			tear(f,ticks)
			check(f.grafts.size()==1 and events.is_empty(),zone+" manual pending")
			f.clock+=70
			f.borrow()
			var grade="perfect" if ticks in [1,50] else "borrow"
			check(events==[[grade,0,4]],zone+" grade "+str(ticks))
			check(f.reversed_at==180,zone+" unchanged schedule")
			f.targets[0].hp=1 if ticks<51 else 2000
			f.clock=f.reversed_at
			f.enemy_step()
			check(events.back()==["reversal" if ticks<51 else "counter",0,4],zone+" return")
			var n=events.size()
			f.enemy_step()
			check(events.size()==n and not f.reverse_from_boss,zone+" once")
		var shield=boss(zone,true,5)
		tear(shield,50)
		check(shield.reversed_at<0 and events==[["perfect",0,5]],zone+" defensive part")
		shield.hit(0,999999,0)
		check(events.size()==1,zone+" normal kill")
	var echo=boss("reef",true,4,["mut_pact_reclaim"])
	tear(echo,45)
	echo.borrow()
	check(events==[["perfect",0,4]],"echo has no repeated perfect")
	var shock=boss("bell")
	shock.boss_shock_wind=45
	tear(shock,0)
	check(events==[["interrupt",0,-1],["perfect",0,4]],"shock interrupted")
	var late=boss("reef")
	tear(late,30)
	late.targets[0].hp=1
	late.hit(0,30,0)
	late.clock=late.reversed_at
	late.enemy_step()
	check(events.size()==1,"unrelated kill before return")
	var fx=Moments.new()
	fx.mark("interrupt",0,Vector2.ZERO)
	fx.mark("break",0,Vector2.ONE)
	check(fx.marks.size()==1 and fx.marks[0].stopped,"one interruption")
	fx.start("perfect","",Vector2.ZERO)
	check(fx.speed()<1.0 and not fx.start("borrow","",Vector2.ZERO),"priority")
	fx.advance(0.35)
	check(fx.speed()==1.0,"slow ends")
	fx.start("reversal","",Vector2.ZERO)
	check(not fx.start("finish","",Vector2.ZERO) and fx.kind=="reversal","reversal precedence")
	fx.advance(1.1)
	check(fx.kind=="" and fx.fallen and fx.fall()==1.0,"end")
	print("COMBAT_MOMENTS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
