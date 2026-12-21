extends Node3D

const DATA := preload("res://scripts/journey_data.gd")
const MAP := preload("res://scripts/journey_map.gd")
const BASE := Vector3(128,0,0)
const TARGETS := ["A","B","C","D","E","F"]
const ITEMS := DATA.POINTS
const PACK := preload("res://scripts/wolf_pack.gd")
const FIGHTS := ["hunt","protect","skirmish","chief"]
var game
var state := DATA.fresh()
var zone
var task := ""
var area := -1
var points := {}
var clock := 0.0
var timing := 0.0
var rhythm := 0
var crashed := {}
var arena := Vector3.ZERO
var marked: Node3D
var lock_chief := false
var details := ""

# Each interlude is saved before entry. Only its final interaction or victory advances the story.
# Title, context, action, next task, source and point of view.
const STORY := {
	"wall":["影壁异变","商队来过之后，方源再度钻进石缝。\n重放了近百天的影像，今天竟有了变化。","随方源查看影壁","leave","第 46–47、60 节    /    方源"],
	"flower":["壁后甬道","选过第二只蛊，方源又回到破开的影壁前。\n沿甬道往下走，尽头有一间密室。","探查第一间密室","trail","第 63–71 节    /    方源"],
	"jade":["再推巨石","夏去秋来，白豕蛊让方源的力气渐长。\n他决定再去试试那块堵路的巨石。","回到上坡甬道","finals","第 79 节    /    方源"],
	"finals":["年末考核","到了年末，学堂摆下擂台。方源击败方正，夺得第一。\n你也该为离开学堂做准备了。\n两圈重合时，按下聚元，练习冲击窍壁。","学员  ·  修炼演练","cultivate","第 81–86 节    /    学堂"],
	"stone":["石林争路","方源已将白豕蛊和玉皮蛊合炼成白玉蛊。\n可石林里的猴群不断迁徙，清出的路又被堵住了。\n要走到石林中央，他得穿过猴群。","随方源进入石林","wine","第 114–116 节    /    方源"],
	"wine":["石林深处","方源用两只酒虫合炼四味酒虫。酸甜苦辣四味，\n分别取自杨梅酒、黄金蜜酒、苦贝酒和白粮液。\n再入石林，他在巨柱下发现一道通往地下的石阶。","三族会盟  ·  查看战功榜","orders","第 121–122 节    /    方源"],
	"listen":["石阶尽头","会盟结束，方源举着火把，沿石林中央的石阶向下走去。\n一道石门挡在前方，门上刻着两行字。","随方源查读石门","defend","第 128–129 节    /    方源"],
	"storm":["三大战团","豪电狼之后，三头狂电狼逼近山寨。\n寨中的蛊师分成三处战团，分别迎敌。","迎战狂电狼","king","第 150–152 节    /    古月家老"],
	"king":["重返金蜈洞","上一次，方源只有二转中阶，只能关门退走。\n如今他已晋升三转，终于可以回来收服虫王。","随方源重返石门","crown","第 161–163 节    /    方源"],
	"crown":["雷冠头狼","宝莲尚未成熟，方源暂时取不走它。\n山寨外，万兽王现身。古月博率领家老跃下寨墙，\n迎着狼潮直奔雷冠头狼。","随古月博出寨","review","第 163–170 节    /    古月博"],
	"rebirth":["再次重生","冰层越收越紧，方源催动春秋蝉，回到片刻之前。\n这一次，他抢先夺下血颅蛊与阴阳转身蛊。\n血罩渐渐消散，天鹤上人再度逼近。","看白凝冰如何应对","ice","第 196–198 节    /    方源"]
}
const CAVE := preload("res://scripts/legacy_cave.gd").Point
const ENTRANCES := {"wall":CAVE.WALL,"flower":CAVE.FLOWER,"jade":CAVE.ROCK,
	"stone":CAVE.FOREST,"listen":CAVE.DOOR,"king":CAVE.KING}

func scene_heading() -> String:
	return "第一卷    /    "+STORY[task][4]

func show_scene() -> void:
	var scene: Array = STORY[task]
	game.controls.menu("story",DATA.ACT[area]+"  /  "+scene[0],scene[1],[scene[2]])

func play_scene() -> void:
	if task in ENTRANCES:
		game.open_cave(ENTRANCES[task])
		if task=="stone":
			game.cave.begin_fight(true)
	elif task in ["storm","crown"]:
		game.open_battle(game.STORM if task=="storm" else game.CROWN)
	else:
		finish_scene(true)

func finish_scene(completed: bool) -> void:
	if completed:
		go(STORY[task][3])
	else:
		show_scene()

func setup(level, record: Dictionary) -> void:
	game = level
	position = BASE
	if record.is_empty():
		state.petals = game.petals
		if game.aptitude:
			state.stones = game.stones
	else:
		state = record.duplicate(true)
		for k in ["stones","petals","level","fangs","skill","eyes","merit","bumps","side"]:
			state[k] = int(state[k])
	go(state.task,true)
	if record.is_empty():
		game.checkpoint()

func point(key: String) -> Vector3:
	return BASE+zone.mark(key)

func current_label() -> String:
	return DATA.ACT[area]

func save_label() -> String:
	return current_label()+"  /  "+STORY[task][0] if task in STORY else current_label()

func report() -> String:
	var secondary: String = game.GU[game.support].title if game.support!="" else "未选第二只蛊"
	var blade: String = game.GU[game.moon_id()].title
	return "%s   %d 转    元石 %d    月兰花瓣 %d\n%s    %s    月刃 %d 米    练习伤害 %d\n%s  ·  战功 %d" % [
		game.player_name,state.level,state.stones,state.petals,blade,secondary,game.GU[game.moon_id()].reach,
		game.power(game.support),("合炼推演" if state.skill>0 else "学员演练"),state.merit]

func load_zone(id: int) -> void:
	if zone:
		zone.queue_free()
	area = id
	zone = MAP.new()
	add_child(zone)
	zone.setup(game,area)
	game.camera.fov = 71
	game.controls.pitch = 0.86 if area==5 else (0.57 if area==4 else 0.47)
	game.controls.distance = 6.5 if area!=5 else 8.5

func go(next: String, restoring := false) -> void:
	game.clear_fight()
	marked = null
	lock_chief = false
	game.controls.close_menu()
	if not restoring:
		state.found.clear()
	task = next
	state.task = task
	clock = 0.0
	timing = 0.0
	rhythm = 0
	game.message_time = 0
	var previous := area
	var where: Array = DATA.STEPS[task]
	if area!=where[0]:
		load_zone(where[0])
	var at: String = where[1]
	if task=="skirmish":
		at = "LeftField" if state.side==0 else "RightField"
	if restoring and not state.found.is_empty():
		at = state.found.back()
	if previous!=area or restoring:
		game.hero.position = point(at)
		game.controls.yaw = 0
		game.hero.rotation.y = 0
		game.essence = game.capacity
		game.boom = game.controls.distance
		if previous!=area and not restoring:
			game.hp = 100
	if task=="gate" and not restoring:
		game.hp = 100
	if area==0:
		zone.props.merchant.visible = task not in ["wall","leave","choose_gu"]
	game.target.visible = task=="trial"
	if task=="trial":
		game.target.position = point(TARGETS[0])
	if task=="chief":
		arena = point(at)
		for side in [0,-1,1]:
			var wolf := PACK.new()
			wolf.setup(game,arena+Vector3(4.2*side,0,-7 if side==0 else -4),side)
			wolf.join_pack(null if side==0 else game.wolves[0])
			game.wolves.append(wolf)
		game.wolves[0].build_field(arena)
	elif task in FIGHTS:
		arena = point(at)
		var count := {"hunt":2,"protect":2,"skirmish":3}
		for i in count[task]:
			game.spawn_wolf(arena+[Vector3(-2,0,-5),Vector3(2,0,-6),Vector3(0,0,-9)][i],[-1,1,0][i])
			var foe = game.wolves.back()
			if task=="hunt":
				foe.make_boar()
			else:
				foe.electrify(false)
	if area==4:
		zone.props.veil.visible = task in ["review","veil"]
		zone.props.ice.visible = not zone.props.veil.visible
	if task=="river":
		crashed.clear()
		state.bumps = 0
		game.hero.position = point("Start")+Vector3.UP*0.27
	elif task=="ending":
		if "first_volume" not in game.rewards:
			game.rewards.append("first_volume")
		epilogue()
	elif task=="river_end":
		game.hero.position = point("Exit")+Vector3.UP*0.27
		zone.raft.position = zone.mark("Exit")
		river_note()
	rebuild_points()
	refresh()
	if task in STORY:
		show_scene()
	if not restoring:
		game.chime("step")
		game.checkpoint()

func rebuild_points() -> void:
	for obj in points.values():
		if is_instance_valid(obj):
			obj.queue_free()
	points.clear()
	if task in ITEMS:
		var key: String = ITEMS[task][state.found.size()]
		var site := Node3D.new()
		zone.add_child(site)
		site.position = zone.mark(key)
		points[key] = site
		if task=="trail":
			for i in 3:
				for s in [-1,1]:
					game.part(site,Vector3(s*0.08,0.07,i*0.55),Vector3(0.12,0.025,0.2),"3a352b",true)
		else:
			game.part(site,Vector3.UP*0.18,Vector3(1.5,0.16,1.5),"52605a",true)

func next_point() -> void:
	state.found.append(ITEMS[task][state.found.size()])
	if state.found.size()==ITEMS[task].size():
		go({"trail":"hunt","collect":"protect","review":"veil"}[task])
	else:
		game.controls.close_menu()
		rebuild_points()
		refresh()
		game.chime("step")
		game.checkpoint()

func seek(id: String, text: String, verb: String, reach := 2.65) -> void:
	game.goal = point(id)
	game.objective = text
	if game.hero.position.distance_to(game.goal)<=reach:
		game.interact = verb

func refresh() -> void:
	if area==0:
		zone.scenery.practice(task,game.step_hits,clock)
	game.interact = ""
	details = ""
	if task in STORY:
		game.objective = STORY[task][0]
		game.goal = point(DATA.STEPS[task][1])
		game.beacon.hide()
		return
	match task:
		"tuition": seek("Tutor","前往学堂演武场","回顾")
		"test": seek("Ring","草人傀儡  ·  进入练习区","练习")
		"trial":
			seek(TARGETS[mini(game.step_hits,5)],"击中草人傀儡   %d / 6" % game.step_hits,"")
			details = "自由练习    %.1f 秒    不计入考核" % clock
		"market":
			seek("Trade","去商队看看知心草","查看")
			details = "练习 %.1f 秒    元石 %d" % [state.score,state.stones]
		"leave","choose_gu": seek("Exit","学堂蛊室  ·  再选一只蛊","选蛊")
		"trail":
			seek(ITEMS.trail[state.found.size()],"年中考核  ·  追踪野猪","察看")
			details = "扑击变红时格挡，或向侧面闪避" if state.found.size()==2 else "第 72–73 节  ·  按野猪牙计成绩"
		"spring":
			seek("Spring","年中考核  ·  交回野猪牙","交回")
			details = "野猪牙 %d 颗    每颗可换十块元石" % state.fangs
		"cultivate":
			seek("Spring","冲击窍壁   %d / 3" % rhythm,"聚元",4)
			details = "修炼演练  ·  两圈重合时按聚元"
		"team": seek("Team","回顾离开学堂后的小组外勤","回顾")
		"collect":
			seek(ITEMS.collect[state.found.size()],["小兽潮  ·  查看山道","小兽潮  ·  回顾野猪王","小兽潮  ·  电狼出现"][state.found.size()],"回顾")
			details = "第 93–96 节  ·  病蛇小组"
		"refine": seek("Recipes","查看月光蛊的合炼路线","推演")
		"orders": seek("Orders","查看三族战功榜","查看")
		"defend": seek("LeftField" if state.side==0 else "RightField","电狼来袭  ·  进入演练区","迎战")
		"gate":
			seek("Gate","交回电狼眼珠，迎战豪电狼","迎战")
			details = "电狼眼珠 %d 颗    每颗十点战功" % state.eyes
		"bell": seek("Recap","前往寨墙，迎战狂电狼" if game.is_story() else "回顾狼潮决战","前往")
		"review":
			seek(ITEMS.review[state.found.size()],"随方源重返元泉" if state.found.is_empty() else "三族大比  ·  鹤灾","回顾")
			details = "第 182–185 节  ·  方源" if state.found.is_empty() else "第 186–193 节  ·  青茅山"
		"veil":
			seek("Veil","血幕天华  ·  内外隔绝","回顾")
			details = "第 194 节  ·  血罩隔绝内外"
		"ice": seek("Ice","冰封青茅山  ·  查看各自去向","卷终")
		"ending": seek("Ice","第一卷  ·  各自的命运","回顾",100)
		"river":
			seek("Exit","独立试驾  ·  左右控筏","")
			details = "触礁 %d 次   剩余练习距离 %d 米" % [state.bumps,ceilf(game.hero.position.z+56)]
		"river_end": seek("Exit","第二卷开篇  ·  试驾结束","回顾",100)
		_:
			if not game.wolves.is_empty():
				var closest = game.wolves[0]
				for enemy in game.wolves:
					if enemy.position.distance_to(game.hero.position)<closest.position.distance_to(game.hero.position):
						closest = enemy
				marked = game.wolves[0] if lock_chief else closest
				if task=="chief":
					game.interact = "解锁" if lock_chief else "锁定"
				game.goal = game.wolves[0].position if task=="chief" else closest.position
			game.objective = {"hunt":"年中考核  ·  猎取野猪牙","chief":"豪电狼  ·  横移避开电流"}.get(task,"电狼对练   剩余 %d 只" % game.wolves.size())
			details = "百狼王  ·  第 149 节" if task=="chief" else "战斗演练  ·  不改变原著战果"
	if details=="":
		details = "%s    元石 %d    %s" % [DATA.AREAS[area],state.stones,game.GU[game.moon_id()].title]
	game.beacon.visible = task not in FIGHTS and task not in ["cultivate","river","ending","river_end"]
	game.beacon.position = game.goal+Vector3.UP*(2.15+0.14*sin(clock*3))
	game.beacon.rotation.y = clock
	for sign in zone.labels:
		var dist: float = game.hero.position.distance_to(sign.global_position)
		sign.visible = game.wolves.is_empty() and dist<22 and game.camera.position.distance_to(sign.global_position)>4
		if task=="leave" and sign.text=="远行商队":
			sign.hide()
	if game.rain:
		game.rain.position = game.hero.position+Vector3.UP*7.5
		game.rain.emitting = false

func action() -> void:
	if task=="chief" and not game.wolves.is_empty():
		lock_chief = not lock_chief
		game.hint("锁定豪电狼" if lock_chief else "自动攻击最近目标",0.8)
		refresh()
		return
	if game.interact=="":
		return
	var ui = game.controls
	match task:
		"tuition":
			ui.menu("journey","学堂  ·  演武场","学堂家老示范月刃，学员对着十米外的草人傀儡练习。\n拳脚教头则用木人傀儡传授近身格斗。",["前往练习区"])
		"test":
			ui.menu("journey","自由练习","依次击中六个草人傀儡。计时仅供练习参考。\n学堂的年中考核另有内容。",["开始计时"] if game.is_story() else ["开始计时","再准备一下"])
		"market":
			ui.menu("journey","第 39 节  ·  商队","知心草是辅助食料。配上一根，月光蛊每顿只需一片月兰花瓣。\n普通喂养则要两片。下方为购买和喂养演练。",[
				"知心草  ·  一斤两块元石\n本顿用一根草、一片花瓣","月兰花瓣  ·  十片一块元石\n本顿用两片花瓣"])
		"leave","choose_gu":
			ui.menu("journey","第 62–63 节  ·  蛊室再选蛊","方源选了小光蛊，方正选了铜皮蛊。\n以下是同届学员的配装练习。",[game.preview("little_light"),game.preview("copper_skin")])
		"trail": next_point()
		"spring":
			ui.menu("journey","第 72–73 节  ·  年中考核","演练成绩为 %d 颗野猪牙，可换 %d 块元石。" % [state.fangs,state.fangs*10],["交回野猪牙"])
		"cultivate":
			if absf(pulse()-0.5)<0.165 and timing<=0:
				rhythm += 1
				timing = 0.52
				game.chime("step")
				if rhythm==3:
					state.level = 2
					go("team")
					game.hint("二转演练  ·  赤铁真元",2)
			elif timing<=0:
				game.hint("等金环重合再试",0.55)
				timing = 0.29
		"team":
			ui.menu("journey","第 88–93 节  ·  离开学堂","离开学堂后，方源加入了病蛇小组。\n小兽潮来临，寨中的蛊师纷纷出动。",["前往山道"])
		"collect":
			var notes := ["第 93 节  ·  方源回寨途中，看到许多五人小组向外疾奔。",
				"病蛇小组遭遇野猪王，红岩蟒缠住了它。\n角三收回受伤的红岩蟒，轮到方源上前了。",
				"电狼群突然涌上山道。方源藏身猪腹，躲过这场兽潮。\n接下来以同届学员的身份，练习应对电狼。"]
			var choices := ["进入对练" if state.found.size()==2 else "继续"]
			if state.found.size()==1:
				choices = ["迎战野猪王"] if game.is_story() else ["迎战野猪王","只看回顾，继续"]
			ui.menu("journey","小兽潮  ·  原著回顾",notes[state.found.size()],choices)
		"refine":
			ui.menu("journey","第 98、106 节  ·  蛊方推演","方源合炼出月芒蛊。这里可比较原文列出的两种路线。\n推演只展示合炼成功的效果，不发放材料。",[
				"月芒蛊\n月光蛊一只 ＋ 小光蛊两只\n威力三倍，射程十米",
				"月痕蛊\n月光蛊一只 ＋ 痕石蛊一只\n威力不变，射程二十米"])
		"orders":
			if game.is_story():
				ui.menu("journey","第 127 节  ·  三族战功榜","狼潮来临，古月、熊、白三家设下战功榜。\n战功按小组计算，一颗电狼眼珠可换十点战功。",["跟随方源下石阶"])
				return
			ui.menu("journey","第 127、149 节  ·  狼潮","古月、熊、白三家设战功榜。战功按小组计算。\n一颗电狼眼珠可换十点战功。选择本次演练位置。",["左侧对练区","右侧对练区","第 128 节 · 金蜈洞"])
		"defend": go("skirmish")
		"gate":
			ui.menu("journey","第 149 节  ·  群狼袭寨","群狼让路时准备弹反，狼口聚电时横移。击败豪电狼即可。\n这次演练交回 %d 颗电狼眼珠，可记 %d 点战功。" % [state.eyes,state.eyes*10],["进入豪电狼对练"])
		"bell":
			if game.is_story():
				go("storm")
				return
			ui.menu("journey","第 150–170 节  ·  狼潮","万兽王现身，古月博率众出寨迎战。\n可选下方战团演练，或直接前往青茅山之变。",["回顾青茅山之变","第 162 节 · 再探金蜈洞","狂电狼 · 三战团","雷冠头狼 · 出寨迎战"])
		"review":
			if state.found.is_empty():
				ui.menu("journey","第 182–185 节  ·  血湖墓地","狼潮过后，方源再到元泉，投入元石，终于取下天元宝莲。\n漩涡消散，泉水变红。他被卷入地下血湖。\n湖中棺椁里，葬着古月一族的第一代族长。",["继续回顾"])
			else:
				ui.menu("journey","第 186–193 节  ·  鹤灾","方源逃出血湖。山上，三族大比正酣，铁喙飞鹤从天而降。\n方正昏迷，滚落山崖。\n来人正是天鹤上人，他要找的仇人就是古月一代。",["古月一代现身"])
		"veil":
			ui.menu("journey","第 194–195 节  ·  血幕天华","古月一代催动血幕天华蛊，把天鹤上人挡在血罩之外。\n白凝冰自爆，冰川升起。方源被困在冰层之中，\n容身的空隙越来越小。",["方源  ·  最后的机会"])
		"ice": go("ending")
		"ending": epilogue()
		"river_end": river_note()

func choose(i: int) -> void:
	if task=="collect" and state.found.size()==1 and i==0:
		game.open_battle(game.BOAR)
		return
	if task=="orders" and i==2:
		game.open_cave(game.CAVE_REPLAY.Point.DOOR)
		return
	if task=="bell" and i==3:
		game.open_battle(game.CROWN)
		return
	if task=="bell" and i==2:
		game.open_battle(game.STORM)
		return
	if task=="bell" and i==1:
		game.open_cave(game.CAVE_REPLAY.Point.KING)
		return
	game.controls.close_menu()
	match task:
		"tuition": go("test")
		"test":
			if i==0:
				go("trial")
		"market":
			state.stones -= 2 if i==0 else 1
			state.petals += -1 if i==0 else 8
			game.petals = state.petals
			go("wall" if game.is_story() else "leave")
			game.hint("喂养完成  ·  月兰花瓣余 %d 片" % state.petals)
		"leave","choose_gu":
			game.support = ["little_light","copper_skin"][i]
			go("flower" if game.is_story() else "trail")
			game.hint("蛊室选取  ·  "+game.GU[game.support].title)
		"spring":
			state.stones += state.fangs*10
			state.fangs = 0
			go("jade" if game.is_story() else "finals")
		"team": go("collect")
		"collect","review": next_point()
		"refine":
			state.skill = i+1
			if game.is_story():
				go("stone")
				return
			go("orders")
			game.controls.menu("wine_note","第 121 节  ·  四味酒虫","方源以两只酒虫和四味美酒合炼四味酒虫。\n酸为杨梅酒，甜为黄金蜜酒，苦为苦贝酒，辣为白粮液。\n这是方源的经历，演练不发放酒虫。",["进入狼潮演练","石林战斗  ·  第 114–116 节"])
			game.hint("推演  ·  "+game.GU[game.moon_id()].description,3)
		"orders":
			state.side = i
			go("listen" if game.is_story() else "defend")
		"gate":
			state.merit += state.eyes*10
			state.eyes = 0
			go("chief")
		"bell": go("review")
		"veil": go("rebirth")
		"ending":
			if i==0:
				game.return_home()
			else:
				game.controls.menu("river_intro","第二卷第一节  ·  黄龙江上竹筏倾","原文中的竹筏只载着方源和白凝冰。\n接下来的操筏避礁为独立练习，不续写原文。",["试驾竹筏","返回卷终"])
		"river_end":
			if i==0:
				go("ending")
			else:
				go("river")

func pulse() -> float:
	return (1.0-cos(clock*PI*1.18))*0.5

func float_downstream(dt: float) -> void:
	game.controls.yaw = 0
	game.controls.pitch = 0.86
	var steer: Vector2 = game.controls.movement()
	game.hero.position.x = clampf(game.hero.position.x+steer.x*dt*7.5,BASE.x-8.5,BASE.x+8.5)
	game.hero.position.z -= 4.0*dt
	zone.raft.position = game.hero.position-BASE-Vector3.UP*0.27
	zone.raft.rotation.y = -steer.x*0.14
	game.message_time = maxf(game.message_time-dt,0)
	for rock in zone.rocks:
		if not crashed.has(rock) and absf(zone.raft.position.z-rock.z)<1.65 and absf(zone.raft.position.x-rock.x)<2.6:
			crashed[rock] = true
			state.bumps += 1
			game.chime("hurt")
			game.hint("试驾  ·  触礁")
	if game.hero.position.z<=-56:
		go("river_end")

func tick(dt: float) -> void:
	clock += dt
	if task=="river":
		float_downstream(dt)
		return
	if task in ["ending","river_end"]:
		return
	game.tick_combat(dt)
	# The chapter review is a timeline. The dome blocks passage but never inflicts damage.
	if area==4 and zone.props.veil.visible:
		var center: Vector3 = zone.props.veil.global_position
		var offset: Vector3 = game.hero.position-center
		if offset.length()>26.4:
			game.hero.position = center+offset.limit_length(26.4)
			game.hint("血幕天华隔绝内外  ·  靠近标记回顾",0.4)
	if task=="cultivate":
		timing = maxf(0,timing-dt)
	if game.hp<=0:
		game.controls.menu("down","气力不支","恢复气血，从本场演练的起点重试。",["重试"])
		return
	if task=="trial":
		if game.step_hits>=TARGETS.size():
			state.score = clock
			go("market")
		else:
			game.target.position = point(TARGETS[game.step_hits])
	if task in FIGHTS:
		if task=="chief" and (game.wolves.is_empty() or not game.wolves[0].chief):
			go("bell")
			game.hint("豪电狼倒下，狼群溃散  ·  演练完成",2.8)
		elif game.wolves.is_empty():
			if task=="hunt":
				state.fangs = 4
			if task=="skirmish":
				state.eyes = 6
			go({"hunt":"spring","protect":"refine","skirmish":"gate"}[task])
		elif game.hero.position.distance_to(arena)>15:
			game.controls.menu("retreat","离开战圈","回到这场演练的起点。",["返回战圈"])

func epilogue() -> void:
	game.controls.menu("journey","第一卷  ·  各自的命运","第 198–199 节  ·  白凝冰自爆，冰川升腾。\n方源用阴阳转身蛊中的阴蛊救活白凝冰，两人离开青茅山。\n天鹤上人救下方正，带他前往中洲。",["回到学堂重游","第二卷开篇"])

func river_note() -> void:
	game.controls.menu("journey","黄龙江  ·  试驾结束","避礁练习中触礁 %d 次。\n提供的文本止于第二卷第一节开头，原著回顾到此为止。" % state.bumps,["返回第一卷卷终","再次试驾"])
