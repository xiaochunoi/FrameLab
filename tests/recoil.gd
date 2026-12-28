extends "res://tests/hitstop.gd"

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.seq=preload("res://sequence.gd").new()
	root.size=Vector2i(1600,960)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	var r=g.recoil
	var graphics=DisplayServer.get_name()!="headless"
	key(KEY_8)
	expect(g.layout=="recoil" and g.panel=="recoil","comparison shortcuts")
	var samples=Image.create(1160,800,false,Image.FORMAT_RGBA8)
	for mode in 2:
		g.seq.mode=mode
		for row in 4:
			g.seq.row=row
			g.reset()
			key(KEY_J)
			for j in 15: g.step()
			expect(g.hits==1 and r.age(g.fighters[0])==0,"contact held")
			for j in 5:
				g.step()
				expect(r.age(g.fighters[0])==j+1,"attacker time")
				if graphics and j==1:
					g.refresh()
					await settle()
					var seen={}
					for i in 4:
						var v=g.views[i]
						var snap_image=v.get_texture().get_image().get_region(Rect2i(75,65,290,200))
						seen[hash(snap_image.get_data())]=true
						if not mode: samples.blit_rect(snap_image,Rect2i(0,0,290,200),Vector2i(i*290,row*200))
					expect(seen.size()==4,"four distinct poses")
	if graphics: samples.save_png("res://.local/check-arms.png")
	g.seq.mode=0
	g.seq.row=2
	for reverse in [false,true]:
		g.mirrored=reverse
		var direction=-1 if reverse else 1
		for style in 5:
			g.activate("recoil"+str(style))
			g.choose_stops(Vector2i(3,8))
			g.reset()
			var p=g.fighters[0]
			var x=p.x
			var peak=0.0
			key(KEY_J)
			for j in 40:
				g.step()
				var slide=(x-p.x)*direction
				peak=maxf(peak,slide)
				expect(slide>=0 and slide<=18,"bounded slide")
				if j<13: expect(slide==0,"no recoil before own stop ends")
				if j==13: expect(g.freeze_left.y==4 and r.age(p)==1,"independent clocks")
			expect(peak==[0,0,0,18,9][style],"peak travel")
			expect(g.damage==16 and g.hits==1 and p.x==x and p.state=="idle","no drift or extra damage")
	g.mirrored=false
	g.reset()
	key(KEY_H)
	key(KEY_8)
	key(KEY_J)
	for j in 10: g._physics_process(1.0/60)
	expect(g.paused and r.age(g.fighters[0])==0,"contact paused")
	for j in 8: key(KEY_N)
	var time=g.clock
	var x0=g.fighters[0].move.recoil_x
	if graphics:
		await press("recoil3")
	else: g.activate("recoil3")
	expect(not g.compare and g.fighters[0].x==x0-18 and g.clock==time,"enlarge C on same frame")
	key(KEY_9)
	expect(g.fighters[0].x==x0-8 and r.style==4,"cycle D")
	key(KEY_9)
	expect(g.fighters[0].x==x0 and r.style==0,"back to original")
	key(KEY_H)
	g.activate("recoil3")
	for action in ["ai1","distance2"]:
		g.activate("ai0")
		g.activate(action)
		var start=g.fighters[0].x
		key(KEY_J)
		for t in 35:
			g.step()
			expect(r.age(g.fighters[0])==-1 and g.fighters[0].x==start,"no recoil on guard or miss")
	g.activate("distance1")
	g.fighters[0].x=41
	g.fighters[1].x=114
	g.repeat=true
	for j in 400:
		g.step()
		expect(g.fighters[0].x>=38 and g.fighters[0].x<=41,"wall and repeated punches")
	expect(g.hits>10,"repeat maintained")
	print("Recoil: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
