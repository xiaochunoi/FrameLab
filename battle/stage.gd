extends "res://battle/puppet.gd"
const Backdrop = preload("res://battle/scenery.gd")
const Profiles=preload("res://battle/impact_profiles.gd")
const Portraits=preload("res://battle/character_atlas.gd")
const RivalCue=preload("res://battle/rival_cue.gd")
var actors
var motion=preload("res://battle/hero_motion.gd").new()
var exchange=preload("res://battle/exchange_art.gd").new()
var xuan=preload("res://battle/xuan_art.gd").new()
var tide=preload("res://battle/tidal_fx.gd").new()
var harbor=Sprite2D.new()
var reaction_override=-1
var spark_override=-1
var camera_override=-1
var push_override=-1
var recoil_override=-1
var recovery_override=-1
var study_lane=-1

func world_pos(f)->Vector2:
	var p=f.pos()
	if f.move.has("feedback"):
		p.x-=f.face*Profiles.recoil_offset(f.move.feedback,game.clock-f.move.contact_at)
	if f.cpu: p.x+=game.push.offset(push_override)
	else: p.x+=game.recoil.offset(f,recoil_override)
	return p
var game
var offset=Vector2.ZERO

func _ready():
	if reaction_override>0 or study_lane==1:
		sheets=game.stage.sheets
		actors=game.stage.actors
		motion=game.stage.motion
		exchange=game.stage.exchange
		xuan=game.stage.xuan
		tide=game.stage.tide
	else:
		actors=Portraits.new()
		for k in ["idle","walk","jump","dash","guard","hurt","down","win"]:
			load_art("hero",k,Fighter.FRAMES[k],192,144)
	var scenery=Backdrop.new()
	scenery.show_behind_parent=true
	scenery.moving_lanterns=true
	add_child(scenery)
	# Under the ocean shader and above the original study-room backdrop.
	harbor.show_behind_parent=true
	harbor.scale=Vector2(0.5,0.5)
	add_child(harbor)

func local_at(p:Vector2=Vector2.ZERO,side:int=1):
	draw_set_transform((offset+p).round(),0,Vector2(side,1))

func render_body(f):
	var at=world_pos(f)
	if game.matchplay and not f.cpu:
		# Keep the whale tail in frame when the fighter has her back to the
		# corner. No modification of x, hurtboxes, push or contact coordinates.
		var lead=54 if f.move.get("id","")=="fly" else 36
		at.x=clampf(at.x,(47 if f.face>0 else lead)-offset.x,(480-(lead if f.face>0 else 47))-offset.x)
	local_at(at,f.face)
	# A small value lift preserves the silhouette, face and costume through hit-stop.
	if not game.reduced and f.flash==4 and game.freeze_left[1 if f.cpu else 0]<=2:
		body_tint = Color.WHITE.lerp(Color(1.24,1.17,1.12),game.sound.flash_strength)
	if game.matchplay and motion.enabled:
		var drawn=exchange.render(self,f)
		if not drawn:
			if f.cpu: drawn=RivalCue.render(self,f) or xuan.render(self,f)
			else: drawn=motion.render(self,f)
		if drawn:
			body_tint=Color.WHITE
			return
	if game.matchplay and actors.render(self,f):
		body_tint=Color.WHITE
		return
	var id = ("rival/" if f.cpu else "hero/")+f.state
	var style=game.reaction if reaction_override<0 else reaction_override
	if not f.cpu and game.force_id>=0:
		game.force_data.draw_pose(self,f,game.force_id)
	elif f.cpu and game.kit.grabbed>0:
		var angle=(16-game.kit.grabbed)*TAU/16.0*game.kit.grab_side
		var pivot=Vector2(0,-44)
		var base=Transform2D(angle,Vector2(f.face,1),0,(offset+world_pos(f)+pivot-pivot.rotated(angle)).round())
		puppet("hurt",0,true,Reaction.key(Reaction.COMBINED,f.tick,f.duration),base)
	elif not f.cpu and game.kit.shown(f)!="":
		game.kit.draw(self,game,f,body_tint)
	elif not f.cpu and game.flight.action!="":
		game.flight.draw(self,game.ui.studio,f,body_tint)
	elif not f.cpu and game.sprint.action!="":
		game.sprint.draw(self,game.ui.studio,f,body_tint)
	elif not f.cpu and f.state=="idle" and game.stance.action!="":
		game.stance.draw(self,game.ui.studio,f,body_tint)
	elif not f.cpu and f.state=="walk":
		if game.matchplay: walk_contact(f)
		else: game.ui.studio.walk.battle_pose(self,f,body_tint)
	elif not f.cpu and f.state=="idle" and game.ui.studio.applied>=0:
		var study=game.ui.studio
		study.idle.sprite(self,study.applied,study.idle.index_at(f.step_clock),Vector2.ZERO,Fighter.SCALE)
	elif f.cpu and f.fall_pose()>=0:
		puppet("down",f.fall_pose(),true)
	elif f.cpu and f.state=="hurt" and style>0:
		var pose=Reaction.key(style,f.tick,f.duration)
		var base=Transform2D(0,Vector2(f.face,1),0,(offset+world_pos(f)).round())
		puppet("hurt",0,true,pose,base)
	elif f.state=="heavy":
		var index=game.recoil.style if recoil_override<0 else recoil_override
		var pace=game.recovery.style if recovery_override<0 else recovery_override
		var frame_index=game.recovery.frame(f,pace)
		if frame_index<0:
			sheet("hero/idle",(f.step_clock/8)%6,6,Rect2(-96,-128,192,144),body_tint)
			body_tint=Color.WHITE
			return
		if game.recoil.draw(self,f,index,(offset+world_pos(f)).round(),frame_index):
			body_tint=Color.WHITE
			return
		var pose=f.move.poses[frame_index]
		var tex=game.ui.sheets[pose.src.x][pose.src.y]
		var origin=(pose.offset-Vector2(192,264))*Fighter.SCALE
		draw_texture_rect(tex,Rect2(origin,Vector2(384,288)*Fighter.SCALE),false,body_tint)
	elif not sheet(id,f.frame(),Fighter.FRAMES[f.state],Rect2(-96,-128,192,144),body_tint):
		puppet(f.state,f.frame(),f.cpu)
	body_tint=Color.WHITE

func walk_contact(f):
	# The A drawings change every four ticks. Counter a small part of the
	# travel between drawings below the skirt. Move the entire shoe rigidly
	# and keep the ankle/foot silhouette, head, tail and attack origin intact.
	var walk=game.ui.studio.walk
	var back=int(f.walk_back)
	var speed=walk.Gait.speed(back)
	var tick=posmod(roundi(f.walk_distance/speed),32)
	var phase=tick/4
	var drift=(1.5-tick%4)*speed*(-1 if back else 1)
	# The passing pose (6) becomes a wide stance on pose 7. Both are already
	# far apart in the artwork, so release the offset across that boundary.
	if phase==6: drift*=1.0-tick%4/3.0
	if phase==7: drift=0.0
	if phase==0: drift*=tick%4/3.0
	drift=clampf(drift,-2.0,2.0)
	var target=Rect2((-walk.Gait.PIVOT*f.SCALE).round(),(walk.Gait.CELL*f.SCALE).round())
	var source=Rect2(Vector2(tick/4,0)*walk.Gait.CELL,walk.Gait.CELL)
	draw_step(walk.strips[back],target,source,drift)

func draw_step(tex,target,source,drift):
	var ratio=source.size.y/target.size.y
	var first=0
	var shift=0
	for row in range(102,112):
		var next=roundi(drift*0.86*smoothstep(102.0,111.0,float(row)))
		if next==shift: continue
		draw_walk_band(tex,target,source,first,row,ratio,shift)
		first=row
		shift=next
	draw_walk_band(tex,target,source,first,int(target.size.y),ratio,shift)

func draw_walk_band(tex,target,source,first,last,ratio,shift):
	var dest=Rect2(target.position+Vector2(shift,first),Vector2(target.size.x,last-first))
	var src=Rect2(source.position+Vector2(0,first*ratio),Vector2(source.size.x,(last-first)*ratio))
	draw_texture_rect_region(tex,dest,src,body_tint)

func telegraph(f):
	var burst=f.state=="burst"
	var left=f.move.start-f.tick
	var urgent=left<=7
	var y=-133 if urgent else -129
	var hot=Color("ff7854") if burst else Color("ffd564")
	# Silhouettes stay distinct in monochrome and when flash is disabled.
	if f.state=="cross":
		# The advancing body blow has a distinctly horizontal second beat.
		for i in (2 if urgent else 1):
			var x=i*9-6
			poly([x-4,y-9,x+3,y-9,x+10,y,x+3,y+9,x-4,y+9,x+3,y],INK)
			poly([x,y-7,x+2,y-7,x+8,y,x+2,y+7,x,y+7,x+5,y],LIGHT)
	elif burst:
		poly([-14,y,0,y-14,14,y,0,y+14],INK)
		poly([-11,y,0,y-11,11,y,0,y+11],hot)
		poly([-7,y,0,y-7,7,y,0,y+7],INK)
		box(-3,y-3,6,6,Color.WHITE)
		if urgent:
			for side in [-1,1]:
				poly([side*19,y-6,side*13,y,side*19,y+6],INK)
				poly([side*18,y-3,side*15,y,side*18,y+3],LIGHT)
	else:
		for level in (2 if urgent else 1):
			var top=y-5+level*8
			poly([-11,top+6,0,top-3,11,top+6,11,top+12,0,top+5,-11,top+12],INK)
			poly([-9,top+6,0,top,9,top+6,9,top+9,0,top+3,-9,top+9],hot)
	var width=roundi(24.0*left/f.move.start)
	box(-13,y+15,26,4,INK)
	box(-width*0.5,y+16,width,2,Color.WHITE if urgent else hot)

func action_fx(f):
	local_at(world_pos(f),f.face)
	var burning=f.cpu and game.matchplay and game.matchplay.phase==2 and motion.enabled
	var color = Color("ffab41") if burning else Color("50fff2") if f.cpu else Color("ff983b")
	if f.state=="dash" and not game.reduced:
		local_at(world_pos(f),f.dash_sign)
		for i in 8:
			box(-64+i%3*9,-68+i*8,26+i%4*6,1,Color(color,0.65))
	if f.move.is_empty(): return
	if game.matchplay and motion.enabled: tide.slash(self,f)
	var data = f.move
	# The overhead warning is gameplay information, including in reduced FX mode.
	if f.cpu and f.state in ["burst","kick","cross"] and f.tick<data.start:
		telegraph(f)
	if f.state!="burst" or game.reduced: return
	if f.tick<data.start:
		var r = (data.start-f.tick)*0.75+6
		var p = Vector2(0,-54)
		for i in 8:
			var v = Vector2.from_angle(i*PI/4+game.clock*0.12)
			stroke(p+v*r,p+v*r*1.6,1,color)
		return
	if f.tick>=data.start+data.active: return
	for dy in [-5,5]:
		stroke(Vector2(data.reach-30,data.y+dy),Vector2(data.reach,data.y+dy),4,color)
# Six to ten ticks, mostly travelling away from the attacking limb.

func hit_sparks(age:int,power:float):
	var heavy = power>=1.0
	var lifetime = 10 if heavy else 6
	if age>=lifetime: return
	var t = float(age)/lifetime
	var size = clampf(power,0.7,1.35)
	if age<3:
		var r = (3-age)*size
		box(-r,-r,2*r,2*r,LIGHT)
		box(-1,-1,2,2,Color.WHITE)
	for i in (7 if heavy else 5):
		var angle = [-1.26,-0.48,0.17,0.92,1.77,-2.1,2.5][i]
		var dir = Vector2.from_angle(angle)
		var dist = size*(4+(12+i%3*4)*t)
		var length = size*(4+i%3*2)*(1-t)
		var c = LIGHT if i%2 else GOLD
		stroke(dir*dist,dir*(dist+length),2 if age<3 else 1,Color(c,1-t*t))

func profile_sparks(a):
	var f=a.feedback
	var age=a.age
	var style=f.spark
	if style==0:
		hit_sparks(age,0.74)
		return
	var frames=game.sparks.frames[style]
	var mirror=Vector2(a.face,1)
	var origin=(offset+a.p).round()
	if age<frames.size():
		draw_set_transform(origin,f.angle*a.face,mirror*f.scale)
		draw_texture(frames[age],-Vector2.ONE*game.sparks.R,Color(1,1,1,lerpf(0.48,1.0,game.sound.flash_strength)))
	local_at(a.p,a.face)
	if f.kind=="spin" and age<9:
		# Two short tangential trails fan out along the swing.
		var t=age/9.0
		for i in 2:
			var start=PI*i+1.7*t-1.4
			draw_arc(Vector2.ZERO,15+24*t,start,start+1.5*(1-t),13,Color(0.85,1,1,0.88*(1-t)),2)
	elif f.kind=="launch" and age<10:
		for i in 4:
			var at=Vector2((i-1.5)*9,-age*(2.6+i%2))
			stroke(at,at+Vector2(2,-14+age),2,Color(1,0.95,0.78,1-age*0.1))
	elif f.kind in ["burst","final"]:
		# Follow the first flash with a pressure ring as hit-stop releases.
		var t=age-(f.stop-3)
		if t>=0 and t<10:
			var color=Color("7aefff") if f.kind=="final" or style==2 else Color("ffb962")
			color.a=0.82*(1-t/10.0)
			draw_arc(Vector2.ZERO,10+t*5.2,0,TAU,40,color,3.5-t*0.3)
		if f.kind=="final" and age<12:
			var r=9+age*4.0
			for i in 9:
				var v=Vector2.from_angle(i*TAU/9+0.2)
				stroke(v*r,v*(r+22-age),2,Color(0.68,0.96,1,1.0-age/12.0))

func foot_dust(age,skid):
	# A low, asymmetric burst of pixels. Keep the ankles unobstructed.
	if age>=15: return
	var t=age/15.0
	var fade=(1.0-t)*(1.0-t)
	for side in [-1,1]:
		if side==skid: continue
		var x=side*(14+(1.0-fade)*(21 if skid else 13))
		var span=2+roundi(fade*12)
		box(x-span/2,-1,span,2,Color(0.96,0.73,0.55,fade*0.64))
		for j in 5:
			var seek=(j*3+side+8)%5
			var dx=side*(j*3-4+t*(j+2))
			var dy=1+roundi(sin(t*2.8)*(3+seek*1.6))
			var width=maxi(1,roundi((5-seek)*fade))
			box(x+dx,-dy,width,1+int(j==1),Color(1.0,0.82,0.64,fade*0.86))

func effect(a):
	local_at(a.p,a.face)
	var t = a.age/24.0
	var q = a.size
	if game.reduced:
		if a.kind=="hit" and a.age<7:
			# Always leave a small contact reticle without a screen flash.
			var r=5+a.age
			draw_arc(Vector2.ZERO,r,0,TAU,12,INK,3)
			draw_arc(Vector2.ZERO,r,0,TAU,12,GOLD,1)
		return

	if a.kind=="hit":
		if not a.get("feedback",{}).is_empty():
			if game.matchplay and motion.enabled and a.feedback.kind not in ["final","burst"]:
				tide.spark(self,a)
				return
			profile_sparks(a)
			return
		var style=spark_override if spark_override>=0 else game.spark_style
		if not a.player_hit or style==0:
			hit_sparks(a.age,q)
		elif a.age<game.sparks.frames[style].size():
			var sprite=game.sparks.frames[style][a.age]
			draw_texture(sprite,-Vector2.ONE*game.sparks.R)
		return
	if a.kind=="dust":
		if motion.enabled and a.feedback.has("skid"):
			foot_dust(a.age,a.feedback.skid)
			return
		for i in 9:
			var p = Vector2((i-4)*(3+t*8),-sin(i*3.54+1)*t*9-4*t)
			disc(p,5*(1-t),Color(0.94,0.74,0.57,0.52*(1-t)))
		return
	var col = Color("71ecff") if a.kind in ["parry","block"] else GOLD
	if a.kind=="parry" or a.kind=="block":
		draw_arc(Vector2.ZERO,8+q*t*30,0,TAU,32,Color(col,1-t),3*(1-t)+0.5)
	if a.age<8:
		var r = (1.0-t*2.7)*q
		for i in 9:
			var dir = Vector2.from_angle(i*TAU/9+a.seed)
			var tip = dir*r*(39 if i%2 else 25)
			var side = dir.orthogonal()*(4*r)
			poly([side.x,side.y,tip.x,tip.y,-side.x,-side.y],col if i%3==0 else Color.WHITE)
		disc(Vector2.ZERO,9*r,Color.WHITE)
	for i in 17:
		var dir = Vector2.from_angle(i*2.4+a.seed)
		var p = dir*q*(12+(i%6+3)*10*t)+Vector2(t*16,30*t*t)
		stroke(p,p+dir*(1-t)*(i%6+4)*q,1.6 if i%2 else 2.2,Color(col if i%3 else LIGHT,1-t))

func _draw():
	if not game: return
	var clock = game.clock
	var isolated=game.force_id>=0 and game.force_data.clean
	offset = Vector2.ZERO if isolated else game.camera_offset(camera_override)
	if game.matchplay:
		offset=(offset.limit_length(5.0)*game.sound.shake_strength).round()
	local_at()
	get_child(0).position = offset.round()
	local_at()
	var ocean=game.matchplay.ocean_layer() if game.matchplay else null
	var skills=game.matchplay.skill_layer() if game.matchplay else null
	var scene=tide.harbor(self)
	if harbor.texture!=scene: harbor.texture=scene
	harbor.position=Vector2(240,133)+offset
	if not ocean:
		if scene:
			tide.breeze(self,clock-game.matchplay.countdown+game.matchplay.outro,game.matchplay.phase==2)
		else:
			Backdrop.lanterns(self,clock,game.matchplay and game.matchplay.phase==2,game.reduced,offset)
	if skills: skills.render(self,false)
	if ocean: ocean.back(self)
	elif scene and game.matchplay.phase==2 and not game.reduced:
		tide.embers(self,game.fighters[1],game.matchplay.phase_flash)
	for i in (0 if ocean or scene else 26):
		var x = fposmod(i*43.1-clock*(0.24+(i%4)*0.17),500)-10
		var y = fposmod(i*70.6+clock*0.21+sin(clock*0.052+i)*4,217)
		box(x,y,2+i%3,1,Color("f89374") if i%2 else Color("ffce79"))
	if isolated:
		# Remove the contact registration offset in the solo study. Keep the
		# exact same drawing, hit-stop and clock as the live contact view.
		var player=game.fighters[0]
		var dx=game.force_data.REGISTER[game.force_id]*player.SCALE*player.face
		box(199,218,82,5,Color(0.07,0.05,0.16,0.5))
		offset.x=240-player.x-dx
		render_body(player)
		if game.diagnostic:
			local_at()
			for area in player.attack_boxes(true): draw_rect(area,Color(1,0.1,0.1,0.6))
		return
	for f in game.fighters:
		var w = 41+f.y*0.18
		var x=f.x+(game.push.offset(push_override) if f.cpu else game.recoil.offset(f,recoil_override))
		if scene:
			tide.shadow(self,f,x)
			continue
		box(x-w,218,w*2,5,Color(0.07,0.05,0.16,0.5))
		box(x-w+8,217,w*2-16,7,Color(0.08,0.05,0.15,0.48))
	var order = game.fighters.duplicate()
	if order[1].move.is_empty(): order.reverse()
	for f in order:
		render_body(f)
		action_fx(f)
	if ocean: ocean.front(self)
	if skills: skills.render(self,true)
	for a in game.fx:
		if skills and skills.replaces(a): continue
		if ocean and a.kind=="hit" and a.get("feedback",{}).get("id","")=="super_wave": continue
		effect(a)
	if game.push.enabled and game.push.ruler and (game.panel=="push" or push_override>=0):
		draw_travel()
	var hero=game.fighters[0]
	if game.recoil.guide and (game.panel=="recoil" or recoil_override>=0) and game.recoil.age(hero)>=0:
		local_at(Vector2(round(hero.move.recoil_x),0),-hero.face)
		var distance=roundi(absf(roundf(hero.move.recoil_x)-world_pos(hero).x))
		var color=game.ui.LANES[recoil_override-1] if recoil_override>0 else LIGHT
		box(-2,225,23,6,Color(0.04,0.06,0.12,0.78))
		box(0,227,19,1,Color("7185a0"))
		if distance>0: box(0,227,distance,2,color)
		box(0,224,1,8,Color.WHITE)
		box(distance-1,225,3,6,color)
	if game.diagnostic:
		local_at()
		for f in game.fighters:
			local_at(world_pos(f)-f.pos())
			draw_rect(f.hurtbox(),Color(0.3,1,0.9,0.9),false,1)
			for area in f.attack_boxes(true): draw_rect(area,Color(1,0.1,0.1,0.6))

func draw_travel():
	var motion=game.push
	var i=push_override if push_override>=0 else motion.lane
	var start=motion.origin if motion.tick>=0 else game.fighters[1].x
	var face=motion.face if motion.tick>=0 else game.fighters[0].face
	local_at(Vector2(round(start),0),face)
	var goal=motion.GROUPS[motion.group][i][0]
	var limit=442-start if face==1 else start-38
	var end=roundi(minf(goal,limit))
	var x=roundi(motion.travel(i,motion.tick))
	var tint=game.ui.LANES[i]
	box(-3,225,end+7,7,Color(0.04,0.07,0.11,0.82))
	box(0,228,end+1,1,Color("8d98ae"))
	for j in range(0,end+1,10): box(j,226,1,4,Color("8d98ae"))
	if x>0: box(0,227,x,2,tint)
	box(-1,224,2,8,Color.WHITE)
	box(end,224,1,8,tint)
	box(x-1,225,3,6,tint)
