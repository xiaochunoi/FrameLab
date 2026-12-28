extends "res://tests/motion.gd"
const Air=preload("res://air_data.gd")

func shot(id):
	if DisplayServer.get_name()=="headless": return
	if g and g.active: g.refresh()
	ui.queue_redraw()
	await settle()
	var image=root.get_texture().get_image()
	image.resize(1120,672,Image.INTERPOLATE_LANCZOS)
	image.save_png("res://.local/air-"+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	var s=ui.studio
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	key(KEY_BACKSPACE)
	for i in 3: key(KEY_DOWN)
	await shot("menu")
	for m in Air.IDS.size():
		var id=Air.IDS[m]
		expect(s.menu.cursor==29+m,"menu focus "+id)
		key(KEY_ENTER)
		expect(s.page==id,"open "+id)
		var view=s.poses[id]
		expect(view.pick==1 and view.count==6,"B six poses")
		var im=view.strip.get_image()
		expect(im.get_size()==Vector2i(2304,288),"sheet size")
		for k in 6:
			var area=im.get_region(Rect2i(384*k,0,384,288)).get_used_rect()
			expect(area.end.y==264 and area.position.y>0 and area.size.y>70 and area.position.x>0 and area.end.x<384,"feet and edges %s %d %d"%[id,view.pick,k])
		key(KEY_P)
		key(KEY_BRACKETLEFT)
		expect(view.index_at(view.focus_tick())==5,"last drawing")
		key(KEY_RIGHT)
		expect(view.focus_tick()==0,"first drawing")
		key(KEY_N)
		expect(view.focus_tick()==1,"one frame")
		var mode=view.full
		key(KEY_F)
		expect(view.full!=mode and view.focus_tick()==1,"change playback scope")
		if view.full!=(m<3): key(KEY_F)
		key(KEY_I)
		view.go_drawing(4 if m<3 else 2)
		await shot(id)
		key(KEY_X)
		key(KEY_O)
		key(KEY_L)
		if m==2: await shot("solo")
		expect(s.choice(id)==1,"B "+id)
		key(KEY_BACKSPACE)
		key(KEY_RIGHT)
	s.open(ui,"jump_fwd")
	s.click(ui,"fall")
	expect(s.page=="fall" and s.poses.fall.launch==1,"follow previous takeoff")
	s.click(ui,"whole")
	var fall=s.poses.fall
	expect(fall.full and fall.duration()==58,"full sequence")
	fall.seek(42)
	await shot("touch")
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.links.air_start and g.links.playing,"air practice")
	for live in [true,false]:
		if not live:
			key(KEY_BACKSPACE)
			s.open(ui,"fight")
			expect(not g.links.air_start,"normal ring")
		var arena=g.links.lanes[0] if live else g
		for mirrored in [false,true]:
			if arena.mirrored!=mirrored: key(KEY_X)
			var side=-1 if mirrored else 1
			for kind in 3:
				var id=Air.IDS[kind]
				var direction=[0,side,-side][kind]
				var k=KEY_D if direction==1 else KEY_A
				for row in [1]:
					g.held.clear()
					if live: g.links.reset(g)
					else: arena.reset()
					var p=arena.fighters[0]
					var boss=arena.fighters[1]
					if live:
						expect(absf(p.x-boss.x)>=217,"room for a running jump")
					else:
						p.x=240-side*45
						boss.x=240+side*172
					var initial=p.x
					expect(s.choice(id)==row,"equipped jump B")
					if direction: hold(k,true)
					key(KEY_W)
					advance(1)
					if direction: hold(k,false)
					var flight=arena.flight
					expect(flight.action==id and flight.row==row and p.y==0 and p.state=="jump","start "+id)
					for t in range(1,Air.LAND_AT):
						advance(1)
						expect(is_equal_approx(p.y,-Air.height(kind,row,t)) and p.y<0,"arc "+str(t))
						expect(is_equal_approx(p.x-initial,side*Air.distance_at(kind,row,t)),"range "+str(t))
						expect(flight.action==(id if t<22 else "fall"),"current phase "+str(t))
						if t==21:
							expect(is_equal_approx(-p.y,Air.HEIGHT[kind][row]),"peak")
							var at=p.pos()
							arena.freeze_left.x=3
							advance(3)
							expect(p.pos()==at and flight.tick==21,"hitstop")
							if not mirrored and live and row==1: await shot("apex-"+id)
						if t==23:
							expect(flight.row==1,"mixed fall")
							if not mirrored and not live and row==1 and kind==0: await shot("regular")
					advance(1)
					expect(flight.action=="land" and flight.row==1 and p.y==0 and p.vy==0,"ground contact")
					expect(is_equal_approx(p.x-initial,side*Air.distance_at(kind,row,42)),"final position")
					advance(5)
					if not mirrored and live and kind==1 and row==1: await shot("ground")
					advance(10)
					expect(flight.action=="land","last frame")
					advance(1)
					expect(flight.action=="" and p.state=="idle","recovered")
		if live: g.links.reset(g)
		else: arena.reset()
		var actor=arena.fighters[0]
		key(KEY_W)
		advance(43)
		key(KEY_J)
		advance(1)
		expect(actor.state=="heavy" and arena.flight.action=="","land to punch")
		if live: g.links.reset(g)
		else: arena.reset()
		actor=arena.fighters[0]
		key(KEY_W)
		advance(9)
		actor.change("hurt",12)
		advance(1)
		expect(actor.state=="hurt" and arena.flight.action=="","air interruption")
		if live: g.links.reset(g)
		else: arena.reset()
		actor=arena.fighters[0]
		var forward=KEY_D if actor.face==1 else KEY_A
		var back=KEY_A if actor.face==1 else KEY_D
		var start=actor.x
		hold(forward,true)
		key(KEY_W)
		advance(4)
		hold(forward,false)
		hold(back,true)
		key(KEY_W)
		advance(30)
		expect(arena.flight.action=="fall" and arena.flight.tick==33,"no air re-jump")
		expect((actor.x-start)*actor.face<0,"steer in the air")
		advance(16)
		expect(arena.flight.action=="" and actor.state=="walk","walk out of landing")
		hold(back,false)
		advance(1)
		actor.x=42 if actor.face==1 else 438
		hold(back,true)
		key(KEY_W)
		advance(3)
		hold(back,false)
		advance(40)
		expect(actor.y==0 and actor.x==(38 if actor.face==1 else 442),"edge clamp")
		key(KEY_W)
		advance(2)
		expect(arena.flight.action=="jump_up" and actor.y<0,"jump out of landing")
	print("Air: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
