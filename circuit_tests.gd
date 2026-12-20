extends SceneTree
const Sim=preload("res://circuit.gd")
var total=0
var failed=0
func check(valid,label):
	total+=1
	if not valid:
		failed+=1
		printerr("FAILED ",label)
func _init():
	for build in [Sim.FIRE,Sim.BROOD]:
		for sync in [true,false]:
			var a=Sim.new(build,true,sync,50 if build==Sim.FIRE and sync else 0)
			for t in 6000:a.tick()
			print(build," pair ",sync," clock ",a.clock," hp ",a.hp," stats ",a.stats," combos ",a.combos," break ",a.broken)
			if sync:
				for line in a.history:print(line[0]," ",line[1])
			check(a.over() and a.hp>0,"winnable")
			check(a.combos>0 if sync else a.combos==0,"paired")
		for count in [1,6]:
			var a=Sim.new(build,true,true,50 if build==Sim.FIRE else 0,count)
			for step in 6000:
				a.tick()
				if step in [1999,5999]:print("targets ",count," t=",a.clock," ",a.stats," broadcast ",a.broadcasts)
			var last=[-100,-100,-100,-100,-100,-100]
			var safe=true
			for row in a.casts:
				if row[0]-last[row[1]]<35:safe=false
				last[row[1]]=row[0]
			check(safe,"35 tick spacing")
			check(a.broadcasts==a.stats[2][0] if build==Sim.FIRE else a.broadcasts==0,"one broadcast per ignition")
	var m=Sim.new()
	var ctx=m.root_event()
	m.send_signal(ctx,0,4,200)
	m.send_signal(ctx,0,4,100)
	m.send_signal(ctx,0,4,0,Sim.RESET)
	m.send_signal(ctx,0,4,0,Sim.FREE)
	m.resolve()
	m.tick()
	check(m.stats[4]==[0,0,1] and m.cd[4]==499,"free wins without cd cost")
	m.send_signal(ctx,0,4,99)
	m.resolve()
	check(m.cd[4]==499,"dedup")
	m.send_signal(m.root_event(),1,4,250,0,0,5)
	m.resolve()
	check(m.cd[4]==499,"max hops")
	m.send_signal(m.root_event(),2,0,500)
	m.resolve()
	m.tick()
	check(m.stats[0][1]==1 and m.pressure==0,"forced no pressure")
	m=Sim.new(Sim.BROOD)
	m.mark(0,false,5)
	m.slice_target(0,m.root_event())
	check(m.targets[0].blood==0,"eight stacks")
	m.mark(1,false,1)
	m.hit(1,100,1)
	m.hit(1,100,1)
	check(m.eggs==1,"one egg per corpse")
	m.perform(2,m.root_event())
	check(m.eggs==0 and m.flights.size()==3 and m.hits==3,"three insects")
	print("Circuit: ",total," checks / ",failed," failures")
	quit(failed)
