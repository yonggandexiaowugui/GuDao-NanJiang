extends "res://scripts/chapter.gd"

# This scene has no storage access. F5 always starts the normal chapter.
const DATA := preload("res://scripts/journey_data.gd")
const DESTINATIONS := ["opening","tuition","trail","team","orders","chief","review","river"]
var destination := "opening"

func is_story() -> bool:
	return false

func open_title() -> void:
	controls.menu("preview","青茅山  ·  白盒选关","章回回顾与自由演练分开。独立试玩不读写正式存档。",[
		"一  ·  春雨开窍","二  ·  学堂与商队","三  ·  年中考核","四  ·  小兽潮与野猪王",
		"五  ·  狼潮","首领  ·  狼潮三战","六  ·  青茅山之变","卷二  ·  竹筏试驾","花酒遗藏  ·  全程","金蜈洞  ·  地听与首领"])

func checkpoint() -> void:
	pass

func action(key: String) -> void:
	if not cave and key=="bag" and controls.page.is_empty() and stage!=Step.CREATE:
		controls.menu("preview_bag","白盒  ·  试玩",inventory_text(),["返回","重新选关"])
	else:
		super.action(key)

func choose(index: int) -> void:
	match controls.page:
		"preview":
			if index>=8:
				open_cave(CAVE_REPLAY.Point.WALL if index==8 else CAVE_REPLAY.Point.DOOR)
				return
			destination = DESTINATIONS[index]
			if index==0:
				open_creation()
			elif index>=6:
				start_at(1)
				if index==7:
					controls.menu("preview_river","卷二开篇  ·  黄龙江","原著竹筏载着方源和白凝冰。操筏避礁只作独立练习。",["开始试驾"])
			else:
				var options := ["拳脚优先 · 铜皮蛊","月刃优先 · 小光蛊"]
				if destination=="tuition":
					options.append("弹反与闪避练习")
				if destination=="team":
					options.append("首领 · 野猪王")
				if destination=="chief":
					options.append("千兽王 · 狂电狼")
					options.append("万兽王 · 雷冠头狼")
					controls.menu("preview_gear","狼潮  ·  首领演练","前两项挑战豪电狼。扑击可弹反，电流要横移，半血后连发。\n第三项演练狂电狼三大战团。第四项随古月博出寨迎战。",options)
				else:
					controls.menu("preview_gear","选择试用组合","拳脚和月刃可切换。后期蛊方仅作推演。",options)
		"preview_river":
			controls.close_menu()
		"preview_gear":
			if destination=="tuition" and index==2:
				controls.menu("drill_start","五轮防守练习","狼伏低时看准方向，红色提示亮起后格挡或横向闪避。\n每轮只接一次扑击，结果不会写入学员存档。",["开始练习","返回选关"])
			elif index==3:
				open_battle(CROWN)
			elif index==2:
				open_battle(STORM if destination=="chief" else BOAR)
			else:
				start_at(index)
		"drill_start","drill_end":
			if index==0:
				reset_drill()
			else:
				get_tree().reload_current_scene()
		"preview_bag":
			if index==0:
				controls.close_menu()
			else:
				get_tree().reload_current_scene()
		_:
			super.choose(index)

func start_at(index: int) -> void:
	main = "moon"
	fists_first = index==0
	support = ["copper_skin","little_light"][index]
	route = -1 if index==0 else 1
	outings = 1
	tutorial = true
	for id in [main,support]:
		inventory[id] = {"level":1,"fed":true}
	var data := DATA.fresh()
	data.task = destination
	var area: int = DATA.STEPS[destination][0]
	if area==0:
		support = ""
		inventory = {"moon":{"level":1,"fed":true}}
	if area>=2:
		data.level = 2
	if area>=3:
		data.skill = index+1
	begin_journey(data)

# The drill uses the regular input queue, lunge sweep and contact response.
const ROUNDS := 5
var drill := false
var attempts := 0
var dodged := 0
var streak := 0
var best_streak := 0
var rest := 0.
var pressed_at := -1.

func defense_only() -> bool:
	return drill

func reset_drill() -> void:
	drill = true
	main = "moon"
	route = 1
	tutorial = true
	attempts = 0
	dodged = 0
	parries = 0
	streak = 0
	best_streak = 0
	next_attempt()

func next_attempt() -> void:
	hp = 100
	rest = 0.
	pressed_at = -1.
	enter(Step.LONE,true)
	# Vary the approach without changing the actual alert or parry window.
	wolves[0].position.x += [0.,1.05,-1.3,.65,-.88][attempts]
	wolves[0].position.z -= [0.,.8,.3,1.25,.48][attempts]
	hint("红区亮起后格挡或横闪",1.26)

func request_move(key: String) -> void:
	if not drill or (rest<=0 and key in ["guard","dodge"]):
		super.request_move(key)

func guard() -> void:
	var before := guard_cd
	super.guard()
	if drill and guard_cd>before:
		pressed_at = elapsed

func dodge() -> void:
	var before := dodge_cd
	super.dodge()
	if drill and dodge_cd>before:
		pressed_at = elapsed

func refresh_goal() -> void:
	super.refresh_goal()
	if drill:
		objective = "防守  %d / %d    连续成功  %d" % [mini(attempts+int(rest<=0.),ROUNDS),ROUNDS,streak]

func progress() -> void:
	if not drill:
		super.progress()
		return
	if rest>0:
		rest -= get_physics_process_delta_time()
		if rest<=0:
			if attempts==ROUNDS:
				controls.menu("drill_end","防守练习结束","弹反 %d 次　闪避 %d 次　最长连续成功 %d 次\n%s" % [parries,dodged,best_streak,"下一轮试试交替使用两种防守。" if best_streak==ROUNDS else "等狼伏低、红区亮起再按格挡或闪避。"],["再练五轮","返回选关"])
			else:
				next_attempt()
		return
	var wolf = wolves[0]
	if feedback=="" and wolf.state!=wolf.Mode.RECOVER and hero.position.distance_to(spawn_point())<7.:
		return
	var result := feedback
	if result=="闪避":
		dodged += 1
	streak = streak+1 if result in ["弹反","闪避"] else 0
	best_streak = maxi(streak,best_streak)
	attempts += 1
	rest = 1.12
	var timing := "提前 %d 毫秒" % roundi((elapsed-pressed_at)*1000) if pressed_at>=0 else "未出招"
	match result:
		"弹反","闪避": hint(result+"成功  ·  "+timing,rest)
		"格挡": hint("按早了  ·  "+timing,rest)
		"受击": hint("受击  ·  等红区亮起再按",rest)
		_: hint("离开扑击范围  ·  本轮未判定",rest)
	wolf.enter(wolf.Mode.STUN if result=="弹反" else wolf.Mode.RECOVER,rest+.25)
