extends RefCounted
# Shared by the study and live fights. A loadout only observes combat events.
const Visual=preload("res://battle/vfx_sequence.gd")
const IDS=["tail","tide","geyser","charge","throw","finisher"]
const NAMES=[["水月弧刃","巨鲸摆尾"],["水压爆拳","鲸首突击"],["深海喷泉","蓝鲸跃海"],
	["极限水压","深海重力"],["重力摔击","深海葬送"],["海神龙卷","双鲸绞杀"]]
const USER_PATH="user://vfx_choices.cfg"
const PROJECT_PATH="res://vfx_choices.cfg"
var choice_path=USER_PATH
var choices=[1,1,0,0,1,0]
var fx=Visual.new()
var loaded=false
var store=preload("res://battle/safe_settings.gd").new()
var generation=0

func read_choices(path):
	if not FileAccess.file_exists(path): return []
	var config=ConfigFile.new()
	if config.load(path)!=OK or config.get_value("meta","version",1) not in [1,2]: return []
	var result=[]
	for id in IDS:
		var value=config.get_value("choices",id,null)
		if typeof(value)!=TYPE_INT or value not in [0,1]: return []
		result.append(value)
	var revision=config.get_value("meta","revision",0)
	if revision is int: generation=revision
	return result

func load_choices(legacy=""):
	store.observe(choice_path)
	var values=read_choices(choice_path)
	# Independent test slots deliberately bypass all user and project defaults.
	if choice_path==USER_PATH or legacy!="":
		if not values:
			values=read_choices(choice_path+".bak")
			store.restored=true
		if not values:
			if legacy=="":
				legacy=PROJECT_PATH if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("vfx_choices.cfg")
			values=read_choices(legacy)
			if values and (legacy!=PROJECT_PATH or values!=[1,1,0,0,1,0]):
				# Migrate once without changing the original project or installer.
				choices=values
				if not save_choices(): push_warning("旧特效档暂未迁移，请检查用户目录权限")
			elif not values:
				values=read_choices(PROJECT_PATH)
				if not values: values=[1,1,0,0,1,0]
	if values: choices=values
	loaded=not values.is_empty()
	return loaded

func save_choices():
	if choices.size()!=IDS.size(): return false
	var config=ConfigFile.new()
	config.set_value("meta","version",2)
	config.set_value("meta","revision",generation+1)
	for i in IDS.size():
		if choices[i] not in [0,1]: return false
		config.set_value("choices",IDS[i],choices[i])
	if not store.commit(choice_path,config.encode_to_text()): return false
	return read_choices(choice_path)==choices

func replaces(event):
	if event.kind!="hit" or not event.player_hit: return false
	var id=event.feedback.get("id","")
	return id in IDS or (id=="heavy" and fx.index==4 and fx.slam>=0 and event.age==fx.slam)

func render(stage,front):
	if fx.index<0: return
	var lane=stage.study_lane if stage.study_lane>=0 else choices[fx.index]
	fx.draw(stage,lane,front)
