extends SceneTree
const Duel=preload("res://duel.gd")
var count=0
var bad=0
func check(pass_test,what):
	count+=1
	if not pass_test:
		bad+=1
		printerr("FAIL ",what)

func _init():
	for life in [40,4]:
		for route in ["shield","drill","bonus","skip"]:
			var d=Duel.new(life,route!="skip",route!="drill")
			d.target(int(route in ["shield","skip"]))
			for i in 2100:
				d.tick()
				if route=="bonus" and d.clock==850:
					d.action()
					d.action()
			var expected={"shield":[1700,life,8],"drill":[1300 if life==40 else 1200,life-4,0],"bonus":[1200,life,0],"skip":[2000,14,0] if life==40 else [800,0,0]}[route]
			check([d.clock,d.hp,d.armor]==expected,[route,d.clock,d.hp,d.armor])
	for item in [[399,20],[400,24],[599,24],[600,28],[749,28],[750,32],[800,32],[801,20]]:
		var d=Duel.new()
		d.clock=item[0]
		d.sever()
		check(d.power==item[1] and d.fired==(item[1] in [32,20]),item)
	var x=Duel.new(40,false)
	for i in 901: x.tick()
	x.action()
	x.action()
	check(x.boss==16 and not x.window and x.hp==40,"late")
	x=Duel.new()
	for i in 200:x.tick()
	x.target(1)
	for i in 300:x.tick()
	x.target(0)
	check(x.broken==1 and x.joints[0]==16 and x.aim==1,"weld")
	print("Duel checks: ",count," failures: ",bad)
	quit(bad)
