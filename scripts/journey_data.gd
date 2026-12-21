extends RefCounted

const MAPS := [preload("res://scenes/TrialCourt.tscn"),preload("res://scenes/Mountain.tscn"),
	preload("res://scenes/Patrol.tscn"),preload("res://scenes/BeaconPass.tscn"),
	preload("res://scenes/Underpass.tscn"),preload("res://scenes/River.tscn")]
const ACT := ["二  ·  学堂与商队","三  ·  年中考核","四  ·  小兽潮","五  ·  狼潮","六  ·  青茅山之变","第二卷  ·  竹筏试驾"]
const AREAS := ["演武场","青茅山","小组演练","古月山寨","原著回顾","黄龙江"]
# Stable task IDs, map index, checkpoint marker. The final map is a separate exercise.
const POINTS := {"trail":["Paw","Fur","Blood"],"collect":["MountainPath","BoarKing","Wolves"],"review":["Lake","Crane"]}
const STEPS := {
	"wall":[0,"Trade"],"flower":[0,"Exit"],"jade":[1,"Spring"],"finals":[1,"Spring"],
	"stone":[2,"Recipes"],"wine":[2,"Recipes"],"listen":[3,"Orders"],
	"storm":[3,"Recap"],"king":[3,"Recap"],"crown":[3,"Recap"],"rebirth":[4,"Veil"],
	"tuition":[0,"Start"],"test":[0,"Tutor"],"trial":[0,"Ring"],"market":[0,"F"],"leave":[0,"Trade"],
	"choose_gu":[0,"Exit"],"trail":[1,"Start"],"hunt":[1,"Blood"],"spring":[1,"Blood"],"cultivate":[1,"Spring"],
	"team":[2,"Start"],"collect":[2,"Team"],"protect":[2,"Wolves"],"refine":[2,"Wolves"],
	"orders":[3,"Start"],"defend":[3,"Orders"],"skirmish":[3,"Orders"],"gate":[3,"Orders"],
	"chief":[3,"Gate"],"bell":[3,"Gate"],"review":[4,"Start"],"veil":[4,"Crane"],
	"ice":[4,"Veil"],"ending":[4,"Ice"],"river":[5,"Start"],"river_end":[5,"Exit"]
}

static func fresh() -> Dictionary:
	return {"task":"tuition","stones":3,"petals":8,"level":1,"fangs":0,"skill":0,
		"eyes":0,"merit":0,"found":[],"score":0.0,"bumps":0,"side":0}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not STEPS.has(data.get("task")):
		return false
	for key in ["stones","petals","level","fangs","skill","eyes","merit","score","bumps","side"]:
		if not data.get(key) is float or data[key]<0 or not is_finite(data[key]):
			return false
		if key!="score" and data[key]!=floorf(data[key]):
			return false
	if data.level<1 or data.level>2 or data.skill>2 or data.side>1 or not data.get("found") is Array:
		return false
	var names: Array = POINTS.get(data.task,[])
	return data.found==names.slice(0,data.found.size()) and (names.is_empty() or data.found.size()<names.size())

