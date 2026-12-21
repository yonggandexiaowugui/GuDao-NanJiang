extends "res://check_chapter.gd"

# Only fixture data below may reference a retired internal ID.
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://.godot")
	for old_task in ["collect","skirmish","seals","river","ending"]:
		slot = file_base+"legacy-test-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
		var data := {"version":2,"stage":11,"name":"测试","route":1,"hp":80,"main":"tiger",
			"support":"ember","herb":true,"parries":2,"tutorial":true,"elapsed":340.0,
			"outings":1,"entry":"test","rewards":["cave"],"inventory":{"tiger":{"level":1,"fed":true},"ember":{"level":1,"fed":true}},
			"journey":{"task":old_task,"team":1,"skill":1,"found":["Jade"],"survivors":6,"priority":1}}
		var original := JSON.stringify(data)
		var file := FileAccess.open(slot,FileAccess.WRITE)
		file.store_string(original)
		file.close()
		await start()
		await select_option("resume",0)
		var goal: String = {"seals":"review","river":"ending"}.get(old_task,old_task)
		check(game.journey.task==goal and game.main=="moon" and game.fists_first and game.support=="","Migration "+goal)
		check(game.inventory.keys()==["moon"] and game.journey.state.skill==0,"Stale equipment")
		check(FileAccess.get_file_as_string(slot)==original,"Load changed old file")
		game.checkpoint()
		check(game.save_ok and FileAccess.get_file_as_string(slot+".legacy")==original,"Backup "+goal)
		await start()
		await select_option("resume",0)
		check(game.journey.task==goal,"Progress changed on second load")
		for suffix in ["",".legacy",".bak",".tmp"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
	print("PASS old v2 progress, retired equipment, original backup, v4 reload")
	quit(1 if failed else 0)

