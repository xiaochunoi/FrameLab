extends "res://tests/chase.gd"

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	var b=g.links
	var s=b.chase
	var graphics=DisplayServer.get_name()!="headless"
	if graphics: await press("tab_stride")
	else: g.activate("tab_stride")
	expect(b.testing_stride and b.focus==1 and g.compare and b.choices[4]==2,"C step / B sync")
	for start in [6,7,9,15]:
		for i in 4:
			var last=0.0
			for t in range(0,start+3):
				var f=s.fraction(i,start,t)
				expect(f>=last and f<=1,"forward only")
				last=f
			expect(s.fraction(i,start,start+s.ENDS[i])==1 and s.fraction(i,start,start+s.ENDS[i]-1)<1,"arrival tick")
	if graphics: await press("pause_early")
	else: g.activate("pause_early")
	g.activate("freeze_range")
	key(KEY_J)
	for j in 100: g._physics_process(1.0/60)
	expect(g.paused and s.elapsed==[4,4,4,4],"pause 3 ticks early")
	var distance=[]
	for a in b.lanes: distance.append(roundi(a.fighters[0].x-a.push.fighter_x))
	expect(distance==[42,25,0,0],"positions at -3 F "+str(distance))
	await snap("stride-early")
	key(KEY_P)
	for j in 30: g._physics_process(1.0/60)
	expect(g.paused and s.first_stride==[42,42,42,21],"first active frame")
	expect(b.stun.contact==[20,20,20,-1],"D not yet touching")
	key(KEY_N)
	expect(b.caught==[true,true,true,false] and b.lanes[3].blocks==1 and b.stun.contact[3]==21,"late by one tick")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_L)
	expect(b.focus==3 and g.stage.game==b.lanes[3],"solo D")
	await snap("stride-late")
	var last_x=b.lanes[3].fighters[0].x
	ticks(5)
	expect(b.lanes[3].fighters[0].x==last_x,"hold feet on hitstop")
	ticks(60)
	for a in b.lanes: expect(absf(a.fighters[0].x-a.push.fighter_x-42)<0.01,"same final travel")
	g.activate("pause_early")
	g.activate("freeze_range")
	key(KEY_RIGHT)
	key(KEY_J)
	ticks(90)
	expect(b.playing and b.live.gap==21 and b.lanes[0].blocks==1,"carry D into live")
	key(KEY_UP)
	key(KEY_ENTER)
	expect(b.testing_stride and b.focus==3,"return via edit")
	key(KEY_L)
	key(KEY_LEFT)
	expect(b.testing_chase and b.focus==2,"previous chase page retained")
	key(KEY_J)
	ticks(90)
	expect(b.caught==[false,false,true,true],"distance study keeps original motion")
	key(KEY_RIGHT)
	key(KEY_I)
	key(KEY_J)
	ticks(19)
	key(KEY_J)
	ticks(90)
	expect(b.stun.contact==[20,20,20,21],"manual C buffer")
	key(KEY_SPACE)
	ticks(90)
	expect(not s.sampled.has(true) and b.lanes[0].swings==1,"no step without follow-up")
	key(KEY_I)
	key(KEY_X)
	key(KEY_J)
	ticks(90)
	expect(b.mirrored and s.first_stride==[42,42,42,21] and b.stun.contact==[20,20,20,21],"mirrored")
	key(KEY_X)
	for m in 4:
		for pre in 4:
			for cancel in 4:
				for hurt in 4:
					for dist in 4:
						b.open_tab(g,5)
						b.choices=[m,pre,cancel,hurt,dist,1]
						key(KEY_J)
						ticks(85)
						var contacts=b.stun.contact.duplicate()
						var combos=b.caught.duplicate()
						b.open_tab(g,b.Tabs.LIVE)
						for style in 4:
							b.choices[5]=style
							key(KEY_SPACE)
							ticks(85)
							var a=b.lanes[0]
							var expected=5+[4,8,12,18][cancel]+[9,7,6,15][m]
							if style==3 and dist==2: expected+=1
							if dist<2: expected=-1
							var ok=expected>=0 and expected<5+[10,15,16,21][hurt]
							expect(a.swings==2 and contacts[style]==expected and b.live.gap==expected,"real contact "+str(b.choices))
							expect(combos[style]==ok and b.live.combo==ok and a.blocks==int(expected>=0 and not ok),"actual outcome "+str(b.choices))
	print("Stride: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
