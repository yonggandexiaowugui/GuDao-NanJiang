extends "res://check_chapter.gd"

const LAB := preload("res://scenes/preview.tscn")

func run() -> void:
	shots = DisplayServer.get_name()!="headless"
	for i in 8:
		game = LAB.instantiate()
		root.add_child(game)
		await physics_frame
		ui = game.controls
		if i==0:
			await shoot("preview")
		await select_option("preview",i)
		if i==0:
			await shoot("start")
		if i<6:
			await select_option("create" if i==0 else "preview_gear",i%2)
		elif i==7:
			await select_option("preview_river",0)
		if i==0:
			key(KEY_ESCAPE)
		check(game.saved.is_empty(),"Preview used a real save")
		if i>0:
			check(game.journey.task==game.DESTINATIONS[i],"Wrong chapter")
		if i==4:
			await shoot("village")
		key(KEY_B)
		await select_option("preview_bag",0)
		game.queue_free()
		await process_frame
	print("PASS eight preview start points")
	quit(1 if failed else 0)

