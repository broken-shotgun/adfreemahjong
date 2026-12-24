extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	get_window().size = Vector2i(1080, 1920)
	get_window().content_scale_size = Vector2i(0, 0)
	await get_tree().process_frame
	SaveManager.data = SaveManager.default_data()
	SaveManager.data["version"] = 2
	SaveManager.data["prize_vault"]["migration_v2_done"] = true
	Economy.ensure_defaults()
	SaveManager.data["prize_vault"]["boxes"] = ["legendary", "epic", "rare", "common"]
	SaveManager.save_game()
	AppSettings.set_reduce_motion(false)
	AppSettings.set_reduce_flashing(false)
	var screen: Control = load("res://scenes/prize_unboxing.tscn").instantiate()
	get_tree().root.add_child(screen)
	await _settle(8)
	var result := {
		"id": "royalflush",
		"name": "Royal Flush",
		"description": "A legendary gold-and-violet exhibition set.",
		"category": "tileset",
		"rarity": "legendary",
		"asset_path": "res://assets/tiles/tile_base_royalflush.svg",
		"box_tier": "legendary",
		"duplicate": false,
		"refund": 0,
		"used_free_key": true,
		"keys_remaining": 3,
	}
	print("SCREEN BUY BUTTON rect=", screen.buy_button.get_global_rect(), " text=", screen.buy_button.text)
	print("SCREEN UNLOCK BUTTON rect=", screen.unlock_button.get_global_rect(), " text=", screen.unlock_button.text)
	print("SCREEN KEY HEADER rect=", screen._key_header.get_global_rect(), " key_label=", screen.key_label.get_global_rect())
	print("SCREEN TIER LABEL rect=", screen.tier_label.get_global_rect())
	print("SCREEN STAGE AREA rect=", screen._stage_area.get_global_rect())
	print("SCREEN BOX HOLDER rect=", screen._box_holder.get_global_rect(), " box_root=", screen._box_root.get_global_rect())
	screen._spawn_stage(result)
	await _settle(16)
	var stage: Control = screen._stage_layer
	print("STAGE rect=", stage.get_global_rect())
	for child in stage.get_children():
		print("  ", child.name, " ", child.get_class(), " rect=", child.get_global_rect())
	for child in stage.get_children():
		if child is VBoxContainer:
			_dump(child, "CONTENT")
	var close_btn := stage.find_child("CloseButton", true, false)
	if close_btn != null:
		print("CLOSE BUTTON rect=", close_btn.get_global_rect(), " text=", (close_btn as Button).text, " icon=", (close_btn as Button).icon)
		var parent := close_btn.get_parent()
		print("  parent=", parent.name, " ", parent.get_class(), " rect=", parent.get_global_rect())

func _dump(node: Node, indent: String) -> void:
	var c := node as Control
	if c != null:
		var txt := ""
		if c is Label:
			txt = " text=" + (c as Label).text
		elif c is Button:
			txt = " text=" + (c as Button).text
		print(indent, " ", c.name, " ", c.get_class(), " rect=", c.get_global_rect(), txt)
	for child in node.get_children():
		_dump(child, indent + "  ")
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png("C:/Users/jp/AppData/Local/Temp/opencode/prize_stage.png")
	print("SHOT err=", err, " size=", img.get_width(), "x", img.get_height())
	get_tree().quit(0)

func _settle(frames: int = 4) -> void:
	for i in range(frames):
		await get_tree().process_frame
