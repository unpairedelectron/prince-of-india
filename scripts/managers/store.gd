extends Node
## In-app purchases. Autoloaded as "Store".
##
## On Android it talks to the Google Play Billing plugin for Godot
## (singleton "GodotGooglePlayBilling", https://github.com/godot-sdk-integrations/godot-google-play-billing).
## The plugin must be installed in android/plugins and enabled in the export
## preset (gradle build); see documentation/PLAY_STORE.md.
##
## Anywhere else (desktop, editor, tests):
##   - debug builds grant purchases at once as clearly labelled TEST purchases
##     (no money moves), so the Armoury can be tested;
##   - release builds without the plugin report purchases as unavailable.
##
## Written against plugin release 3.1.0 (Godot 4.5.1, Play Billing Library 8).
## NOT VERIFIED ON A DEVICE yet: test with a Play Console internal-testing track
## and licence-tester accounts before release (documentation/PLAY_STORE.md).

signal purchase_finished(product_id: String, ok: bool, message: String)
signal prices_updated

const PRODUCTS := ["weapon_urumi", "weapon_agni_khanda", "weapon_suvarna_talwar", "armoury_bundle"]

var _billing: Object = null
var _connected := false
var prices := {}          ## product id -> localised price string from Play
var _pending := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Google Play Billing starts only when the Armoury opens (not at launch), so a
## problem in the billing service can never stop the game from starting.
func ensure_started() -> void:
	if _billing or not Engine.has_singleton("GodotGooglePlayBilling"):
		return
	CrashGuard.crumb("billing: init")
	if true:
		_billing = Engine.get_singleton("GodotGooglePlayBilling")
		_billing.initPlugin()
		_connect_signal("connected", _on_connected)
		_connect_signal("disconnected", func(): _connected = false)
		_connect_signal("connect_error", func(_c, _m): _connected = false)
		_connect_signal("query_product_details_response", _on_details)
		_connect_signal("on_purchase_updated", _on_purchase_updated)
		_connect_signal("query_purchases_response", _on_query_purchases)
		_billing.startConnection()
		CrashGuard.crumb("billing: connecting")


func _connect_signal(sig: String, cb: Callable) -> void:
	if _billing.has_signal(sig):
		_billing.connect(sig, cb)


## "play" (real store), "test" (debug grant) or "none".
func mode() -> String:
	if _billing or Engine.has_singleton("GodotGooglePlayBilling"):
		return "play"
	return "test" if OS.is_debug_build() else "none"


func available() -> bool:
	return mode() == "test" or (mode() == "play" and _connected)


func price_text(product_id: String, hint: String) -> String:
	return prices.get(product_id, hint)


func owns(product_id: String) -> bool:
	return product_id in Game.progress.premium


func buy(product_id: String) -> void:
	match mode():
		"test":
			_grant(product_id)
			purchase_finished.emit(product_id, true, "TEST purchase granted (debug build - no money charged).")
		"play":
			if not _connected:
				purchase_finished.emit(product_id, false, "Google Play is not connected. Check your connection and try again.")
				return
			_pending = product_id
			var r = _billing.purchase(product_id, false)
			if typeof(r) == TYPE_DICTIONARY and int(r.get("response_code", 0)) != 0:
				purchase_finished.emit(product_id, false, "Purchase could not start: %s" % r.get("debug_message", "unknown error"))
		_:
			purchase_finished.emit(product_id, false, "Purchases are not available in this build.")


## Re-reads purchases from Play (new phone, reinstall).
func restore() -> void:
	if mode() == "play" and _connected:
		_billing.queryPurchases("inapp")


func _grant(product_id: String) -> void:
	if not product_id in Game.progress.premium:
		Game.progress.premium.append(product_id)
	var ids: Array = Armoury.premium_ids() if product_id == Armoury.BUNDLE_PRODUCT else []
	for w in Armoury.ORDER:
		if Armoury.WEAPONS[w].get("product", "") == product_id:
			ids.append(w)
	for w in ids:
		if not w in Game.progress.owned_weapons:
			Game.progress.owned_weapons.append(w)
	Meta.on_weapons_changed()
	Game.save_game()


# ------------------------------------------------------------- Play callbacks

func _on_connected() -> void:
	_connected = true
	CrashGuard.crumb("billing: connected")
	# the Java side takes a String[]: pass a PackedStringArray, never a plain Array
	_billing.queryProductDetails(PackedStringArray(PRODUCTS), "inapp")
	_billing.queryPurchases("inapp")


func _on_details(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) != 0:
		return
	for d in response.get("product_details", []):
		if typeof(d) == TYPE_DICTIONARY:
			var id: String = d.get("product_id", d.get("id", ""))
			var price: String = str(d.get("one_time_purchase_offer_details", {}).get("formatted_price", d.get("price", "")))
			if id != "" and price != "":
				prices[id] = price
	prices_updated.emit()


func _on_purchase_updated(response: Dictionary) -> void:
	var code := int(response.get("response_code", -1))
	if code == 0:
		_apply_purchases(response.get("purchases", []), true)
	elif code == 1:   # USER_CANCELED
		purchase_finished.emit(_pending, false, "Purchase cancelled.")
	elif code == 7:   # ITEM_ALREADY_OWNED: restore it
		restore()
		purchase_finished.emit(_pending, true, "You already own this. Restoring it now.")
	else:
		purchase_finished.emit(_pending, false, "Purchase failed: %s" % response.get("debug_message", "error %d" % code))


func _on_query_purchases(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) == 0:
		_apply_purchases(response.get("purchases", []), false)


func _apply_purchases(purchases: Array, announce: bool) -> void:
	for p in purchases:
		if typeof(p) != TYPE_DICTIONARY:
			continue
		# purchase_state 1 = PURCHASED (0 unspecified, 2 pending)
		if int(p.get("purchase_state", 1)) != 1:
			continue
		var ids: Array = Array(p.get("product_ids", []))
		for id in ids:
			_grant(id)
			if announce:
				purchase_finished.emit(id, true, "Purchase complete. Thank you!")
		# Play refunds purchases that are not acknowledged within 3 days
		if not p.get("is_acknowledged", false) and p.has("purchase_token"):
			_billing.acknowledgePurchase(p.purchase_token)
