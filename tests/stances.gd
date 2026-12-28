extends "res://tests/hitstop.gd"
const Pose=preload("res://pose_data.gd")
var graphics=DisplayServer.get_name()!="headless"

func hold(code,pressed):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=pressed
	ui._input(e)

func capture(name):
	if not graphics: return
	ui.queue_redraw()
	await settle()
	root.get_texture().get_image().save_png("res://.local/pose-"+name+".png")

func click_id(id):
	if graphics: await press(id)
	else: ui.studio.click(ui,id)

func check_sheet(page):
	expect(page.pick==2,"C in "+page.action)
	var sheet=page.strip.get_image()
	expect(sheet.get_size()==Vector2i(2304,288),"six drawings")
	for k in 6:
		var rect=sheet.get_region(Rect2i(k*384,0,384,288)).get_used_rect()
		expect(rect.position.y>0 and rect.end.y==264,"floor")
		if k>0 and page.action!="turn":
			var dh=rect.size.y-page.heights[page.pick][k-1]
			expect(dh>=0 if page.action=="rise" else dh<=0,"ordered heights")
	for t in 18: expect(page.index_at(t)==t/3,"timing")

func advance(n):
	for j in n: g.step()

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	var s=ui.studio
	root.add_child(ui)
	root.size=Vector2i(1600,960)
	ui.set_process(false)
	key(KEY_BACKSPACE)
	key(KEY_DOWN)
	expect(s.menu.cursor==21,"down to turn")
	await capture("menu")
	for i in 3:
		var id=Pose.IDS[i]
		var page=s.poses[id]
		key(KEY_ENTER)
		expect(s.page==id and page.guide,"open "+id)
		check_sheet(page)
		key(KEY_P)
		expect(not page.playing,"pause")
		key(KEY_N)
		expect(page.tick==1,"frame step")
		key(KEY_BRACKETRIGHT)
		expect(page.tick==3,"drawing step")
		await click_id("cell3")
		expect(page.tick==9,"thumbnail")
		key(KEY_1)
		expect(page.pick==2 and page.tick==9,"locked to C")
		key(KEY_O)
		key(KEY_X)
		key(KEY_I)
		expect(page.ghost and page.mirror and not page.guide,"onion mirror guide")
		key(KEY_I)
		await capture(id+"-solo")
		key(KEY_L)
		await click_id("rate1")
		key(KEY_R)
		page.advance(0.2)
		expect(page.tick==3 and page.playing,"quarter speed")
		await click_id("loop")
		page.advance(2)
		expect(page.tick==17 and not page.playing,"one shot")
		key(KEY_BACKSPACE)
		expect(s.menu.cursor==21+i,"focus after return")
		key(KEY_RIGHT)
	expect(s.menu.cursor==21,"cycle new row")
	if graphics:
		for entry in range(21,24):
			await press("entry_"+str(entry))
			expect(s.page==Pose.IDS[entry-21],"click card")
			await press("menu")
	key(KEY_ENTER)
	await click_id("turn")
	await click_id("rise")
	expect(s.page=="rise","switch new pages")
	key(KEY_TAB)
	g=ui.arena
	g.set_physics_process(false)
	g.muted=true
	expect(g.links.playing,"live entry")
	var a=g.links.lanes[0]
	var p=a.fighters[0]
	var box=p.hurtbox()
	hold(KEY_CTRL,true)
	advance(30)
	expect(a.stance.action=="crouch" and a.stance.tick==17 and a.stance.row==2,"held low")
	expect(p.state=="idle" and p.hurtbox()==box,"unchanged hitbox")
	await snap("pose-live-crouch")
	hold(KEY_CTRL,false)
	advance(1)
	expect(a.stance.action=="rise" and a.stance.row==2 and a.stance.low_row==2,"mixed rise starts from prior low")
	advance(9)
	await snap("pose-live-rise")
	advance(9)
	expect(a.stance.action=="","idle after rise")
	hold(KEY_CTRL,true)
	advance(8)
	hold(KEY_CTRL,false)
	advance(1)
	expect(a.stance.action=="rise" and a.stance.tick>0,"release mid-bend")
	hold(KEY_CTRL,true)
	advance(1)
	expect(a.stance.action=="crouch" and a.stance.tick>0,"repress mid-rise")
	hold(KEY_S,true)
	advance(1)
	expect(a.stance.action=="" and p.state=="guard","guard priority")
	hold(KEY_S,false)
	hold(KEY_CTRL,false)
	var old=p.face
	key(KEY_X)
	p=a.fighters[0]
	expect(p.face==-old and a.stance.action=="turn" and a.stance.from_face==old and a.stance.row==2,"swap from old facing")
	advance(4)
	await snap("pose-live-turn")
	key(KEY_J)
	advance(1)
	expect(a.stance.action=="" and p.state=="heavy","punch cancels turn")
	advance(60)
	expect(a.hits==2,"unchanged combo")
	key(KEY_BACKSPACE)
	s.open(ui,"fight")
	key(KEY_X)
	expect(g.stance.action=="turn","normal turn")
	advance(19)
	hold(KEY_CTRL,true)
	advance(10)
	expect(g.stance.action=="crouch","normal crouch")
	key(KEY_W)
	advance(1)
	expect(g.stance.action=="" and g.fighters[0].state=="jump","jump priority")
	hold(KEY_CTRL,false)
	advance(50)
	s.open(ui,"rise")
	print("Stances: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
