extends "res://tests/arcade.gd"

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	await snap("vfx-home")
	key(KEY_5)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	var l=b.workshop
	expect(l!=null and l.fx.sheets.size()==6,"vfx lobby")
	for i in 6:
		key(KEY_1+i)
		var shown=[{},{}]
		var landed=false
		var captured=false
		var max_charge=0
		var impacts=0
		for j in l.duration(b):
			advance(1)
			max_charge=maxi(max_charge,g.kit.charge_ticks)
			if l.fx.index<0: continue
			if l.fx.contact==0: impacts+=1
			for lane in 2:
				shown[lane][l.fx.frame(lane)]=true
			if l.fx.slam==0: landed=true
			if (i==4 and l.fx.slam==4) or (i!=4 and l.fx.contact==2):
				captured=true
				await snap("vfx-%d"%i)
			if (i==3 and g.kit.charge_ticks==19) or (i==4 and l.fx.grab==8): await snap("vfx-%d-pre"%i)
		print(l.IDS[i]," ",shown," ",g.hits," ",g.damage)
		expect(g.hits==1 and captured and impacts==1,"one visual and one actual contact "+l.IDS[i])
		expect(shown[0].size()==6 and shown[1].size()==6,"frames "+l.IDS[i])
		expect(i!=4 or landed,"throw impact at landing")
		expect(i!=3 or max_charge==l.HOLD,"held charge")
	advance(1)
	expect(g.clock==0 and g.hits==0,"loop")
	key(KEY_F)
	advance(12)
	expect(g.clock==6,"half")
	key(KEY_F)
	advance(12)
	expect(g.clock==9,"quarter")
	key(KEY_P)
	advance(10)
	expect(g.clock==9 and b.rest,"pause")
	key(KEY_PERIOD)
	expect(g.clock==10 and b.rest,"step")
	key(KEY_B)
	key(KEY_V)
	expect(l.mode==l.SOLO and l.choices[5]==1 and g.clock==10,"single paused")
	await press("pick0")
	expect(l.choices[5]==0,"mouse select")
	key(KEY_F)
	key(KEY_P)
	advance(22)
	await snap("vfx-solo")
	key(KEY_TAB)
	expect(l.mode==l.LIVE and g.clock==0,"live")
	key(KEY_1)
	key(KEY_Q)
	hold(KEY_A)
	advance(40)
	hold(KEY_A,false)
	key(KEY_ENTER)
	advance(27)
	expect(g.hits==0 and l.fx.contact<0,"whiff")
	key(KEY_R)
	g.fighters[0].x=288
	g.fighters[1].x=194
	chord([KEY_L])
	advance(19)
	expect(l.fx.index==0 and l.fx.side==-1 and g.hits==1,"native mirrored")
	await snap("vfx-live")
	key(KEY_F2)
	key(KEY_ENTER)
	advance(45)
	expect(g.hits==0 and g.blocks==1,"guard")
	key(KEY_F2)
	advance(100)
	expect(g.behavior==2 and g.clock==100,"cpu")
	key(KEY_F2)
	for i in 6:
		key(KEY_1+i)
		key(KEY_R)
		key(KEY_ENTER)
		advance(75)
		expect(g.hits==1,"live "+l.IDS[i])
	l.choice_path="res://.local/test-vfx-config.cfg"
	l.choices=[1,1,0,1,0,1]
	await press("save")
	l.choices.fill(0)
	l.load_choices()
	expect(l.save_status==1 and l.choices==[1,1,0,1,0,1],"per-skill persistence")
	key(KEY_TAB)
	key(KEY_T)
	advance(l.duration(b)+4)
	expect(b.rest and g.hits==1,"stop after one")
	key(KEY_T)
	expect(not b.rest and g.clock==0,"restart loop")
	key(KEY_ESCAPE)
	expect(b.workshop==null and g.stage.study_lane==-1,"exit")
	await press("go4")
	expect(b.workshop!=null,"reopen")
	key(KEY_ESCAPE)
	key(KEY_1)
	expect(b.practice and b.workshop==null,"training")
	key(KEY_BACKSPACE)
	key(KEY_2)
	expect(not b.practice and b.workshop==null,"versus")
	print("VFX: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
