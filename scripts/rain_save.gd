extends RefCounted

const VERSION := 4
const CEREMONY := preload("res://scripts/ceremony.gd")
const JOURNEY_DATA := preload("res://scripts/journey_data.gd")
var path := "user://rain_trail.json"
var recovered := false

func migrate(record: Dictionary) -> Dictionary:
	# The old IDs only live in the importer. No retired item is carried forward.
	if record.get("main") not in ["tiger","moon"] or not record.get("inventory") is Dictionary:
		return {}
	var old_step := int(record.stage)
	record.fists = record.main=="tiger"
	record.main = "moon"
	record.petals = 8.0 if old_step>=9 else 0.0
	record.support = ""
	record.inventory = {"moon":{"level":1,"fed":old_step>=9}}
	record.rewards = ["first_volume"] if "first_volume" in record.rewards else []
	if old_step==1:
		record.stage = 2.0
	if record.route==-1 and old_step in [4,6]:
		record.stage += 1
	if record.route==1 and old_step==7:
		record.stage = 8.0
	if old_step==11:
		var old = record.get("journey")
		if not old is Dictionary or not old.get("task") is String:
			return {}
		var data := JOURNEY_DATA.fresh()
		data.task = {"seals":"review","rescue":"review","board":"review","river":"ending"}.get(old.task,old.task)
		if not JOURNEY_DATA.STEPS.has(data.task):
			return {}
		var area: int = JOURNEY_DATA.STEPS[data.task][0]
		if area>=2:
			data.level = 2
		if data.task in ["spring","cultivate"]:
			data.fangs = 4
		record.journey = JSON.parse_string(JSON.stringify(data))
		record.entry = JOURNEY_DATA.ACT[area]
	else:
		record.entry = "学堂" if old_step<3 else "青茅山"
	record.version = 3.0
	record.migrated = true
	return record

func read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(file_path))!=OK:
		return {}
	var r = parser.data
	if not r is Dictionary or r.get("version") not in [1.0,2.0,3.0,4.0]:
		return {}
	if not r.get("name") is String or not r.get("stage") is float or r.stage!=floorf(r.stage) or int(r.stage) not in range(1,15 if r.version==4 else 12):
		return {}
	if not r.get("hp") is float or r.get("route") not in [-1.0,0.0,1.0] or not r.get("rewards") is Array:
		return {}
	if not r.get("tutorial") is bool or not r.get("parries") is float or not r.get("elapsed") is float or not r.get("outings") is float:
		return {}
	if r.version<3:
		r = migrate(r)
		if r.is_empty():
			return {}
	if r.version==4:
		if not r.get("aptitude") is bool or not integer_in(r.get("stones"),0,1000000):
			return {}
		if not r.get("sea") is float or not is_finite(r.sea) or r.sea<0 or r.sea>(CEREMONY.CAP if r.aptitude else 100):
			return {}
		if r.stage>=12 and not valid_ceremony(r):
			return {}
	var before_pick: bool = int(r.stage) in [12,13]
	if r.get("main")!=("" if before_pick else "moon") or r.get("support") not in ["","little_light","copper_skin"]:
		return {}
	if not r.get("fists") is bool or not r.get("petals") is float or not r.get("inventory") is Dictionary:
		return {}
	if before_pick:
		return r if r.inventory.is_empty() else {}
	if not r.inventory.has("moon") or (r.support!="" and not r.inventory.has(r.support)):
		return {}
	for id in r.inventory:
		var item = r.inventory[id]
		if id not in ["moon","little_light","copper_skin"] or not item is Dictionary or item.get("level")!=1 or not item.get("fed") is bool:
			return {}
	if r.stage==11 and not JOURNEY_DATA.valid(r.get("journey")):
		return {}
	return r

func integer_in(value: Variant, low: int, high: int) -> bool:
	return value is float and value>=low and value<=high and value==floorf(value)

func valid_ceremony(r: Dictionary) -> bool:
	var c = r.get("ceremony")
	if not c is Dictionary or not r.aptitude or r.get("support")!="" or r.route!=0:
		return false
	if not integer_in(c.get("steps"),0,CEREMONY.STEPS) or not integer_in(c.get("work"),0,CEREMONY.NEED):
		return false
	if c.get("sea")!=r.sea or c.get("stones")!=r.stones or not integer_in(r.sea,0,CEREMONY.CAP):
		return false
	if r.stones<3 or r.stones>CEREMONY.START_STONES or (r.stage!=14 and c.work!=0):
		return false
	if c.steps<CEREMONY.STEPS:
		return r.stage==12 and r.sea==0
	return r.stage==14 or r.sea==CEREMONY.CAP

func load_slot() -> Dictionary:
	var data := read(path)
	recovered = false
	if data.is_empty():
		data = read(path + ".bak")
		recovered = not data.is_empty()
	return data

func write(record: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(record))
	file.close()
	if read(tmp).is_empty():
		return false
	var old := read(path)
	if old.get("migrated",false) and not FileAccess.file_exists(path+".legacy"):
		if DirAccess.copy_absolute(path,path+".legacy")!=OK:
			return false
	if not old.is_empty():
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(tmp, path) == OK
