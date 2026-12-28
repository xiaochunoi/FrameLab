extends "res://tests/arcade.gd"

const INPUTS=[[KEY_L],[KEY_D,KEY_L],[KEY_S,KEY_L],[KEY_U],[KEY_J,KEY_K],[KEY_O]]
const MOCK="res://.local/saved-vfx-fixture.cfg"

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local"))
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	root.size=Vector2i(1600,960)
	b=ui.arcade
	b.home(ui)
	var layer=b.loadout
	var fixture=[1,0,1,0,1,0]
	layer.choice_path=MOCK
	layer.choices=fixture.duplicate()
	expect(layer.save_choices(),"write fixture outside real saves")
	layer.choices.fill(0)
	key(KEY_1)
	g=b.a
	g.muted=true
	g.set_physics_process(false)
	expect(b.skill_layer()==layer and layer.choices==fixture,"load on training entry")
	var textures=layer.fx.sheets.duplicate()
	expect(textures.size()==6,"six sheets")
	var editor=preload("res://battle/vfx_loadout.gd").new()
	editor.choice_path=MOCK
	editor.choices=[1,1,0,1,0,0]
	expect(editor.save_choices() and layer.choices==fixture,"stable mid-round")
	key(KEY_R)
	expect(layer.choices==editor.choices,"new choices after reset")
	editor.choices=fixture.duplicate()
	expect(editor.save_choices(),"restore fixture")
	key(KEY_R)
	for free in [true,false]:
		if not free:
			fixture=[0,1,0,1,0,1]
			var alternate=preload("res://battle/vfx_loadout.gd").new()
			alternate.choice_path=MOCK
			alternate.choices=fixture
			expect(alternate.save_choices(),"changed choices")
			b.click("switch")
		expect(b.practice==free and b.workshop==null and b.skill_layer()==layer,"normal arcade")
		expect(layer.choices==fixture,"fresh choices on mode switch")
		expect(layer.fx.sheets==textures,"texture cache")
		for i in 6:
			reset()
			b.countdown=0
			g.behavior=0
			b.meter=150
			p.x=205
			c.x=266 if i==4 else 278
			if i==3: hold(KEY_U)
			else: chord(INPUTS[i])
			var triggers=0
			var impacts=0
			var slams=0
			var frames={}
			for j in 115:
				if j==46 and i==3: hold(KEY_U,false)
				advance(1)
				var fx=layer.fx
				if fx.index<0: continue
				if fx.life==0: triggers+=1
				if fx.contact==0: impacts+=1
				if fx.slam==0: slams+=1
				frames[fx.frame(layer.choices[i])]=true
				if (i==4 and fx.slam==3) or (i!=4 and fx.contact==2):
					await snap("loaded-%s-%s"%[free,layer.IDS[i]])
			expect(frames.size()==6,"six frames "+layer.IDS[i])
			expect(triggers==1 and impacts==1 and g.hits==1,"one VFX and hit "+layer.IDS[i])
			expect(slams==int(i==4),"slam timing")
			expect(c.hp==500 if free else c.hp==500-g.damage,"health")
			expect(layer.fx.index==-1,"clean tail")
		if free:
			key(KEY_F3)
			expect(not b.feedback and not b.skill_layer(),"reference effects")
			key(KEY_F3)
			expect(b.skill_layer()==layer,"restore effects")
			key(KEY_F2)
			chord([KEY_L])
			advance(25)
			expect(g.blocks==1 and layer.fx.contact<0,"guard")
			key(KEY_F2)
			key(KEY_F2)
			chord([KEY_L,KEY_O])
			advance(42)
			expect(b.sea.live and b.sea.variant==3 and layer.fx.index==-1,"D preserved")
			key(KEY_R)
			expect(not b.sea.live and layer.fx.index==-1,"reset")
	reset()
	b.countdown=0
	g.behavior=0
	p.x=190
	c.x=259
	c.hp=1
	chord([KEY_L])
	advance(20)
	expect(layer.fx.index==0 and b.finish_delay>0,"KO freeze")
	advance(40)
	expect(layer.fx.index==-1 and b.result!="","KO cleanup")
	key(KEY_BACKSPACE)
	key(KEY_4)
	expect(not b.skill_layer() and b.ocean,"ocean independent")
	key(KEY_ESCAPE)
	var invalid=ConfigFile.new()
	invalid.set_value("choices","tail",7)
	invalid.save(MOCK)
	key(KEY_1)
	expect(not b.skill_layer(),"malformed choices safely bypassed")
	key(KEY_BACKSPACE)
	print("Saved VFX: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
