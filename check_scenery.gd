extends "res://check_chapter.gd"

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	slot = file_base+"route-art-%d.json" % OS.get_process_id()
	await start()
	game.main = "moon"
	game.route = -1
	for spot in [
		["village",2,0,0,0.0],["inn",2,0,-8,-1.04],["gate",3,0,-10,0.0],
		["grove",5,-8,-29,0.0],["cleft",7,0,-54,0.0],["relic",7,0,-66,0.0],
		["school",8,0,-8,PI]]:
		game.enter(spot[1],true)
		game.hero.position = Vector3(spot[2],0,spot[3])
		ui.yaw = spot[4]
		game.controls.pitch = 0.3
		for i in 28:
			await physics_frame
		await shoot("view-"+spot[0])
		check(game.stage==spot[1],"Unexpected progression")
	game.queue_free()
	await process_frame
	print("PASS scenery")
	quit(1 if failed else 0)

