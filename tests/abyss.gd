extends "res://tests/arcade.gd"

var heard=[]
func track(n):
	for i in n:
		var before=g.sound.cursor
		b.tick()
		while before!=g.sound.cursor:
			var voice=g.sound.voices[before]
			var id=g.sound.clips.find_key(voice.stream)
			if id.begins_with("deep_"): heard.append([id,g.clock])
			before=(before+1)%g.sound.voices.size()

func start_cast(gap=73,side=1):
	reset()
	b.countdown=0
	g.behavior=0
	b.meter=150
	p.x=240-gap*side*0.5
	c.x=240+gap*side*0.5
	p.face=side
	c.face=-side
	c.fixed_guard=false
	heard.clear()
	chord([KEY_L,KEY_O])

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
	expect(g.sound.clips.deep_call.get_length()>3.5,"full whale phrase")
	for practice in [true,false]:
		b.enter(practice)
		for side in [1,-1]:
			for gap in [65,159,247]:
				start_cast(gap,side)
				track(18)
				expect(b.sea.live and b.sea.side==side and b.sea.veil.visible,"active and facing")
				expect(heard==[["deep_call",1],["deep_charge",1],["deep_rush",16]],"windup "+str(heard))
				for t in 25:
					track(1)
					if g.hits>0: break
				expect(g.hits==1 and b.sea.age()==0 and b.focus==b.sea.hit_point,"contact aligned %d"%gap)
				expect(heard.back()==["deep_hit",g.hit_at],"E on contact")
				expect(g.stage.material==b.sea.flash,"impact frame")
				expect(b.meter==(150 if practice else 0),"cost")
				track(3)
				if side==-1 and not practice and gap==159: await snap("deep-left")
				track(10)
				expect(heard.back()==["deep_wash",g.hit_at+12],"splash delay")
				track(97)
				expect(not b.sea.live and not b.sea.veil.visible and g.stage.material==null,"no residue")
				expect(g.damage==42 and heard.size()==5,"one hit and five cues")
	b.enter(true)
	start_cast(330)
	track(120)
	expect(g.hits==0 and heard.size()==3 and not b.sea.live,"no impact on whiff")
	start_cast()
	c.fixed_guard=true
	c.change("guard")
	g.behavior=1
	track(110)
	expect(g.blocks==1 and heard.size()==3 and g.hits==0,"guard has no E")
	start_cast()
	track(8)
	p.change("hurt",20)
	track(50)
	expect(heard.size()==2 and not b.sea.live and not b.sea.veil.visible,"interruption cancels cues")
	start_cast()
	track(12)
	key(KEY_ESCAPE)
	track(20)
	expect(g.clock==12 and b.rest,"pause")
	key(KEY_ESCAPE)
	track(30)
	expect(heard.size()==5,"resume")
	key(KEY_R)
	expect(not b.sea.live and not b.sea.spray.visible,"restart")
	key(KEY_F3)
	start_cast()
	track(110)
	expect(heard.is_empty() and g.hits==1,"old training mode")
	key(KEY_F3)
	key(KEY_M)
	start_cast()
	track(110)
	expect(heard.is_empty() and g.hits==1,"mute")
	key(KEY_M)
	b.enter(false)
	start_cast()
	b.meter=149
	track(90)
	expect(heard.is_empty() and not b.sea.live and g.hits==0,"meter required")
	start_cast()
	c.hp=1
	track(100)
	expect(b.result=="胜利" and heard.size()==5 and not b.sea.live,"finishing blow")
	b.home(ui)
	key(KEY_4)
	heard.clear()
	track(65)
	expect(heard.size()==5 and heard[3]==["deep_hit",g.hit_at],"preview D")
	key(KEY_A)
	heard.clear()
	track(69)
	expect(heard.is_empty() and g.hits==1,"preserve preview A")
	await drain_audio()
	print("Abyss: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
