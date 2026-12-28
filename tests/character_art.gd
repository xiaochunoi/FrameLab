extends "res://tests/feedback.gd"

const Atlas=preload("res://battle/character_atlas.gd")

func inspect():
	var art=g.stage.actors
	expect(art.textures.size()==3 and art.fierce.size()==2,"all sprite sheets")
	var n=0
	for sheet in art.cells.size():
		var raw=art.textures[sheet].get_image()
		for cell in art.cells[sheet]:
			var region=Rect2i(cell[0],cell[1],cell[2],cell[3])
			var bounds=raw.get_region(region).get_used_rect()
			expect(bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<region.size.x and bounds.end.y<region.size.y,"isolated pose %d"%n)
			expect(abs(bounds.end.y-region.size.y)<=3,"ground pivot %d"%n)
			n+=1
	expect(n==44,"44 distinct body frames")
	for face in [-1,1]:
		for theta in 16:
			var rad=theta*TAU/16.0
			var shifted=Atlas.clamp_x(240+202*face,Rect2(-54,-82,116,83),face,rad)
			for point in [Vector2(-54,-82),Vector2(-54,1),Vector2(62,-82),Vector2(62,1)]:
				var x=shifted+(point*Vector2(face,1)+Vector2(0,44)).rotated(rad).x
				expect(x>=1.9 and x<=478.1,"throw stays on stage")
	for move in Atlas.ATTACK:
		c.attack(move)
		c.tick=c.move.start
		expect(art.attack_pose(c)==Atlas.ATTACK[move]+2,"painted impact "+move)
		c.tick+=c.move.active
		expect(art.attack_pose(c)==Atlas.ATTACK[move]+3,"painted release "+move)
	p.change("hurt",28)
	p.last_damage=8
	expect(art.player_pose(p)==0,"light flinch")
	p.last_damage=20
	expect(art.player_pose(p)==2,"heavy recoil")
	p.y=-20
	p.vy=-4
	p.tick=5
	expect(art.player_pose(p)==5,"launched")
	p.vy=2
	expect(art.player_pose(p)==6,"falling")
	p.y=0
	p.tick=18
	expect(art.player_pose(p)==8,"propped")
	p.tick=26
	expect(art.player_pose(p)==10,"kneel")

func mixer():
	var audio=g.sound
	for key_name in audio.BUSES:
		var idx=AudioServer.get_bus_index(audio.BUSES[key_name])
		expect(idx>0,"bus "+key_name)
		audio.set_volume(key_name,0)
		expect(AudioServer.is_bus_mute(idx),"mute "+key_name)
		audio.set_volume(key_name,0.6)
		expect(absf(db_to_linear(AudioServer.get_bus_volume_db(idx))-0.6)<0.001,"gain "+key_name)
		audio.set_volume(key_name,1)
	expect(audio.beds.size()==2 and audio.beds[1].stream.get_length()>32,"music and wind")
	for id in audio.UI:
		audio.ui_cue(id)
		expect(audio.signals.any(func(v): return v.stream==audio.clips[audio.UI[id][0]]),"UI "+id)
	for id in ["kick","burst"]:
		c.attack(id)
		audio.boss_cue(c)
		var sample=audio.voices[posmod(audio.cursor-1,audio.voices.size())].stream
		expect(sample==audio.clips["rook_stomp" if id=="kick" else "rook_warn"],"boss tell "+id)
		c.tick=c.move.start-7
		audio.boss_cue(c)
		expect(audio.voices[posmod(audio.cursor-1,audio.voices.size())].stream==audio.clips["rook_mail"] or id=="burst","armor response")
	audio.silence()
	var call=audio.impact([["deep_call",1.0,-7.0]])
	for i in 55: audio.impact([["strike_light",1.0,-10.0]])
	expect(call.stream==audio.clips.deep_call and call.playing,"long call survives 55 samples")
	audio.pause_abyss(true)
	expect(call.stream_paused,"tail paused")
	audio.pause_abyss(false)
	expect(not call.stream_paused,"tail resumed")
	audio.silence()
	for v in audio.voices+audio.beds+audio.signals: expect(not v.playing,"no leftover")

func begin_move(id):
	if id=="heavy":
		p.attack("heavy")
		p.tick=-1
	else: g.kit.start(g,p,c,ui.studio.book.by_id[id])

func trials():
	for free in [true,false]:
		b.enter(free)
		for id in Profiles.MOVES:
			for mode in ["hit","whiff","guard","interrupt"]:
				place()
				if mode=="whiff":
					p.x=47
					c.x=438
				if mode=="guard":
					c.fixed_guard=true
					g.behavior=1
					c.change("guard")
				begin_move(id)
				b.tick()
				if mode=="interrupt":
					c.attack("jab")
					g.impact(c,p,c.move,p.pos()-Vector2(0,47))
					expect(p.state=="hurt","interrupted "+id)
				advance(102)
				# Throws beat guard intentionally. No other blocked move can
				# advance the damage counter or generate a hit confirmation.
				var lands=mode=="hit" or (id=="throw" and mode=="guard")
				var tag="%s %s %s"%[free,id,mode]
				expect(g.hits==int(lands) and bool(g.damage)==lands,"single contact "+tag)
				expect(g.blocks==int(mode=="guard" and id!="throw"),"block "+tag)
				expect(b.last_player_hit.is_empty()!=lands,"contact-only feedback "+tag)
				expect(not b.sea.live and b.loadout.fx.index<0,"clean tail "+tag)
		place()
		g.behavior=3
		c.change("guard")
		c.shield=5.0
		c.guard_wait=70
		begin_move("super_wave")
		advance(53)
		expect(g.hits==1 and c.shield_broken and b.last_player_hit.id=="super_wave","guard break")
		expect(g.sound.voices.any(func(v): return v.stream==g.sound.clips.deep_hit),"E after break")

func pose_snaps():
	b.enter(true)
	place()
	if visual:
		await settle()
		b.rest=false
	p.x=131
	c.x=351
	g.refresh()
	await snap("armor-duel")
	for id in ["kick","burst"]:
		b.phase=2 if id=="burst" else 1
		b.brain.strike(b,c,p,id)
		c.tick=c.move.start-6
		g.refresh()
		await snap("armor-"+id)
		c.tick=c.move.start
		g.refresh()
		await snap("armor-"+id+"-contact")
	for side in [1,-1]:
		place()
		p.x=240-202*side
		p.face=side
		c.x=240+202*side
		c.face=-side
		p.change("down")
		c.change("down")
		p.tick=24
		c.tick=24
		g.refresh()
		await snap("armor-edges-"+str(side))
		for id in ["tail","tide","geyser","charge","throw","finisher","fly","super_wave"]:
			place()
			p.x=240+137*side
			c.x=240+202*side
			p.face=side
			c.face=-side
			var restrained=id=="super_wave" and side==1
			g.sound.flash_strength=0.0 if restrained else 1.0
			g.sound.shake_strength=0.0 if restrained else 1.0
			begin_move(id)
			for j in 62:
				b.tick()
				if g.hits: break
			expect(g.hits==1,"corner hit "+id)
			if id in b.loadout.IDS:
				expect(b.loadout.fx.side==side,"matching effect direction "+id)
				expect(b.loadout.fx.point==b.focus,"actual effect origin "+id)
			if restrained:
				expect(g.stage.material==null and b.zoom_region().size==Vector2(960,540),"flash and push disabled")
			elif id=="super_wave":
				expect(b.zoom_region().position.x==0,"keep left wall in view")
			advance(3)
			await snap("armor-"+id+"-"+str(side))
			if id=="throw":
				advance(9)
				await snap("armor-throw-spin-"+str(side))
				advance(10)
				expect(b.loadout.fx.slam>=0 and b.loadout.fx.point==b.focus,"paint on landing")
				await snap("armor-throw-slam-"+str(side))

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
	g.muted=false
	place()
	inspect()
	mixer()
	trials()
	for repeat in 3:
		b.home(ui)
		b.open_vfx()
		var replica=b.workshop.second.get_child(0)
		expect(is_same(replica.actors,g.stage.actors) and is_same(replica.sheets,g.stage.sheets),"shared actor textures")
		b.home(ui)
	await pose_snaps()
	await drain_audio()
	print("Atlas and mixer: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
