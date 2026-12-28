extends "res://tests/hitstop.gd"
const Data=preload("res://motion_data.gd")

func hold(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	ui._input(e)

func advance(count):
	for j in count: g.step()

func capture(id):
	if DisplayServer.get_name()=="headless": return
	g.refresh()
	ui.queue_redraw()
	await settle()
	var image=root.get_texture().get_image()
	image.resize(1000,600,Image.INTERPOLATE_LANCZOS)
	image.save_png("res://.local/move-"+id+".png")

func start_run(k):
	key(k)
	hold(k,true)
	advance(1)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	var s=ui.studio
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	key(KEY_BACKSPACE)
	key(KEY_DOWN)
	key(KEY_DOWN)
	for m in Data.IDS.size():
		var id=Data.IDS[m]
		expect(s.menu.cursor==24+m,"menu "+id)
		key(KEY_ENTER)
		expect(s.page==id,"open "+id)
		var study=s.poses[id]
		var count=8 if m==0 else 6
		expect(study.count==count,"frame count")
		var image=study.strip.get_image()
		expect(image.get_size()==Vector2i(count*384,288),"strip "+id)
		for k in count:
			var rect=image.get_region(Rect2i(k*384,0,384,288)).get_used_rect()
			expect(rect.size.y>70 and rect.position.y>0 and rect.end.y<=264 and rect.position.x>0 and rect.end.x<384,"bounds %s %d/%d"%[id,study.pick,k])
		key(KEY_P)
		key(KEY_BRACKETLEFT)
		expect(study.index_at(study.tick)==count-1,"last drawing")
		key(KEY_RIGHT)
		expect(study.tick==0,"wrap")
		expect(s.choice(id)==[1,2,1,2,2][m],"retained "+id)
		key(KEY_BACKSPACE)
		key(KEY_RIGHT)
	s.open(ui,"run")
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.links.playing and g.links.wide_start,"movement arena")
	for live in [true,false]:
		if not live:
			key(KEY_BACKSPACE)
			s.open(ui,"fight")
			expect(not g.links.wide_start,"restore close combat")
		var a=g.links.lanes[0] if live else g
		var dash=KEY_SHIFT if live else KEY_SPACE
		for mirrored in [false,true]:
			if a.mirrored!=mirrored: key(KEY_X)
			var fwd=KEY_A if mirrored else KEY_D
			var back=KEY_D if mirrored else KEY_A
			var side=-1 if mirrored else 1
			g.held.clear()
			a.reset()
			var p=a.fighters[0]
			var c=a.fighters[1]
			c.x=240+side*165
			p.x=240-side*80
			var start=p.x
			hold(fwd,true)
			advance(2)
			hold(fwd,false)
			expect(a.sprint.action=="" and is_equal_approx((p.x-start)*side,4.9),"single tap walks")
			advance(16)
			start_run(fwd)
			advance(9)
			expect(a.sprint.action=="run" and a.sprint.side==side,"run in either direction")
			if not mirrored: await capture("run-"+str(live))
			a.freeze_left.x=3
			var old_tick=a.sprint.tick
			start=p.x
			advance(3)
			expect(a.sprint.tick==old_tick and start==p.x,"hit stop")
			hold(fwd,false)
			advance(1)
			expect(a.sprint.action=="brake","release to brake")
			advance(19)
			expect(a.sprint.row==2 and is_equal_approx((p.x-start)*side,21.0),"C brake distance")
			advance(1)
			expect(a.sprint.action=="","brake ended")
			start_run(fwd)
			advance(4)
			hold(fwd,false)
			hold(back,true)
			advance(8)
			expect(a.sprint.action=="pivot","reverse")
			if not mirrored: await capture("pivot-"+str(live))
			advance(10)
			expect(a.sprint.action=="run" and a.sprint.side==-side,"reverse into run")
			key(KEY_J)
			advance(1)
			expect(p.state=="heavy" and a.sprint.action=="","attack interrupts run")
			hold(back,false)
			for retreat in [false,true]:
				var id="retreat" if retreat else "dash"
				var lane=2 if retreat else 1
				if live: g.links.reset(g)
				else: a.reset()
				p=a.fighters[0]
				c=a.fighters[1]
				c.x=240+side*165
				p.x=240
				if retreat: hold(back,true)
				key(dash)
				advance(1)
				if retreat: hold(back,false)
				expect(a.sprint.action==id and a.sprint.row==lane and p.invul==9,"dash input "+id)
				advance(8)
				if lane==2 and not mirrored and live: await capture(id)
				advance(7)
				expect(is_equal_approx((p.x-240)*side,float(Data.TRAVEL[id][lane][-1])),"travel "+id)
				advance(1)
				expect(a.sprint.action=="" and p.state=="idle" and p.invul==0,"dash reset")
			start_run(fwd)
			advance(70)
			expect((c.x-p.x)*side>=55 and c.x==240+side*165,"boss collision")
			hold(fwd,false)
			advance(24)
			start_run(back)
			advance(120)
			expect(p.x==(442 if mirrored else 38),"stage edge")
			hold(back,false)
			advance(24)
			start_run(fwd)
			p.change("hurt",12)
			advance(1)
			expect(a.sprint.action=="" and p.state=="hurt","hurt interrupts")
			hold(fwd,false)
	print("Movement: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
