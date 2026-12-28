extends "res://tests/feedback.gd"

var heard=[]
func listen(steps):
	for t in steps:
		var n=g.sound.cursor
		b.tick()
		while n!=g.sound.cursor:
			var voice=g.sound.voices[n]
			heard.append(g.sound.clips.find_key(voice.stream))
			n=(n+1)%g.sound.voices.size()

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	b.enter(true)
	g=b.a
	g.set_physics_process(false)
	g.muted=false
	var moves=Profiles.SWINGS.keys()
	expect(moves.size()==22,"22 additional attacks")
	for id in Profiles.MOVES:
		expect(id=="super_wave" or id in moves,"assigned "+id)
	for practice in [true,false]:
		b.enter(practice)
		for id in moves:
			for whiff in [true,false]:
				place()
				if whiff: c.x=437
				heard.clear()
				if id=="heavy":
					p.attack("heavy")
					p.tick=-1
				else: g.kit.start(g,p,c,ui.studio.book.by_id[id])
				listen(95)
				var air="strike_"+Profiles.SWINGS[id][0]
				var sound=Profiles.resolve(id).sound
				expect(air in heard,"swing %s %s"%[id,heard])
				expect("swing" not in heard and "power" not in heard,"no old cue "+id)
				expect(g.hits==(0 if whiff else 1),"contact "+id)
				for layer in sound:
					var key=layer[0]
					expect(key.begins_with("strike_") and g.sound.clips[key]!=null,"new clip "+key)
					var extra=1 if key==air else 0
					expect(heard.count(key)==extra+(0 if whiff else 1),"contact audio %s %s"%[id,heard])
				if id=="throw": expect(heard.count("strike_slam")==int(not whiff),"slam")
		for id in Profiles.RIVAL:
			place()
			c.x=p.x+56
			c.attack(id)
			heard.clear()
			listen(60)
			var swing=Profiles.CPU_SWINGS[id]
			expect("strike_"+Profiles.SWINGS[swing][0] in heard,"rival swing "+id)
			expect(Profiles.resolve(id,true).sound[0][0] in heard,"rival impact %s %s"%[id,heard])
	b.enter(true)
	place()
	g.behavior=1
	c.fixed_guard=true
	c.change("guard")
	heard.clear()
	chord([KEY_J])
	listen(30)
	expect("block" in heard and not "strike_light" in heard,"blocked punch")
	place()
	heard.clear()
	hold(KEY_U)
	listen(48)
	hold(KEY_U,false)
	listen(52)
	expect(heard.count("strike_focus")==1 and heard.count("strike_burst")==1,"charged hit "+str(heard))
	expect(Profiles.resolve("charge",false,42).sound[0][2]>Profiles.resolve("charge").sound[0][2],"charge gain")
	place()
	key(KEY_F3)
	heard.clear()
	chord([KEY_J])
	listen(32)
	expect("swing" in heard and not "strike_light" in heard,"old sound")
	await drain_audio()
	print("Strike sound: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
