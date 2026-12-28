extends "res://tests/feedback.gd"
# Run ./tools/regression.ps1 -Only art_finish -Rendered to also build the
# contact sheet. No replay data or player settings are written to the game.
var motion
var montage
var strip_count=0
var frame_count=0

func inspect_atlas(lib,ids):
	for id in ids:
		var count=lib.count(id)
		expect(count>=2 and lib.strips.has(id),"loaded "+id)
		if count<2 or not lib.strips.has(id): continue
		var sheet=lib.strips[id].get_image()
		var drawings={}
		strip_count+=1
		for i in count:
			var cell=sheet.get_region(Rect2i(i*384,0,384,288))
			frame_count+=1
			var r=cell.get_used_rect()
			var label="%s.%d"%[id,i]
			expect(r.size.y>=50 and r.size.x>=50,"body "+label)
			expect(Rect2i(1,1,382,286).encloses(r),"no clipping "+label)
			if id in motion.BASIC or id in ["enter","heavy","charge","tail","tide","finisher","super_wave"]:
				expect(r.end.y==264,"ground "+label)
			if (id in motion.BASIC and i==3) or (id=="heavy" and i==4):
				var pin=Vector2i(317,152)
				if id!="heavy":
					var m=ui.studio.book.by_id[id]
					pin=Vector2i(192+roundi(m.reach/p.SCALE),264+roundi(m.y/p.SCALE))
					if id=="side_kick": pin.x-=10
				expect(cell.get_pixelv(pin).a>0.5,"visible contact "+label+" at "+str(pin))
			drawings[hash(cell.get_data())]=true
		expect(drawings.size()>1,"changing poses "+id)

func capture(index):
	g.refresh()
	await settle()
	var raw=g.ring.get_texture().get_image()
	var tile=Vector2i(480,308)
	var x=roundi((p.x+c.x)*0.5)
	var center=Vector2i(g.stage.to_global(Vector2(x,160)))
	var pos=(center-tile/2).clamp(Vector2i.ZERO,raw.get_size()-tile)
	var cut=raw.get_region(Rect2i(pos,tile))
	cut.resize(360,231,Image.INTERPOLATE_LANCZOS)
	montage.blit_rect(cut,Rect2i(0,0,360,231),Vector2i(index%4*364,index/4*235))

func strikes(side):
	g.mirrored=side<0
	var ids=motion.BASIC+["heavy","air_punch","fly","low_punch","low_kick","tail","tide","geyser","charge","throw","finisher","super_wave"]
	for id in ids:
		place()
		p.x=240-side*32.5
		c.x=240+side*32.5
		attack(id)
		expect(g.hits==1 and b.last_player_hit.get("id","")==id,"contact "+id+str(side))
		if g.hits!=1: continue
		var lib=g.stage.exchange if id=="throw" else motion
		var pose=lib.pose(g,p)
		expect(pose.get("id","")==id and pose.get("face")==side,"correct drawing "+id+str(side))
		var index=4 if id=="heavy" else 2 if id in ["tail","tide","geyser","charge","low_punch","low_kick","fly","throw"] else 3
		expect(pose.get("frame",-1)==index,"impact cel "+id+str(pose))
		if id in b.loadout.IDS:
			var fx=b.loadout.fx
			expect(fx.contact==0 and fx.point==b.focus and fx.side==side,"splash registration "+id)
		if id=="super_wave":
			var cue=b.sea.deep_cue(b.sea.frame-b.sea.START,b.sea.age())
			expect(b.sea.live and cue.pos==b.focus and cue.cel==4,"snout aligned to contact")
		var duplicate_hit=g.hits
		advance(1)
		expect(lib.pose(g,p)==pose and g.hits==duplicate_hit,"held pose "+id)
		if visual and side>0: await capture(ids.find(id))
		advance(104)
		expect(g.hits==1 and p.y==0 and p.state=="idle" and not b.sea.live,"settled "+id)
	if visual and side>0:
		place()
		b.phase=2
		c.store("kick")
		advance(15)
		await capture(23)

func water():
	g.mirrored=false
	for id in b.loadout.IDS+["super_wave"]:
		place()
		p.x=58
		c.x=416
		attack(id)
		advance(90)
		expect(g.hits==0 and b.loadout.fx.index<0 and not b.sea.live,"clean miss "+id)
	for gap in [60,159,244]:
		place()
		p.x=98
		c.x=p.x+gap
		key(KEY_Y)
		var used={}
		for i in 100:
			advance(1)
			if not b.sea.live: continue
			var h=b.sea.age()
			var cue=b.sea.deep_cue(b.sea.frame-b.sea.START,h)
			used[cue.cel]=true
			if h==0: expect(cue.pos==b.focus,"super hit at gap "+str(gap))
			if visual and gap==159:
				if i==15: await snap("whale-rise")
				if i==26: await snap("whale-dive")
				if h==8: await snap("whale-break")
		expect(used.size()==6 and g.hits==1,"six whale drawings, one hit "+str(gap))

func rival():
	var art=g.stage.xuan
	for id in art.files():
		expect(art.sheets.has(id),"Xuanjiao sheet "+id)
		if not art.sheets.has(id): continue
		var sheet=art.sheets[id].get_image()
		for n in 12:
			var cell=sheet.get_region(art.region(n))
			var bounds=cell.get_used_rect()
			expect(bounds.has_area() and Rect2i(1,1,382,286).encloses(bounds),"Xuanjiao "+id+str(n))
			frame_count+=1
	for side in [-1,1]:
		g.mirrored=side<0
		for stage in [1,2]:
			for id in ["jab","cross","kick","burst","air"]:
				reset()
				b.phase=stage
				c.attack(id)
				var seen={}
				for tick in c.duration:
					c.tick=tick
					var cue=g.stage.RivalCue.pose(b,c)
					var pick=art.pose(g,c)
					var index=cue.frame if cue else pick[1] if pick else g.stage.actors.attack_pose(c)
					seen[index]=true
					if tick==c.move.start:
						if stage==2 and id in ["air","burst"]:
							expect(index==(2 if id=="air" else 3),"heated impact "+id)
						elif id!="air": expect(index%6==3,"phase %d impact %s"%[stage,id])
				expect(seen.size()>=4,"anticipate / swing / connect / return "+id)
	g.mirrored=false
	place()
	b.phase=2
	for left in range(80,44,-1):
		b.phase_flash=left
		var cue=art.pose(g,c)
		expect(cue[0]=="awaken" and cue[1]==(80-left)/4,"armour change")
		if visual and left==55:
			g.refresh()
			await snap("art-awaken")
	c.attack("burst")
	c.tick=c.move.start
	expect(g.stage.RivalCue.pose(b,c).id=="rival_rush","an attack immediately supersedes the phase animation")
	if visual:
		g.refresh()
		await snap("art-burst")

func ceremony():
	b.enter(false)
	reset()
	g.behavior=0
	g.cooldown=999
	var intro={}
	var salute={}
	for i in 89:
		advance(1)
		var pose=motion.pose(g,p)
		intro[pose.frame]=true
		salute[g.stage.RivalCue.pose(b,c).frame]=true
		if visual and i==26: await snap("art-intro")
	expect(intro.size()==4 and salute.size()==4 and g.clock==0,"independent bow before round")
	advance(1)
	p.x=205
	c.x=270
	c.hp=1
	key(KEY_J)
	for i in 50:
		advance(1)
		if b.result!="": break
	expect(b.result=="胜利","winning action")
	var victory={}
	for i in 40:
		advance(1)
		var pose=motion.pose(g,p)
		if pose.get("id","")=="celebrate": victory[pose.frame]=true
		if visual and i==12: await snap("art-ko")
	expect(victory.size()==4,"victory drawings")
	if visual: await snap("art-victory")

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	b.enter(true)
	g=b.a
	g.set_physics_process(false)
	g.muted=true
	reset()
	motion=g.stage.motion
	if visual:
		montage=Image.create(1452,1406,false,Image.FORMAT_RGBA8)
		montage.fill(Color("0a1022"))
	inspect_atlas(motion,motion.FILES)
	inspect_atlas(g.stage.exchange,g.stage.exchange.FILES)
	inspect_atlas(motion,g.stage.RivalCue.FILES)
	expect(g.stage.tide.tiles.size()==3,"scenery / water / spirit loaded")
	for side in [1,-1]: await strikes(side)
	if visual: expect(montage.save_png("res://.local/art-contact.png")==OK,"contact sheet")
	await water()
	await rival()
	await ceremony()
	print("Reviewed ",strip_count," strips plus ",g.stage.xuan.files().size()," atlases, ",frame_count," frames")
	await drain_audio()
	print("Art finish: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
