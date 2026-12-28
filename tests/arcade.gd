extends "res://tests/hitstop.gd"
var b
var p
var c
var visual=DisplayServer.get_name()!="headless"

func drain_audio():
	# Fast single-frame trials can queue hundreds of voices. Let the mixer
	# consume its stop commands in real time, independent of frame delta.
	b.home(ui)
	ui.queue_free()
	await process_frame
	var until=Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<until: await process_frame

func advance(n):
	for i in n: b.tick()

func hold(k,down=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	ui._input(e)

func chord(keys):
	for code in keys: hold(code)
	for code in keys: hold(code,false)

func snap(id):
	if not visual: return
	ui.queue_redraw()
	await settle()
	var pic=root.get_texture().get_image()
	pic.resize(960,576,Image.INTERPOLATE_LANCZOS)
	pic.save_png("res://.local/arc-"+id+".png")

func reset():
	b.restart()
	p=g.fighters[0]
	c=g.fighters[1]

func chain(steps):
	reset()
	var count=0
	for buttons in steps:
		chord(buttons)
		if buttons==[KEY_W]:
			advance(10)
			continue
		count+=1
		for i in 65:
			advance(1)
			if g.hits>=count: break
		expect(g.hits==count and p.combo==count,"chain %s %s vs %s %s tick %s gap %s %s/%s combo %s"%[b.history,count,p.state,c.state,p.tick,c.x-p.x,p.y,c.y,p.combo])

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	var old=ui.studio.applied
	var slot=ui.studio.book.selected
	await snap("home")
	key(KEY_1)
	g=b.a
	g.muted=true
	g.set_physics_process(false)
	reset()
	expect(b.practice and p.immortal and c.immortal,"free training")
	advance(4)
	await snap("free")
	key(KEY_TAB)
	await snap("list")
	advance(10)
	expect(g.clock==4,"guide pauses")
	key(KEY_ESCAPE)
	var bindings={"jab":[KEY_J],"straight":[KEY_D,KEY_J],"swing":[KEY_A,KEY_J],"hook":[KEY_A,KEY_U],"upper":[KEY_D,KEY_U],"low_punch":[KEY_S,KEY_J],"air_punch":[KEY_W,KEY_J],"light_kick":[KEY_K],"heavy_kick":[KEY_I],"sweep":[KEY_S,KEY_I],"side_kick":[KEY_D,KEY_K],"spin":[KEY_A,KEY_I],"fly":[KEY_W,KEY_K],"low_kick":[KEY_S,KEY_K],"knee":[KEY_D,KEY_I],"dodge_in":[KEY_D,KEY_SHIFT],"dodge_out":[KEY_A,KEY_SHIFT],"roll":[KEY_S,KEY_SHIFT],"tail":[KEY_L],"tide":[KEY_D,KEY_L],"geyser":[KEY_S,KEY_L],"throw":[KEY_J,KEY_K],"finisher":[KEY_O],"super_wave":[KEY_L,KEY_O],"heavy":[KEY_U]}
	for mirror in [false,true]:
		g.mirrored=mirror
		for id in bindings:
			reset()
			var buttons=bindings[id].duplicate()
			if mirror:
				if buttons[0]==KEY_A: buttons[0]=KEY_D
				elif buttons[0]==KEY_D: buttons[0]=KEY_A
			chord(buttons)
			advance(4)
			expect(p.move.get("id",p.state)==id,"input %s got %s"%[id,p.state])
			advance(90)
			if id not in ["dodge_in","dodge_out","roll"]:
				expect(g.hits==1 and c.hp==500 and b.meter==150,"training hit "+id)
			expect(p.free_to_act() and p.y==0 and c.y==0,"complete "+id)
	g.mirrored=false
	reset()
	hold(KEY_U)
	advance(46)
	expect(p.move.get("id","")=="charge" and g.kit.charge_ticks>0,"charge")
	hold(KEY_U,false)
	advance(50)
	expect(g.damage>26,"charge damage")
	reset()
	hold(KEY_S)
	advance(8)
	expect(g.stance.action=="crouch","crouch")
	hold(KEY_SPACE)
	advance(3)
	expect(g.kit.shown(p)=="low_guard","low guard")
	hold(KEY_S,false)
	advance(10)
	expect(g.kit.shown(p)=="guard","guard")
	for id in ["block","broken","parry"]:
		reset()
		if id=="broken":
			p.shield=1
			p.guard_wait=80
		if id!="parry": hold(KEY_SPACE)
		c.store("jab")
		advance(8)
		if id=="parry": hold(KEY_SPACE)
		advance(4)
		expect(g.kit.shown(p)==id,"defense "+id+" got "+p.state)
		if id=="parry":
			hold(KEY_SPACE,false)
			key(KEY_U)
			advance(20)
			expect(g.hits==1,"punish after parry")
			chord([KEY_S,KEY_L])
			advance(28)
			expect(g.hits==2 and p.combo==2,"parry into heavy and geyser")
	reset()
	key(KEY_A)
	hold(KEY_A)
	advance(3)
	expect(g.sprint.action=="run","run")
	hold(KEY_A,false)
	advance(1)
	expect(g.sprint.action=="brake","brake")
	reset()
	hold(KEY_A)
	key(KEY_E)
	advance(1)
	expect(g.sprint.action=="retreat","dash back")
	reset()
	key(KEY_E)
	advance(1)
	expect(g.sprint.action=="dash","dash in")
	reset()
	hold(KEY_D)
	key(KEY_W)
	advance(4)
	expect(g.flight.action=="jump_fwd","forward jump")
	hold(KEY_D,false)
	advance(70)
	expect(p.y==0,"landing")
	reset()
	hold(KEY_A)
	key(KEY_W)
	advance(4)
	expect(g.flight.action=="jump_back","backward jump")
	reset()
	chord([KEY_S,KEY_SHIFT])
	advance(36)
	expect(p.x>c.x and p.face==-1,"side switch by roll")
	chord([KEY_A,KEY_J])
	advance(5)
	expect(p.move.get("id","")=="straight","new forward after roll")
	chain([[KEY_J],[KEY_D,KEY_J],[KEY_U],[KEY_A,KEY_I]])
	chain([[KEY_J],[KEY_D,KEY_J],[KEY_L],[KEY_D,KEY_L],[KEY_O]])
	await snap("combo")
	chain([[KEY_J],[KEY_D,KEY_U],[KEY_W],[KEY_J],[KEY_K]])
	key(KEY_F2)
	expect(g.behavior==1,"guard ai")
	chord([KEY_K,KEY_J])
	advance(50)
	expect(g.hits==1,"throw through guard")
	key(KEY_F2)
	advance(280)
	expect(g.fighters[0].hp==100 and g.fighters[1].combo_dmg>0,"active training")
	b.click("switch")
	reset()
	expect(not b.practice and not p.immortal and not c.immortal,"real duel")
	expect(p.max_hp==100 and p.hp==100 and c.max_hp==500 and c.hp==500 and c.trail==500.0,"boss starts at five times hero health")
	advance(90)
	key(KEY_O)
	advance(5)
	expect(b.meter==0 and p.move.is_empty() and b.notice>0,"deny meter")
	b.meter=50
	key(KEY_O)
	advance(4)
	expect(b.meter==0 and p.move.get("id","")=="finisher","spend 1")
	reset()
	advance(90)
	b.meter=150
	chord([KEY_O,KEY_L])
	advance(1)
	expect(b.meter==0 and p.move.id=="super_wave","spend 3")
	advance(31)
	await snap("duel")
	advance(400)
	expect(b.meter>0,"earn meter")
	advance(4900)
	expect(b.result=="败北","AI finish")
	await snap("end")
	key(KEY_ENTER)
	expect(b.countdown>0 and b.result=="","rematch")
	reset()
	advance(90)
	c.hp=5
	c.x=p.x+67
	key(KEY_J)
	advance(22)
	expect(b.result=="胜利" and p.state=="win","victory")
	reset()
	advance(90)
	b.remaining=1
	advance(1)
	expect(b.result=="平局","draw")
	for sample in [[60,300,"平局"],[60,299,"胜利"],[60,301,"败北"]]:
		reset()
		b.countdown=0
		p.hp=sample[0]
		c.hp=sample[1]
		b.remaining=1
		advance(1)
		expect(b.result==sample[2],"timeout based on fraction %s"%[sample])
	reset()
	advance(90)
	c.hp=50
	b.remaining=1
	advance(1)
	expect(b.result=="胜利","time by hp")
	reset()
	key(KEY_ESCAPE)
	advance(100)
	expect(b.countdown==90,"pause")
	key(KEY_BACKSPACE)
	expect(b.page=="home" and ui.studio.applied==old and ui.studio.book.selected==slot,"restore lab settings")
	key(KEY_3)
	expect(ui.studio.page=="menu" and ui.studio.menu.ITEMS.size()==34,"old menu")
	for id in ["idle","walk","turn","jump_fwd"]:
		ui.studio.open(ui,id)
		if visual: await press("practice")
		else: ui.studio.click(ui,"practice")
		expect(b.playing() and b.practice and b.a.active,"open training from "+id)
		expect(ui.studio.applied==1 and ui.studio.choice("turn")==2,"current training poses")
		key(KEY_BACKSPACE)
		key(KEY_3)
	key(KEY_ESCAPE)
	expect(b.page=="home","return")
	print("Arcade: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
