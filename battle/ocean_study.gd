extends RefCounted
# Shared by the audition room and the live super. The arena owns all damage.
const Sea=preload("res://battle/undertow.gdshader")
const TITLES=["深海鲸落","鲸吞天地","怒海狂潮","深渊觉醒"]
const NOTES=["高空下坠  /  水柱冲天","巨鲸张口  /  横向吞没","三重浪峰  /  逐次推进","深海暗场  /  鲸影俯冲"]
const COLORS=[Color("80dfff"),Color("64ffcc"),Color("ffca73"),Color("c0acff")]
const INK=Color("0c1121")
const WHITE=Color("f0f6ff")
const MIST=Color("9cb0c9")
const START=9
const END=240
const TARGET=Vector2(309,164)
const MIXES=[
	["ocean_fall_in","ocean_fall_1"],
	["ocean_jaws_in","ocean_jaws_1"],
	["ocean_surf_in","ocean_surf_1","ocean_surf_2","ocean_surf_3"]
]
var variant=3
var auto_play=true
var slow=false
var subframe=0
var frame=0
var hit=-1
var veil
var spray
var sprites=[]
var hit_point=TARGET
var flash=ShaderMaterial.new()
var zoom_strength=1.0
var live=false
var side=1
var origin=150.0
var landing=TARGET.x
var miss=0

func attach(b):
	b.a.stage.actors.load_art()
	flash.shader=Shader.new()
	flash.shader.code="""shader_type canvas_item;
	uniform float gain : hint_range(0.0,1.0) = 0.7;
	void fragment() {
		float luma = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
		vec3 silhouette = mix(vec3(0.015,0.018,0.05), vec3(0.94,0.98,1.0), smoothstep(0.41,0.48,luma));
		COLOR.rgb = mix(COLOR.rgb, silhouette, gain);
	}"""
	var atlas=preload("res://battle/art_data.gd").read("res://art/ocean_atlas.png",Vector2i(1254,1254))
	# The painted gutters are offset from an exact 2x4 grid.
	var rows=[0,313,609,914,1254]
	for r in 4:
		for col in 2:
			var tile=atlas.get_region(Rect2i(col*627,rows[r],627,rows[r+1]-rows[r]))
			sprites.append(ImageTexture.create_from_image(tile))
	var stage=b.a.stage
	veil=ColorRect.new()
	veil.position=Vector2(-2,-2)
	veil.size=Vector2(484,274)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.show_behind_parent=true
	veil.material=ShaderMaterial.new()
	veil.material.shader=Sea
	stage.add_child(veil)
	spray=CPUParticles2D.new()
	spray.emitting=false
	spray.one_shot=true
	spray.amount=75
	spray.explosiveness=0.94
	spray.lifetime=0.62
	spray.direction=Vector2.UP
	spray.spread=63
	spray.gravity=Vector2(0,580)
	spray.initial_velocity_min=87
	spray.initial_velocity_max=302
	spray.scale_amount_min=1.0
	spray.scale_amount_max=3.0
	spray.color_ramp=Gradient.new()
	spray.color_ramp.colors=PackedColorArray([Color.WHITE,Color("6afafa00")])
	stage.add_child(spray)
	b.a.sound.clips["whale"]=b.a.sound.read_clip("abyss_call")
	b.a.sound.load_abyss()
	clear()

# In a match, align to the actual move tick and first contact. Once hit-stop
# begins, let the water, flash and audio finish on the presentation clock.
func clear():
	live=false
	veil.get_parent().material=null
	veil.hide()
	spray.hide()
	spray.emitting=false
	hit=-1
	frame=0
	origin=150.0
	side=1
	landing=TARGET.x
	hit_point=TARGET
	slow=false

func freeze(paused):
	spray.speed_scale=0.0 if paused else 1.0

func playback_rate():
	return 0.5 if slow else 1.0

func contact_sound():
	# Only the arena's real hit can start the impact sound, even in slow motion.
	return [[MIXES[variant][1],playback_rate(),-2.5]]

func cue(b):
	if b.a.muted: return
	var t=frame-START
	if variant!=3:
		var mix=MIXES[variant]
		if t==0: b.a.sound.impact([[mix[0],playback_rate(),-3.0]])
		# Two more painted wave fronts, eight frames apart, without extra damage.
		if variant==2 and age() in [8,16]:
			b.a.sound.impact([[mix[2 if age()==8 else 3],playback_rate(),-2.5]])
		return
	if t==0: b.a.sound.impact([["deep_call",1.0,-7.0],["deep_charge",1.0,-5.0]])
	if t==15: b.a.sound.impact([["deep_rush",1.0,-5.0]])
	if age()==12: b.a.sound.impact([["deep_wash",1.0,-6.5]])

func splash(b):
	hit=frame
	hit_point=b.focus
	landing=b.a.fighters[1].x
	if b.a.reduced: return
	spray.position=Vector2(landing,212) if variant==0 else hit_point
	spray.show()
	spray.restart()
	spray.emitting=true

func advance_live(b):
	var a=b.a
	var p=a.fighters[0]
	var casting=p.state=="tech" and p.move.get("id","")=="super_wave"
	if not live:
		if not casting or p.tick!=0 or not b.abyss_enabled(): return
		live=true
		variant=3
		side=p.face
		origin=p.x
		veil.visible=not a.reduced
		frame=START-1
	frame+=1
	if hit==-1:
		if not casting:
			a.sound.cut_windup()
			clear()
			return
		var gap=clampf((a.fighters[1].x-origin)*side,54,247)
		landing=origin+side*gap
		if a.hit_at==a.clock and b.last_strike.get("id","")=="super_wave":
			splash(b)
		elif p.connected or frame-START>=p.move.start+p.move.active:
			# A block dissipates at the guard. An air swing continues past it.
			if not p.connected: landing=origin+side*247
			miss=frame
			hit=-2
	if (hit==-2 and frame-miss>=13) or age()>=49:
		clear()
		return
	cue(b)
	sync(b)

func replay(b):
	var half=slow
	b.restart()
	slow=half
	if variant!=3:
		for id in MIXES[variant]: b.a.sound.ocean_part(id)
	veil.show()
	b.a.fighters[0].x=150
	b.a.fighters[1].x=TARGET.x
	frame=0
	subframe=0
	hit=-1
	hit_point=TARGET
	spray.hide()
	spray.emitting=false
	sync(b)

func pause(b,on):
	b.rest=on
	b.a.sound.pause_abyss(on)
	sync(b)

func key(b,k):
	if k in [KEY_A,KEY_B,KEY_C,KEY_D]: click(b,"v"+str(k-KEY_A))
	elif k in [KEY_1,KEY_2,KEY_3,KEY_4]: click(b,"v"+str(k-KEY_1))
	elif k in [KEY_LEFT,KEY_RIGHT]: click(b,"v"+str(posmod(variant+(1 if k==KEY_RIGHT else -1),4)))
	elif k in [KEY_ESCAPE,KEY_BACKSPACE]: click(b,"exit")
	elif k in [KEY_SPACE,KEY_ENTER,KEY_R,KEY_KP_ENTER]: click(b,"cast")
	elif k in [KEY_L,KEY_O] and Input.is_key_pressed(KEY_O) and Input.is_key_pressed(KEY_L): click(b,"cast")
	elif k==KEY_P: click(b,"pause")
	elif k==KEY_F: click(b,"speed")
	elif k==KEY_T: click(b,"repeat")
	elif k==KEY_M: click(b,"mute")

func click(b,id):
	match id:
		"exit": b.home(b.u); return
		"v0","v1","v2","v3":
			variant=int(id[1])
			replay(b)
		"cast": replay(b)
		"pause": pause(b,not b.rest)
		"speed":
			slow=not slow
			subframe=0
			if variant!=3: b.a.sound.ocean_rate(MIXES[variant],playback_rate())
		"repeat": auto_play=not auto_play
		"mute":
			b.a.muted=not b.a.muted
			b.a.sound.silence()
	sync(b)

func tick(b):
	if b.rest: return
	if slow:
		subframe=1-subframe
		if subframe!=0: return
	if frame>=duration():
		if auto_play: replay(b)
		return
	frame+=1
	var a=b.a
	if frame==START:
		b.queue.append({"id":"super_wave","key":KEY_O,"at":a.clock,"delay":0,"hold":false})
	a.step()
	if a.hits>0 and hit<0:
		splash(b)
	cue(b)
	sync(b)

func duration():
	return END if variant==3 else 134

func age():
	return frame-hit if hit>=0 else -1

func sync(b):
	var intensity=b.a.sound.flash_strength
	zoom_strength=0.0 if b.a.reduced else b.a.sound.shake_strength
	flash.set_shader_parameter("gain",intensity*(0.72 if age()==0 else 0.39))
	b.a.stage.material=flash if variant==3 and age() in [0,1] and not b.a.reduced and intensity>0 else null
	var strength=smoothstep(float(START),START+14.0,float(frame))*(1.0-smoothstep(17.0,47.0,float(age())))
	if hit==-2: strength*=1.0-smoothstep(0.0,13.0,float(frame-miss))
	veil.material.set_shader_parameter("depth",strength*[0.68,0.78,0.52,0.99][variant])
	veil.material.set_shader_parameter("phase",frame*0.048)
	veil.material.set_shader_parameter("pulse",clampf(age()/23.0,0,1))
	veil.material.set_shader_parameter("center",(hit_point-veil.position)/veil.size)
	veil.material.set_shader_parameter("tint",[Color("4b9dff"),Color("10b8ab"),Color("238ccd"),Color("5852ff")][variant])
	spray.speed_scale=0.0 if b.rest else 0.5 if slow else 1.0
	b.a.refresh()

func picture(s,index,pos,w,angle=0.0,alpha=1.0,tint=Color.WHITE,anchor=Vector2(0.5,0.5)):
	if alpha<=0.0: return
	var tex=sprites[index]
	var size=tex.get_size()*(float(w)/tex.get_width())
	s.draw_set_transform((s.offset+pos).round(),angle*side,Vector2(side,1))
	s.draw_texture_rect(tex,Rect2(-size*anchor,size),false,Color(tint,clampf(alpha,0.0,1.0)))
	s.local_at()

func ripple(s,pos,r,alpha):
	s.draw_set_transform((s.offset+pos).round(),0,Vector2(1,0.13))
	s.draw_arc(Vector2.ZERO,r,0,TAU,50,Color("6dfcff",alpha),4)
	s.draw_arc(Vector2.ZERO,r*0.82,0.1,3.5,25,Color("c6fbff",alpha),2)
	s.local_at()

func deep_cue(t,h):
	# Predict only the approach. The actual collision supersedes the
	# prediction, including boundary hits, moving targets and side changes.
	var gap=clampf(absf(landing-origin),54.0,247.0)
	var arrival=28.0+clampf((gap-108.0)/13.2,0.0,11.0)
	var lift=smoothstep(1.0,15.0,float(t))
	var dive=smoothstep(16.0,arrival,float(t)) if h<0 else 1.0
	var crest=Vector2(origin+side*minf(gap*0.69,125),79)
	var start=Vector2(origin-side*13,193).lerp(crest,lift)
	var aim=hit_point if h>=0 else Vector2(landing-side*minf(15,gap*0.1),174)
	var pos=start.lerp(aim,dive)
	pos.y-=sin(dive*PI)*12.0
	if h>0: pos+=Vector2(side*22,27)*smoothstep(0.0,15.0,float(h))
	var cel=0 if t<9 else 1 if t<15 else 2 if dive<0.32 else 3 if dive<0.74 else 4
	if h>=4: cel=5
	return {"pos":pos,"cel":cel,"lift":lift,"dive":dive}

func deep_descent(s,t,h,body,fade):
	var cue_data=deep_cue(t,h)
	var pos=cue_data.pos
	var dive=cue_data.dive
	var lift=cue_data.lift
	var size=174+lift*136+26*dive
	var visible_run=pos.x if side>0 else 480.0-pos.x
	size=minf(size,maxf(155.0,(visible_run-9.0)/0.85))
	# Tiny shoals split ahead of the spirit. All geometry is in stage
	# coordinates so the same framing works in the comparison window.
	for i in 12:
		var dir=1 if i%2 else -1
		var x=240+dir*(i*67%241+t*0.86+35*dive)
		var y=54+(i*87)%129+sin(t*0.12+i)*4
		var col=Color(0.36,0.8,1.0,0.28*body)
		s.poly([x-4*dir,y-2,x+4*dir,y,x-4*dir,y+2,x-2*dir,y],col)
	if h<0 and hit!=-2:
		var center=Vector2(landing,218)
		ripple(s,center,9+lift*41-30*dive,body*0.64)
		if dive>0.08:
			for i in 9:
				var a=pos-Vector2(side*(30+i*17),8+i*4)+Vector2(0,cos(i*17.0)*32)
				s.draw_line(a,a+Vector2(-side*(12+i*4),-8-i),Color(0.54,0.97,1.0,0.39*body*dive),1)
	s.tide.whale(s,cue_data.cel,pos,side,size,body)
	if h>=0:
		var up=smoothstep(-1.0,10.0,float(h))
		var spray_frame=6 if h<4 else 7 if h<13 else 8
		s.tide.foam(s,spray_frame,Vector2(landing,224),side,92+up*119,fade)
		# The second wave follows the wash cue, twelve ticks after impact.
		if h>=12:
			var wash=smoothstep(12.0,37.0,float(h))
			for way in [-1,1]:
				var at=Vector2(landing+way*(34+98*wash),222)
				s.tide.foam(s,6 if h<24 else 8,at,way,77-23*wash,fade*(1.0-wash)*0.87)
	s.local_at()

func back(s):
	var t=frame-START
	var h=age()
	if t<0 or h>49: return
	var rise=smoothstep(0.0,17.0,float(t))
	var fade=1.0-smoothstep(14.0,45.0,float(h))
	var dive=smoothstep(18.0,33.0,float(t)) if h<0 else 1.0
	var out=smoothstep(0.0,21.0,float(h))
	var body=rise*(1.0-smoothstep(4.0,19.0,float(h)))
	if hit==-2:
		body*=1.0-smoothstep(0.0,12.0,float(frame-miss))
		fade=body
	for j in 2:
		var q=fposmod(t+j*13,26.0)/26.0
		ripple(s,Vector2(origin,219),12+89*q,(1.0-q)*rise*fade)
	for j in 27:
		var pos=Vector2(fposmod(j*73.0+sin(j+t*0.09)*7,480),215.0-fposmod(j*39.0+t*(0.8+j%4*0.4),185))
		s.draw_circle(pos,1+j%3,Color("74ebff",rise*fade*0.42),false,1.0)
	match variant:
		0:
			# The snout leads the drop. Foam fans out along the floor.
			var fall=pow(clampf(t/32.0,0,1),1.8) if h<0 else 1.0
			ripple(s,Vector2(TARGET.x,217),20+68*fall,body)
			picture(s,1,Vector2(239+64*fall,26+153*fall+out*54),239,0.53+fall*0.42,body,Color.WHITE,Vector2(0.93,0.74))
		1:
			var mouth=0 if t<14 else 2 if t<24 else 3
			var jaw=Vector2(62+rise*114+dive*158+out*97,186-84*rise+62*dive-out*43)
			picture(s,mouth,jaw,284+rise*56,lerpf(-0.24,0.08,dive),body,Color.WHITE,Vector2(0.87,0.47))
		2:
			for i in 3:
				var path=t-7-i*8.0
				if path<0: continue
				var progress=clampf(path/25.0,0,1)
				var lead=lerpf(-10,319,progress)+maxf(0,path-25)*6.2
				var a=smoothstep(0.0,8.0,path)*(1-smoothstep(26.0,43.0,path))
				picture(s,4 if path<25 else 5,Vector2(lead,224),[278,214,315][i],0,a,Color.WHITE,Vector2(0.92,1))
		3:
			if s.motion.enabled and s.tide.tiles.has_all(["leviathan","foam"]):
				deep_descent(s,t,h,body,fade)
				return
			var aim=landing+side*21
			var start=origin+side*(51+rise*93)
			if live:
				start=origin+side*minf(144.0,absf(landing-origin)*0.9)*(0.35+rise*0.65)
				dive=smoothstep(18.0,28.0+clampf((absf(landing-origin)-90)/13.0,0,11),float(t)) if h<0 else 1.0
			var head=Vector2(lerpf(start,aim,dive)+side*out*62,177-93*rise+78*dive+out*26)
			picture(s,0 if t<23 else 1,head,295+rise*48,-0.14+0.30*dive,body,Color(0.90,0.98,1.22),Vector2(0.93,0.43 if t<23 else 0.73))
			if h>=0:
				picture(s,5,Vector2(landing+side*(-109+out*145),225),319,0,smoothstep(0.0,10.0,float(h))*fade,Color.WHITE,Vector2(.5,1))
	if h>=0:
		var burst=smoothstep(-2.0,9.0,float(h))
		var w=[346,232,233,272][variant]
		picture(s,6,Vector2(landing,226),w*(.36+.64*burst),0,1.0-smoothstep(11.0,24.0,float(h)),Color.WHITE,Vector2(.5,1))
		picture(s,7,Vector2(landing,226),w*(.7+.65*out),0,smoothstep(6.0,16.0,float(h))*fade,Color.WHITE,Vector2(.5,1))
	s.local_at()

func front(s):
	s.local_at()
	var h=age()
	if h<0: return
	var point=hit_point
	var accent=COLORS[variant]
	if h<13:
		var q=h/13.0
		var gain=0.4+0.6*s.game.sound.flash_strength
		for j in 14:
			var ray=Vector2.from_angle(j*TAU/14.0+0.14)
			var start=point+ray*(4+48*q)
			var reach=ray*(22+j%3*13)*(1.0-q)
			var orth=ray.orthogonal()*(3.5-3*q)
			s.draw_colored_polygon(PackedVector2Array([start-orth,start+reach,start+orth]),Color(WHITE if j%2 else accent,(1.0-q)*gain))
		if h<5: s.draw_circle(point,15-h*2.7,Color(Color.WHITE,gain))
		s.draw_arc(point,10+53*q,0,TAU,44,Color("c7ffff",1-q),2)
	if h<32:
		var k=h/32.0
		ripple(s,Vector2(landing,219),23+134*k,1.0-k)
		for sign_x in [-1,1]:
			for i in 7:
				var x=landing+sign_x*(18+k*(71+12*i))
				var y=219-sin(k*PI)*(8+i%4*4)
				s.draw_line(Vector2(x,y),Vector2(x+sign_x*14,y-3),Color("bcfaff",1-k),2)

func region():
	var h=age()
	var push=smoothstep(12.0,33.0,float(frame-START))*[.035,.045,.028,.076][variant]
	push+=.058*smoothstep(-1.0,3.0,float(h))
	push*=1-smoothstep(8.0,34.0,float(h))
	if hit==-2: push*=1.0-smoothstep(0.0,13.0,float(frame-miss))
	var trim=(Vector2(960,540)*minf(0.108,push)*zoom_strength).round()
	if live:
		# Keep the near wall in view on edge hits. Extreme separation leaves
		# less room for a push-in without cropping one of the silhouettes.
		var left=maxf(0,minf(origin,landing)-63.0)*2.0
		var right=maxf(0,480-maxf(origin,landing)-63.0)*2.0
		if left+right<trim.x: trim=(trim*((left+right)/maxf(1,trim.x))).floor()
		var center=clampf(lerpf(origin,landing,.61)/480.0,0,1)
		center=clampf(center,1-right/maxf(1,trim.x),left/maxf(1,trim.x))
		return Rect2((trim*Vector2(center,.73)).round(),Vector2(960,540)-trim)
	return Rect2((trim*Vector2(.59,.73)).round(),Vector2(960,540)-trim)

func button(u,id,caption,x,w,on=false):
	var hot=u.hit(id,x,894,w,46)
	var color=COLORS[variant]
	u.panel(x,894,w,46,color if on else Color("202c44") if hot else Color("161f33"),color if hot or on else Color("364560"),6)
	u.mid(caption,x,917,w,19,INK if on else WHITE,u.bold)

func paint(u,b):
	var accent=COLORS[variant]
	u.rect(0,0,1600,960,INK)
	u.draw_texture_rect_region(b.a.ring.get_texture(),Rect2(0,0,1600,900),region())
	b.Screen.fade(u,Rect2(0,0,1600,172),Color("070e22fa"),Color("07102200"),true)
	b.Screen.fade(u,Rect2(0,674,1600,100),Color("080f2000"),INK,true)
	u.rect(46,38,7,34,accent)
	u.label("大肥鱼   /   超必杀对比",74,55,29,WHITE,u.bold)
	u.label("ABCD     ·     选择即释放",407,56,19,MIST,u.bold)
	var state="已暂停" if b.rest else "待机" if frame<START else "蓄势" if hit<0 else "命中" if age()<16 else "余波" if age()<48 else "收招"
	u.label(state+"      %03d F   /   %03d F"%[frame,duration()],1000,55,21,accent,u.bold,552,HORIZONTAL_ALIGNMENT_RIGHT)
	u.rect(0,771,1600,189,INK)
	u.rect(42,768,1516,3,Color("31415f"))
	u.rect(42,768,1516*frame/float(duration()),3,accent)
	for i in 4:
		var x=42+i*383
		var over=u.hit("v"+str(i),x,789,367,86)
		var active=i==variant
		var col=COLORS[i]
		u.panel(x,789,367,86,Color("253049") if active or over else Color("131d31"),col if active or over else Color("34405c"),8)
		u.panel(x+16,805,54,54,col if active else Color("202e47"),Color.TRANSPARENT,6)
		u.mid("ABCD"[i],x+16,832,54,27,INK if active else col,u.bold)
		u.label(TITLES[i],x+87,817,23,col if active else WHITE,u.bold)
		u.label(NOTES[i],x+87,850,17,WHITE if active else MIST,u.regular)
		if active: u.draw_circle(Vector2(x+342,817),5,col)
	button(u,"exit","Esc   大厅",42,154)
	button(u,"mute","M   "+("已静音" if b.a.muted else "声音"),212,156)
	button(u,"repeat","T   "+("循环播放" if auto_play else "单次播放"),384,197,auto_play)
	button(u,"speed","F   "+("0.5 倍速" if slow else "1 倍速"),597,172,slow)
	button(u,"pause","P   "+("继续" if b.rest else "暂停"),785,158,b.rest)
	u.label("←  →    切换方案",994,917,19,MIST,u.bold)
	button(u,"cast","空格    再放一次",1252,306,true)
