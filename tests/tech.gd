extends "res://tests/hitstop.gd"
var book
var studio
var graphics=DisplayServer.get_name()!="headless"
func advance(count):
	for i in count: g.step()

func snap_move(tag):
	if not graphics: return
	if g and g.active: g.refresh()
	ui.queue_redraw()
	await settle()
	var shot=root.get_texture().get_image()
	shot.resize(1040,624,Image.INTERPOLATE_LANCZOS)
	shot.save_png("res://.local/skill-"+tag+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	studio=ui.studio
	book=studio.book
	book.path="res://.local/move-slot-test.cfg"
	book.equip(0)
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	key(KEY_BACKSPACE)
	key(KEY_M)
	expect(studio.page=="moves","M opens move library")
	expect(book.moves.size()==30 and book.by_id.size()==30,"thirty unique techniques")
	var view=studio.move_view
	var limit=30
	if OS.get_cmdline_user_args().size(): limit=int(OS.get_cmdline_user_args()[0])
	for i in limit:
		var m=book.moves[i]
		expect(view.n==i,"navigate "+m.id)
		expect(m.times.size()==7 and m.times[0]==0 and m.end>m.start,"timing "+m.id)
		for j in 6:
			studio.click(ui,"cell"+str(j))
			expect(view.tick==m.times[j] and not view.playing and book.frame(m,view.tick)==j,"select "+m.id)
		var strip=book.texture(m.id).get_image()
		expect(strip.get_size()==Vector2i(2304,288),"size "+m.id)
		for j in 6:
			var area=strip.get_region(Rect2i(j*384,0,384,288)).get_used_rect()
			expect(area.position.x>0 and area.position.y>0 and area.end.x<384 and area.end.y==264,"shoes "+m.id)
		view.seek(m.times[4]-1)
		if i in [0,7,15,20,23,25,28,29]: await snap_move(m.id)
		key(KEY_DOWN)
	view.select(ui,0)
	key(KEY_ENTER)
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.training,"trial")
	for side in [1,-1]:
		g.mirrored=side==-1
		for i in limit:
			var m=book.moves[i]
			g.reset()
			var p=g.fighters[0]
			var c=g.fighters[1]
			var origin=p.x
			book.selected=i
			key(KEY_K)
			var first=-1
			var tally=0
			var reacted=""
			var shown=false
			var frozen=false
			var used_grab=false
			for frame in range(125):
				g.step()
				if g.kit.shown(p)==m.id: shown=true
				if g.kit.reaction!="": reacted=g.kit.reaction
				if g.kit.grabbed>0: used_grab=true
				if g.hits>0 and first<0: first=frame
				if p.invul>0: tally+=1
				if frame==m.start and g.freeze_left.x>0: frozen=true
				if graphics and side==1:
					if (i in [0,6,7,12,20,24,25,28,29] and frame==m.start+m.active/2) or (i==27 and g.kit.grabbed==8) or (i in [17,18,19] and frame==20):
						await snap_move("trial-"+m.id)
			expect(shown,"shown "+m.id)
			if m.damage>0:
				expect(g.hits==1 and g.damage==m.damage,"hit "+m.id+" "+str(g.hits))
				expect(first>=m.start and first<m.times[4],"active "+m.id)
				if m.id=="throw": expect(used_grab,"throw captured")
			elif m.group==3:
				expect(tally==m.window[1]-m.window[0],"iframes "+m.id+" "+str(tally))
				expect((p.x-origin)*side*sign(m.travel)>0 and g.hits==0,"evade "+m.id)
			elif m.id in ["parry","block","broken"]: expect(reacted==m.id,"reaction "+m.id+" got "+reacted)
			expect(p.state=="idle" and p.y==0 and p.vy==0 and p.invul==0,"clean end "+m.id+" "+p.state)
	if limit==30:
		g.mirrored=false
		g.reset()
		book.selected=book.by_id.charge.number
		g.kit.queued=true
		g.held[KEY_K]=true
		advance(50)
		expect(g.hits==0 and g.kit.charge_ticks>0,"held charge delays contact")
		g.held.clear()
		advance(40)
		expect(g.hits==1 and g.damage>26 and book.current().damage==26,"hold scales damage, leaves preset unchanged")
		for m in book.moves:
			if m.damage<=0: continue
			g.reset()
			g.fighters[0].x=40
			g.fighters[1].x=440
			book.selected=m.number
			key(KEY_K)
			advance(95)
			expect(g.hits==0 and g.damage==0,"miss "+m.id)
		g.reset()
		g.behavior=1
		g.reset()
		book.selected=book.by_id["throw"].number
		key(KEY_K)
		advance(70)
		expect(g.hits==1 and g.blocks==0,"grab beats guard")
		g.behavior=0
		g.reset()
	book.equip(0)
	key(KEY_EQUAL)
	expect(book.current().id=="straight","cycle")
	key(KEY_BACKSPACE)
	expect(studio.page=="moves" and view.n==1,"back to selected technique")
	key(KEY_BACKSPACE)
	expect(studio.page=="menu","back to menu")
	studio.open(ui,"tab_live")
	var lane=g.links.lanes[0]
	key(KEY_K)
	advance(50)
	expect(lane.hits==1 and lane.damage==8,"live K")
	key(KEY_BACKSPACE)
	studio.open(ui,"fight")
	g.held[KEY_S]=true
	g.held[KEY_CTRL]=true
	advance(8)
	expect(g.kit.shown(g.fighters[0])=="low_guard","crouched guard")
	g.held.clear()
	advance(1)
	book.selected=6
	key(KEY_W)
	advance(12)
	key(KEY_K)
	advance(2)
	expect(g.fighters[0].state=="tech" and g.flight.action=="","air cancel")
	advance(65)
	expect(g.fighters[0].y==0,"air returns")
	print("Techniques: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
