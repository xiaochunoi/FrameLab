extends "res://tests/arcade.gd"

var heard=[]
func collect(ticks):
	for i in ticks:
		var cursor=g.sound.cursor
		b.tick()
		while cursor!=g.sound.cursor:
			var voice=g.sound.voices[cursor]
			# A launched opponent also plays the ordinary ground landing cue.
			var source=g.sound.clips.find_key(voice.stream)
			if source!="dust": heard.append([source,g.clock,voice.pitch_scale])
			cursor=(cursor+1)%g.sound.voices.size()

func run():
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	b=ui.arcade
	b.home(ui)
	key(KEY_4)
	g=b.a
	g.set_physics_process(false)
	g.muted=false
	var o=b.ocean
	var stems=["fall","jaws","surf"]
	for i in 3:
		var id="ocean_"+stems[i]
		key(KEY_A+i)
		for part in o.MIXES[i]:
			var clip=g.sound.clips.get(part)
			expect(clip!=null and clip.stereo and clip.mix_rate==48000 and clip.get_length()>0.1,"load "+part)
		for half in [false,true]:
			if half!=o.slow: key(KEY_F)
			key(KEY_SPACE)
			heard.clear()
			collect(115*(2 if half else 1))
			var speed=0.5 if half else 1.0
			var planned=[[id+"_in",o.START,speed],[id+"_1",g.hit_at,speed]]
			if i==2:
				planned.append([id+"_2",g.hit_at+8,speed])
				planned.append([id+"_3",g.hit_at+16,speed])
			print(stems[i],heard)
			expect(g.hits==1 and g.damage==42 and o.hit==g.hit_at,"strike "+id)
			expect(heard==planned,"sound timing "+id)
		key(KEY_F)
		key(KEY_SPACE)
		heard.clear()
		collect(11)
		var active=g.sound.voices[posmod(g.sound.cursor-1,g.sound.voices.size())]
		key(KEY_F)
		expect(is_equal_approx(active.pitch_scale,0.5),"retime "+id)
		key(KEY_P)
		collect(12)
		expect(active.stream_paused and g.clock==11,"pause "+id)
		key(KEY_P)
		key(KEY_F)
		expect(not active.stream_paused and is_equal_approx(active.pitch_scale,1.0),"resume "+id)
		key(KEY_M)
		collect(80)
		expect(heard.size()==1 and g.hits==1,"mute "+id)
		key(KEY_M)
		key(KEY_SPACE)
		g.fighters[1].fixed_guard=true
		g.fighters[1].change("guard")
		g.behavior=1
		heard.clear()
		collect(100)
		expect(g.blocks==1 and g.hits==0 and heard.filter(func(v): return str(v[0]).begins_with("ocean_")).size()==1,"guard "+id)
		g.behavior=0
	key(KEY_D)
	heard.clear()
	collect(115)
	expect(heard.size()==5 and heard[3][0]=="deep_hit","unchanged D")
	await drain_audio()
	print("Ocean audio: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
