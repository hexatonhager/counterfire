extends SceneTree
## Probe: how the battle HUD holds a field army, 32 squads a side, on a desktop
## and a phone. Facts only, for the room.

func _initialize() -> void:
	for vp0 in [Vector2(1280.0, 720.0), Vector2(1558.0, 720.0), Vector2(844.0, 390.0)]:
		var vp: Vector2 = vp0
		var u: Dictionary = CFGameUI.unit_card_layout(vp, 32)
		var cards: Array = u["cards"]
		var last: Rect2 = cards[cards.size() - 1] if not cards.is_empty() else Rect2()
		print("VP %s unit cards 32: card %.1f px, last ends y %.0f, minimap %.0f, fits %s" % [str(vp), float(u["card_height"]), last.end.y, (u["minimap"] as Rect2).end.y, str(u["fits"])])
		var j: Dictionary = CFGameUI.big_battle_jump_layout(vp, 32, 0)
		print("   jump buttons 33: rows %d, per row %d, panel %s" % [int(j["rows"]), int(j["per_row"]), str(j["panel"])])
		print("   roster rows 32 squads: row height %.1f, panel %.1f" % [CFGameUI.roster_row_height(vp.y, 12), CFGameUI.roster_panel_height(vp.y, 12)])
