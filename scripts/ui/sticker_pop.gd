class_name StickerPop extends CanvasLayer
## New stickers for the album: they land at the right edge one after the other, then hop into the
## book. It waits for nobody and takes no key.

const SIDE := 210.0
const EVERY := 0.55
const STAY := 2.4
const MOST := 4                  ## more at once only say so by the book's bounce

## Shows the stickers in `ids` that are new; call it with what Game.earn() returned.
static func show_new(parent: Node, ids: Array, wait := 0.6) -> void:
	if ids.is_empty() or DisplayServer.get_name() == "headless":
		return
	var pop := StickerPop.new()
	parent.add_child(pop)
	pop._run(ids.slice(0, MOST), wait)

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

func _run(ids: Array, wait: float) -> void:
	var book := UiKit.icon_rect("album", 120, Color.WHITE)
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", MenuStyle.card(Album.COVER, 34, Color.WHITE, 6, 14))
	holder.add_child(book)
	add_child(holder)
	holder.reset_size()
	var x := 1920.0 - SIDE * 0.5 - 40.0
	holder.position = Vector2(x - holder.size.x * 0.5, 1130.0)
	holder.pivot_offset = holder.size * 0.5
	var rest := 1080.0 - holder.size.y - 34.0
	var go := create_tween()
	go.tween_interval(wait)
	go.tween_property(holder, "position:y", rest, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var top := rest - 30.0 - ids.size() * (SIDE + 6.0)
	for k in ids.size():
		var one := StickerView.new(ids[k], SIDE, 1)
		one.position = Vector2(x - SIDE * 0.5, top + k * (SIDE + 6.0))
		one.rotation = 0.09 * (1.0 if k % 2 else -1.0)
		add_child(one)
		one.slap(wait + 0.35 + EVERY * k)
		var fly := one.create_tween()
		fly.tween_interval(wait + 0.35 + EVERY * ids.size() + STAY + 0.22 * k)
		fly.tween_property(one, "position", holder.position * Vector2(1, 0) + Vector2(holder.size.x * 0.5 - SIDE * 0.5, rest + holder.size.y * 0.5 - SIDE * 0.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		fly.parallel().tween_property(one, "scale", Vector2.ONE * 0.2, 0.35).set_ease(Tween.EASE_IN)
		fly.tween_callback(func() -> void:
			one.hide()
			UiKit.play(self, "star", -6.0)
			var hop := holder.create_tween()
			hop.tween_property(holder, "scale", Vector2.ONE * 1.18, 0.09)
			hop.tween_property(holder, "scale", Vector2.ONE, 0.14))
	var end := create_tween()
	end.tween_interval(wait + 0.35 + EVERY * ids.size() + STAY + 0.22 * ids.size() + 0.9)
	end.tween_property(holder, "position:y", 1140.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	end.tween_callback(queue_free)
