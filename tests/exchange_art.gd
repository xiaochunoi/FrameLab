extends "res://tests/arcade.gd"

var ex
var drawn={}
func sample(f):
	var pose=ex.pose(g,f)
	if pose.is_empty(): return ""
	expect(ex.count(pose.id)>pose.frame and pose.frame>=0,"valid index "+str(pose))
	expect(abs(pose.face)==1,"valid face "+str(pose))
	drawn[pose.id+str(pose.frame)]=true
	return pose.id

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	key(KEY_1)
	g=b.a
	ex=g.stage.exchange
	g.set_physics_process(false)
	g.muted=true
	for side in [1,-1]:
		g.mirrored=side<0
		for chord_keys in [[KEY_S,KEY_SHIFT],[KEY_D,KEY_SHIFT],[KEY_A,KEY_SHIFT]]:
			reset()
			chord(chord_keys)
			for i in 34:
				advance(1)
				var id=sample(p)
				if p.state=="tech": expect(id!="","evade registered")
		for scenario in ["block","low_block","parry","broken","hit","burst","kick","cross"]:
			reset()
			if scenario=="broken":
				p.shield=1
				p.guard_wait=80
			if scenario in ["block","low_block","broken"]: hold(KEY_SPACE)
			if scenario=="low_block": hold(KEY_S)
			if scenario=="burst": c.energy=100
			c.store("kick" if scenario=="low_block" else scenario if scenario in ["burst","kick","cross"] else "jab")
			for i in 95:
				if i==8 and scenario=="parry": hold(KEY_SPACE)
				advance(1)
				var id=sample(p)
				if p.state in ["hurt","guard"]: expect(id!="","must have drawing "+scenario)
			if scenario=="low_block": hold(KEY_S,false)
			hold(KEY_SPACE,false)
		for heated in [false,true]:
			reset()
			if heated: b.phase=2
			chord([KEY_J,KEY_K])
			var sampled=false
			for i in 65:
				advance(1)
				var id=sample(p)
				var boss=sample(c)
				if g.kit.grabbed>0:
					sampled=true
					expect(id=="throw","grab hand")
					expect(boss in ["toss","toss_heated"],"grabbed boss")
			expect(sampled and g.hits==1,"single throw")
		reset()
		p.x=200
		c.x=200+side*150
		chord([KEY_J,KEY_K])
		for i in 42:
			advance(1)
			var pose=ex.pose(g,p)
			expect(pose.is_empty() or pose.frame not in [5,6,7],"miss lift")
			expect(sample(c)=="","whiff no toss")
		p.change("down")
		for i in 38:
			p.tick=i
			expect(sample(p)=="down","defeat")
	for id in ex.FILES:
		for i in ex.count(id): expect(drawn.has(id+str(i)),"never played "+id+str(i))
	print("Exchange: ",checks," checks, ",errors," failures")
	await drain_audio()
	quit(int(errors>0))

