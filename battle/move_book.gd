extends RefCounted
const Punch=preload("res://battle/moves_punch.gd")
const Kick=preload("res://battle/moves_kick.gd")
const Defense=preload("res://battle/moves_defense.gd")
const Evade=preload("res://battle/moves_evade.gd")
const Special=preload("res://battle/moves_special.gd")
const GROUPS=["拳法","腿法","防御","闪避","特殊技"]
const ROWS=[Punch.ROWS,Kick.ROWS,Defense.ROWS,Evade.ROWS,Special.ROWS]
const FX=preload("res://battle/move_fx.gd")
const AIR=["fly","air_punch","geyser"]
const CELL=Vector2(384,288)
const ORIGIN=Vector2(192,264)
var moves=[]
var by_id={}
var textures={}
var selected=0
var path="user://technique.cfg"
var save_failed=false
var store=preload("res://battle/safe_settings.gd").new()

func _init():
	for group in ROWS.size():
		for r in ROWS[group]:
			var times=[0]
			for span in r[2]: times.append(times[-1]+span)
			var m={"id":r[0],"title":r[1],"group":group,"number":moves.size(),"times":times,
				"start":times[3],"active":r[2][3],"end":times[-1],"damage":r[3],"reach":r[4],
				"y":-r[5],"push":r[6],"stun":r[7],"stop":r[8],"guard":maxi(12,r[3]*2),
				"travel":r[9],"note":r[10],"window":Evade.WINDOWS.get(r[0],[0,0])}
			by_id[m.id]=m
			moves.append(m)

func load_choice():
	store.observe(path)
	for candidate in [path,path+".bak"]:
		var cfg=ConfigFile.new()
		if not FileAccess.file_exists(candidate) or cfg.load(candidate)!=OK: continue
		var id=cfg.get_value("move","id","")
		if by_id.has(id):
			selected=by_id[id].number
			store.restored=candidate!=path
			return

func equip(n):
	selected=posmod(n,moves.size())
	var cfg=ConfigFile.new()
	cfg.set_value("move","id",moves[selected].id)
	save_failed=not store.commit(path,cfg.encode_to_text())
	if store.conflict: push_warning("招式槽已在另一窗口更新，当前选择仅在本窗口生效。")

func current(): return moves[selected]

func texture(id):
	if not textures.has(id):
		var image=preload("res://battle/art_data.gd").read("res://art/act_"+id+".png",Vector2i(2304,288))
		if image==null or image.get_size()!=Vector2i(2304,288):
			push_error("Invalid move sheet: "+id)
			return null
		textures[id]=ImageTexture.create_from_image(image)
	return textures[id]

func frame(m,t):
	for i in 6:
		if t<m.times[i+1]: return i
	return 5

func phase(m,i):
	if m.group==2: return Defense.phase(m.id,i)
	if m.group==3: return Evade.phase(m.id,i)
	if m.id=="throw": return ["靠近","抓握","转身","摔出","卸力","回架"][i]
	return ["预备","蓄力","发力","命中","收招","回架"][i]

func shift(m,t):
	var span=m.times[4]-m.times[1] if m.group==3 else m.start-m.times[1]
	return m.travel*smoothstep(0.0,float(span),float(t-m.times[1]))

func lift(m,t):
	if m.id not in AIR: return 0.0
	var amount=52.0 if m.id=="geyser" else 37.0
	var progress=clampf(float(t-m.times[1])/(m.times[5]-m.times[1]),0,1)
	return amount*4.0*progress*(1.0-progress)

func sprite(canvas,id,i,anchor,scale,tint=Color.WHITE):
	var strip=texture(id)
	if strip:
		canvas.draw_texture_rect_region(strip,Rect2((anchor-ORIGIN*scale).round(),(CELL*scale).round()),Rect2(Vector2(i*384,0),CELL),tint)

func draw(canvas,m,t,scale,tint=Color.WHITE,fx=true):
	sprite(canvas,m.id,frame(m,t),Vector2.ZERO,scale,tint)
	if fx: FX.paint(canvas,m,t,scale/0.46)
