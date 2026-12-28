extends RefCounted
const Fighter=preload("res://battle/fighter.gd")
const NAMES=["原版","屈肘回弹","肩腰回摆","滑退蹬回","连贯卸力"]
const NOTES=["原始出拳序列","前臂回弹，脚和肩保持不动","以腰为轴，肩和头向后摆","整个人后滑，再蹬回原位","拳先收，肩跟上，最后脚下卸力"]
# One key per unfrozen attacker tick: forearm pull (source pixels), shoulder
# rotation (degrees), backwards ground displacement (stage pixels).
const KEYS=[
	[],
	[Vector3(12,0,0),Vector3(26,0,0),Vector3(17,0,0),Vector3(7,0,0)],
	[Vector3(0,5,0),Vector3(0,11,0),Vector3(0,9,0),Vector3(0,5,0),Vector3(0,2,0)],
	[Vector3(0,0,4),Vector3(0,0,9),Vector3(0,0,13),Vector3(0,0,16),Vector3(0,0,18),Vector3(0,0,18),Vector3(0,0,18),Vector3(0,0,16),Vector3(0,0,12),Vector3(0,0,7),Vector3(0,0,3),Vector3(0,0,1)],
	[Vector3(15,1,0),Vector3(21,4,1),Vector3(14,7,3),Vector3(8,6,6),Vector3(3,3,8),Vector3(0,0,9),Vector3(0,0,9),Vector3(0,0,7),Vector3(0,0,4),Vector3(0,0,2)]
]
# Sprite coordinates for the chin-side sleeve seam, cuff, and skirt hem.
# The arm is cut only below the jaw. Original gloves and shoes remain intact.
const PARTS={
	Vector2i(0,2):[286,171,313,168,[125,211,165,212,181,209,203,220,231,235,256,229,280,217]],
	Vector2i(1,3):[286,157,306,155,[112,211,160,212,171,207,190,220,221,231,248,224,266,208]],
	Vector2i(2,4):[273,154,294,153,[136,223,168,222,185,227,217,235,239,228,263,211]],
	Vector2i(2,5):[273,166,282,169,[122,225,173,225,199,233,227,235,244,227,262,213]],
	Vector2i(3,5):[279,153,294,149,[118,215,157,209,180,222,216,232,239,225,263,204]],
	Vector2i(3,6):[292,165,306,158,[125,217,165,210,190,224,218,234,245,230,264,213]]
}
var style=0
var guide=true
var parts={}

func build(sheets):
	for id in PARTS:
		var def=PARTS[id]
		var img=sheets[id.x][id.y].get_image()
		img.clear_mipmaps()
		var legs=Image.create(384,288,false,Image.FORMAT_RGBA8)
		var hem=def[4]
		for x in range(75,295):
			var y=hem[1]
			for j in range(2,hem.size(),2):
				if x<hem[j-2]: break
				var t=clampf(float(x-hem[j-2])/(hem[j]-hem[j-2]),0.0,1.0)
				y=roundi(lerpf(hem[j-1],hem[j+1],t))
			# The overlap is tucked under the skirt as the upper body pivots.
			legs.blit_rect(img,Rect2i(x,y-7,1,288-y+7),Vector2i(x,y-7))
			img.fill_rect(Rect2i(x,y,1,288-y),Color.TRANSPARENT)
		var body=ImageTexture.create_from_image(img)
		var cuff=Rect2i(def[2],def[3]-16,384-def[2],32)
		var glove=img.get_region(cuff)
		img.fill_rect(cuff,Color.TRANSPARENT)
		img.fill_rect(Rect2i(def[0],def[1]-13,def[2]-def[0],34),Color.TRANSPARENT)
		parts[id]=[ImageTexture.create_from_image(legs),body,ImageTexture.create_from_image(img),ImageTexture.create_from_image(glove)]

func start(hero):
	hero.move.recoil_tick=hero.tick
	hero.move.recoil_x=hero.x
	hero.move.recoil_shift=0.0
	hero.move.recoil_pose=hero.frame()

func age(hero)->int:
	if hero.state!="heavy" or not hero.move.has("recoil_tick"): return -1
	return hero.tick-hero.move.recoil_tick

func key(hero,index:int)->Vector3:
	var t=age(hero)
	if t<1 or t>KEYS[index].size() or hero.tick>=hero.duration-1: return Vector3.ZERO
	return KEYS[index][t-1]

func position(hero,index:int)->float:
	if age(hero)<0: return hero.x
	var base=hero.x-hero.move.recoil_shift
	return clampf(base-hero.face*key(hero,index).z,38.0,442.0)

func apply(hero):
	if age(hero)<0: return
	# Remove only our previous offset. Preserve movement from other sources.
	var base=hero.x-hero.move.recoil_shift
	hero.x=position(hero,style)
	hero.move.recoil_shift=hero.x-base

func offset(hero,index:int)->float:
	if index<0 or age(hero)<0: return 0
	return round(position(hero,index))-round(hero.x)

func beat(hero,index:int)->String:
	var t=age(hero)
	if t<0: return ""
	if t==0: return "接触"
	var k=key(hero,index)
	if k==Vector3.ZERO: return "回架"
	if k.z>0 and k.x==0 and k.y==0:
		var prev=KEYS[index][t-2].z if t>1 else 0
		return "滑退" if k.z>prev else "蹬回" if k.z<prev else "稳住"
	return "屈肘" if k.x>10 and k.y<5 else "回摆" if k.y>0 else "弹回"

func draw(s,hero,index:int,at:Vector2,frame_index:int)->bool:
	var k=key(hero,index)
	if k.x==0 and k.y==0: return false
	var pose=hero.move.poses[frame_index]
	# The short strips have no extended follow-through drawing. Reuse
	# their own contact cel for the extra articulated recoil keys.
	if not parts.has(pose.src): pose=hero.move.poses[hero.move.recoil_pose]
	if not parts.has(pose.src): return false
	var tex=parts[pose.src]
	var def=PARTS[pose.src]
	var base=Transform2D(0,Vector2(hero.face,1)*Fighter.SCALE,0,at)
	base=base.translated_local(pose.offset-Vector2(192,264))
	s.draw_set_transform_matrix(base)
	s.draw_texture(tex[0],Vector2.ZERO,s.body_tint)
	var pivot=Vector2(207,221)
	var torso=base.translated_local(pivot).rotated_local(deg_to_rad(-k.y)).translated_local(-pivot)
	s.draw_set_transform_matrix(torso)
	s.draw_texture(tex[2] if k.x>0 else tex[1],Vector2.ZERO,s.body_tint)
	if k.x>0:
		var shoulder=Vector2(def[0]-7,def[1])
		var wrist=Vector2(def[2],def[3])
		var length=wrist.distance_to(shoulder)*0.52
		wrist+=Vector2(-minf(k.x,length*1.38),-k.x*0.35)
		var elbow=preload("res://battle/reactions.gd").joint(shoulder,wrist,length,Vector2.DOWN)
		sleeve(s,shoulder,elbow,10)
		sleeve(s,elbow,wrist,9)
		s.draw_texture(tex[3],wrist.round()-Vector2(0,16),s.body_tint)
	s.local_at(s.world_pos(hero),hero.face)
	return true

func sleeve(s,a:Vector2,b:Vector2,r:float):
	for i in 2:
		var col=Color("171130") if i==0 else Color("302765")
		var w=r-i*2
		s.stroke(a,b,w*2,col)
		s.disc(a,w,col)
		s.disc(b,w,col)
	var edge=(b-a).normalized().orthogonal()*4
	s.stroke(a+edge,b+edge,3,Color("504792"))
	s.stroke(a-edge,b-edge,2,Color("211846"))
