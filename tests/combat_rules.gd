extends "res://tests/arcade.gd"

func setup_round(gap=65,behavior=0):
	g.behavior=behavior
	b.restart(false)
	b.countdown=0
	p=g.fighters[0]
	c=g.fighters[1]
	p.x=200
	c.x=200+gap
	p.face=1
	c.face=-1

func check_commands():
	for pair in [[KEY_J,KEY_K],[KEY_K,KEY_J],[KEY_L,KEY_O],[KEY_O,KEY_L]]:
		var id="throw" if KEY_J in pair else "super_wave"
		for delay in [0,1,3,4]:
			setup_round()
			chord([pair[0]])
			advance(delay)
			chord([pair[1]])
			advance(1)
			expect((p.move.get("id","")==id)==(delay<=3),"combo grace %s %s"%[pair,delay])
	setup_round(106)
	chord([KEY_J,KEY_K])
	advance(5)
	expect(p.move.get("id","")=="jab","too far for throw, first input wins")
	for dir in [-1,1]:
		for tap in [true,false]:
			setup_round()
			c.x=p.x+85*dir
			p.face=dir
			var back=KEY_A if dir==1 else KEY_D
			hold(back)
			chord([KEY_E])
			if tap: hold(back,false)
			advance(5)
			expect((p.x-200)*dir<0 and p.dash_sign==-dir,"retreat tap %s face %s"%[tap,dir])
	for k in [KEY_J,KEY_K]:
		setup_round()
		chord([KEY_W])
		advance(7)
		chord([KEY_I])
		advance(1)
		chord([k])
		advance(1)
		expect(p.move.get("id","")==("air_punch" if k==KEY_J else "fly"),"air queue priority")
	setup_round()
	chord([KEY_W])
	advance(38)
	chord([KEY_I])
	advance(9)
	expect(p.move.get("id","")=="heavy_kick","late landing buffer")
	setup_round()
	chord([KEY_W])
	advance(10)
	chord([KEY_I])
	advance(39)
	expect(p.move.is_empty() and b.queue.is_empty(),"expired attack not replayed")
	for k in [KEY_U,KEY_W,KEY_Y]:
		setup_round()
		hold(k)
		advance(11)
		var t=g.clock
		b.focus_lost()
		advance(20)
		expect(b.rest and t==g.clock and b.queue.is_empty() and g.held.is_empty(),"focus clears "+str(k))
		b.click("pause")
		advance(95)
		expect(g.hits<=1 and g.kit.charge_ticks==0 and p.free_to_act(),"resume once "+str(k))

func check_guard():
	for mode in [1,3]:
		setup_round(60,mode)
		chord([KEY_O])
		advance(64)
		expect(c.shield==(100 if mode==1 else 42),"shield after first O")
		chord([KEY_O])
		advance(48)
		if mode==1: expect(c.shield==100 and g.blocks==2,"infinite defense")
		else:
			expect(g.hits==1 and c.shield==0 and c.state=="hurt","second O breaks guard")
			advance(60)
			expect(c.state=="guard" and c.shield>=50,"broken shield recovers")
	setup_round()
	hold(KEY_SPACE)
	advance(2)
	expect(p.perfect>0,"fresh parry window")
	hold(KEY_SPACE,false)
	advance(1)
	hold(KEY_SPACE)
	advance(1)
	expect(p.perfect==0,"parry lockout on tapping")
	setup_round()
	hold(KEY_S)
	c.store("jab")
	advance(20)
	expect(not c.connected and p.state=="idle","duck high jab")
	for cmd in ["cross","kick"]:
		setup_round()
		hold(KEY_S)
		hold(KEY_SPACE)
		b.brain.strike(b,c,p,cmd)
		advance(32)
		expect(c.connected and p.shield<100,"low guard blocks "+cmd)

func check_evades():
	for pair in [[[KEY_E],0,3],[[KEY_SHIFT],2,12],[[KEY_A,KEY_SHIFT],1,11],[[KEY_S,KEY_SHIFT],3,19]]:
		setup_round(74)
		chord(pair[0])
		for t in pair[2]+2:
			b.tick()
			expect((p.invul>0)==(t>=pair[1] and t<pair[2]),"invul %s frame %d"%[pair[0],t])
		advance(30)
		if KEY_S in pair[0]: expect(p.x>c.x and p.face==-1,"roll crosses")
		else: expect(p.x<c.x,"step keeps side")
	for edge in [38,442]:
		setup_round(66)
		p.x=edge
		c.x=edge+(66 if edge==38 else -66)
		chord([KEY_S,KEY_SHIFT])
		advance(34)
		expect((p.x-c.x)*(edge-240)<0,"corner escape "+str(edge))

func check_counterplay():
	for id in ["jab","kick","burst","cross"]:
		b.drill=id
		setup_round(67,2)
		if id in ["jab","cross"]: hold(KEY_SPACE)
		for t in 90:
			b.tick()
			if c.state==id: break
		expect(c.state==id,"fixed drill "+id)
		if c.state!=id: continue
		if id in ["jab","cross"]:
			advance(c.move.start+4)
			hold(KEY_SPACE,false)
			chord([KEY_J])
			advance(12)
			expect(g.hits==1 and g.kit.reaction!="parry","block then punish "+id)
		else:
			advance(c.move.start-5)
			chord([KEY_S,KEY_SHIFT])
			advance(29)
			chord([KEY_U] if id=="burst" else [KEY_J])
			advance(15)
			expect(g.hits==1 and g.fighters[1].combo_dmg==0,"roll and punish "+id)
			if id=="kick":
				chord([KEY_A if p.x>c.x else KEY_D,KEY_J])
				advance(12)
				expect(g.hits==2 and p.combo==2,"kick punish chain")
	b.drill=""
	setup_round(66,2)
	c.hp=248
	c.change("hurt",15)
	advance(14)
	expect(b.phase==1 and c.state=="hurt","do not interrupt combo to change phase")
	advance(3)
	expect(b.phase==2 and c.hp==248 and b.phase_flash>0,"phase on safe neutral")
	setup_round(66,2)
	c.hp=470
	hold(KEY_A)
	advance(275)
	expect(c.combo_dmg>0,"punish retreat when behind")

func check_formal():
	b.enter(false)
	for k in [KEY_SPACE,KEY_A,KEY_D]:
		setup_round()
		b.countdown=40
		hold(k)
		chord([KEY_J])
		advance(41)
		expect(p.state==("guard" if k==KEY_SPACE else "walk") and p.perfect==0 and b.queue.is_empty(),"held at opening "+str(k))
	for hp in [500,10]:
		setup_round(62)
		c.hp=hp
		chord([KEY_H])
		advance(12)
		if hp==10: b.remaining=1
		b.tick()
		expect(g.kit.grabbed==16 and b.result=="","grab peak")
		if hp==10: chord([KEY_J])
		advance(42)
		expect(g.hits==1 and g.damage==19 and b.events.back().outcome=="slam","throw one contact and landing")
		if hp==10: expect(b.result_reason=="ko" and b.result=="胜利","lethal throw beats clock")
	for offset in [-1,0,1]:
		setup_round(65)
		g.kit.start(g,p,c,ui.studio.book.by_id.jab)
		p.tick=p.move.start-1
		c.attack("jab")
		c.tick=c.move.start-1+offset
		c.hp=3
		b.remaining=1
		if offset==1: p.tick-=1
		advance(22)
		expect(b.result_reason==("ko" if offset<=0 else "time") and (g.hits>0)==(offset<=0),"simultaneous priority "+str(offset))
	for gap in [62,215,324]:
		setup_round()
		p.x=55
		c.x=55+gap
		b.meter=150
		chord([KEY_Y])
		advance(96)
		expect(g.damage==(42 if gap<300 else 0) and b.meter==0,"super range and cost "+str(gap))
	setup_round(63,3)
	b.meter=150
	chord([KEY_Y])
	advance(36)
	expect(c.shield==0 and g.damage==42,"super breaks real guard")

func check_routes():
	var ground=[[KEY_J],[KEY_D,KEY_J],[KEY_L],[KEY_D,KEY_L],[KEY_O]]
	var aerial=[[KEY_J],[KEY_D,KEY_U],[KEY_W],[KEY_J],[KEY_K]]
	for practice_mode in [true,false]:
		b.enter(practice_mode)
		for coordinates in [[200,273],[273,200],[369,442],[111,38]]:
			for ground_route in [true,false]:
				setup_round()
				p.x=coordinates[0]
				c.x=coordinates[1]
				p.face=1 if c.x>p.x else -1
				c.face=-p.face
				var count=0
				for command in (ground if ground_route else aerial):
					var buttons=command.duplicate()
					if p.face==-1 and buttons[0]==KEY_D: buttons[0]=KEY_A
					chord(buttons)
					if buttons==[KEY_W]:
						advance(10)
						continue
					count+=1
					for i in 65:
						b.tick()
						if g.hits>=count: break
				var dmg=53 if ground_route else 36
				expect(g.damage==dmg and p.combo==count,"route %s %s %s got %d and %d"%[practice_mode,coordinates,ground_route,g.damage,p.combo])
				advance(58)
				expect(p.combo==0 and p.combo_clock==0,"combo ends on recovery")

# Start from a real blocked jab, take a small lead and attempt to run out
# the clock by rolling at the wall. No HP changes or cooldown overrides.
func check_retreat_loop():
	b.enter(false)
	b.rng.seed=1
	reset()
	b.easy=false
	hold(KEY_SPACE)
	advance(90)
	for i in 150:
		b.tick()
		if c.state=="jab" and c.connected and c.tick>=c.move.start+3: break
	hold(KEY_SPACE,false)
	chord([KEY_J])
	advance(9)
	expect(c.hp==494 and p.hp==100,"earned a lead")
	var direction=0
	var switches=0
	var cutoff=false
	for i in 1200:
		var back=KEY_D if c.x<p.x else KEY_A
		if direction!=back:
			if direction:
				hold(direction,false)
				switches+=1
			direction=back
			hold(back)
		var wall=442-p.x if back==KEY_D else p.x-38
		if wall<10 and absf(p.x-c.x)<78 and p.free_to_act() and not p.dash_cool and not g.stop:
			chord([KEY_S,KEY_SHIFT])
		b.tick()
		if not cutoff and c.state=="cross":
			expect(switches>=2 and c.move.start==21 and c.move.damage==13,"normal cross only after two visible escapes")
			cutoff=true
		if p.hp<100: break
	expect(cutoff and p.hp<100,"blind wall rolls lose the lead")

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	b.enter(true)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	b.rng.seed=31
	check_commands()
	check_guard()
	check_evades()
	check_counterplay()
	check_formal()
	check_routes()
	check_retreat_loop()
	print("Combat rules: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
