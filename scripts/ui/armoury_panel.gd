class_name ArmouryPanel
extends PanelContainer
## The Armoury: equip weapons, buy earned weapons with Mohur coins, and buy
## premium weapons through the Store (Google Play in release builds).

signal closed

var _list: VBoxContainer
var _coins: Label
var _note: Label


func _ready() -> void:
	Store.ensure_started()
	theme = UiKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(1060, 600)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_child(UiKit.label("THE ARMOURY", 34, Game.C_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_coins = UiKit.label("", 24, Game.C_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	head.add_child(_coins)
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1020, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 1000
	_list.add_theme_constant_override("separation", 8)
	sc.add_child(_list)
	_note = UiKit.label("", 16, Color(0.85, 0.8, 0.7))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 1000
	v.add_child(_note)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	if not Store.owns(Armoury.BUNDLE_PRODUCT) and not _all_premium_owned():
		bottom.add_child(UiKit.button("All premium weapons  -  %s" % Store.price_text(Armoury.BUNDLE_PRODUCT, Armoury.BUNDLE_HINT), func(): Store.buy(Armoury.BUNDLE_PRODUCT), 460))
	bottom.add_child(UiKit.button("Restore purchases", func():
		Store.restore()
		_note.text = "Checking Google Play for earlier purchases..." if Store.mode() == "play" else "Restore works in the Play Store build.", 260))
	bottom.add_child(UiKit.button("Close", _close, 200))
	v.add_child(bottom)
	Store.purchase_finished.connect(_on_purchase)
	Store.prices_updated.connect(_refresh)
	Game.coins_changed.connect(func(_t, _g): _refresh())
	_refresh()
	if Store.mode() == "test":
		_note.text = "Development build: premium purchases are granted as free TEST purchases."
	else:
		_note.text = "Every level can be won with the Talwar. Earn Mohur in battle to unlock more weapons."


func _all_premium_owned() -> bool:
	for w in Armoury.premium_ids():
		if not w in Game.progress.owned_weapons:
			return false
	return true


func _refresh() -> void:
	_coins.text = "Mohur  %d" % int(Game.progress.coins)
	for c in _list.get_children():
		c.queue_free()
	for id in Armoury.ORDER:
		_list.add_child(_row(id))


func _row(id: String) -> Control:
	var w: Dictionary = Armoury.WEAPONS[id]
	var owned: bool = id in Game.progress.owned_weapons
	var equipped: bool = Game.progress.weapon == id
	var p := PanelContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var icon := _BladeIcon.new()
	icon.blade = w.blade
	icon.hilt = w.hilt
	icon.reach = w.reach
	icon.custom_minimum_size = Vector2(120, 70)
	h.add_child(icon)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 520
	var title: String = w.name + ("   [PREMIUM]" if w.kind == "premium" else "")
	info.add_child(UiKit.label(title, 22, Game.C_GOLD if w.kind != "premium" else Color("ffcf4a"), HORIZONTAL_ALIGNMENT_LEFT))
	var d := UiKit.label(w.desc, 15, Color("f3e3c0"), HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 520
	info.add_child(d)
	var stats := "Damage x%.2f   Reach x%.2f   Speed x%.2f" % [w.damage, w.reach, w.speed]
	if w.crit > 0.0:
		stats += "   Crit %d%%" % int(w.crit * 100)
	if w.burn > 0.0:
		stats += "   Burns"
	if w.coins > 1.0:
		stats += "   Mohur x%.1f" % w.coins
	info.add_child(UiKit.label(stats, 14, Color(0.8, 0.78, 0.7), HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(info)
	var b: Button
	if equipped:
		b = UiKit.button("Equipped", func(): pass, 260)
		b.disabled = true
	elif owned:
		b = UiKit.button("Equip", func():
			Game.progress.weapon = id
			Game.save_game()
			_refresh(), 260)
	elif w.kind == "coins":
		b = UiKit.button("Unlock  -  %d Mohur" % w.price, func():
			if Game.spend_coins(w.price):
				Game.progress.owned_weapons.append(id)
				Meta.on_weapons_changed()
				Game.progress.weapon = id
				Game.save_game()
				Audio.sfx("victory", 0.0, -6.0)
				_refresh()
			else:
				_note.text = "Not enough Mohur yet: win more battles, earn stars and keep your combos going.", 260)
		b.disabled = int(Game.progress.coins) < int(w.price)
	else:
		b = UiKit.button("Buy  -  %s" % Store.price_text(w.product, w.price_hint), func(): Store.buy(w.product), 260)
		b.disabled = not Store.available()
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return p


func _on_purchase(_id: String, ok: bool, message: String) -> void:
	_note.text = message
	if ok:
		Audio.sfx("victory", 0.0, -4.0)
	_refresh()


func _close() -> void:
	closed.emit()
	queue_free()


class _BladeIcon extends Control:
	var blade := Color.WHITE
	var hilt := Color.GOLD
	var reach := 1.0

	func _draw() -> void:
		var c := size * 0.5
		var L := 36.0 * reach + 20.0
		var pts := PackedVector2Array()
		for i in 9:
			var f := i / 8.0
			pts.append(Vector2(c.x - L * 0.5 + f * L, c.y + 10.0 - f * f * 14.0))
		draw_polyline(pts, blade, 5.0)
		draw_line(Vector2(c.x - L * 0.5 - 14, c.y + 10), Vector2(c.x - L * 0.5, c.y + 10), hilt, 6.0)
		draw_line(Vector2(c.x - L * 0.5, c.y + 2), Vector2(c.x - L * 0.5, c.y + 18), hilt, 4.0)
