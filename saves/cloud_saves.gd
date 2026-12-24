class_name BioForgeCloudSaves
extends Node
## CLOUD SAVES — the Godot side of the mirror (Adam's
## design, 2026-10-18; port of web src/game/cloudSaves.ts).
##
## THE LAWS (Adam's): opt-in only, forever — nothing here
## runs for a player who didn't turn it on; the LOCAL
## save is the master and the cloud a mirror — this
## module only ever READS the local record to send it up,
## and brings a world down only when the player picks it
## by hand at the start-screen door; no silent overwrites
## in either direction (the box parks displaced copies
## server-side; imports land as NEW local saves).
##
## THE WORDS: the passphrase is THREE WORDS from
## saves/cloud_words.gd (the web list verbatim), drawn on
## the player's own device. The box never sees storage
## addressed by anything but the words' SHA-256
## fingerprint, and its guess-throttle is what makes
## three words enough. The words are the ONLY key: no
## account, no recovery, and the UI says so in plain
## words before a player relies on them. This device
## remembers the words in user://cloud_words.json after
## opt-in — readable by the player, sent nowhere but the
## box, and only ever as the request's secret header.
## They never ride inside a save record.
##
## Deliberately dumb, like the web original: wrappers
## that NEVER fail loudly — a dead network is a quiet
## "waiting", never an error in the player's face. Every
## callback receives null/false on ANY failure.

## The box's address — a sibling Worker to the game and
## the feed; saves live in their own KV namespace there.
const CLOUD_SAVES_URL := \
	"https://bioforge-saves.nomadthegrey71.workers.dev"
const DEFAULT_WORDS_PATH := "user://cloud_words.json"

## THE COALESCE LAW (2026-12-23, KV audit): the local
## autosave stays 30 s, but the cloud mirror rides it at
## most once per 5 minutes per world. Free-tier KV allows
## 1,000 writes/day account-wide and each mirror PUT
## costs 2 (displaced copy + save; the box no longer
## rewrites its index on steady autosave). Uncoalesced,
## one player ate ~285 writes/hour. Manual save, quit,
## and a world's first save force an immediate trip; the
## autosave funnel re-offers the freshest record every
## 30 s, so no pending-record timer is needed — the gate
## simply lets the first offer past the window through.
## The cloud copy can lag local by up to 5 minutes on a
## crash; local-master law already covers that.
const MIRROR_COALESCE_MS := 300_000

var _words_path: String = DEFAULT_WORDS_PATH
var _http: HTTPRequest
# One request in flight at a time; the mirror is
# fire-and-forget and the door is one tap at a time, so
# a queue of one with a waiting line is honest scale.
var _busy := false
var _queue: Array = []
var _pending_callback: Callable
# Last mirror ATTEMPT per slot (epoch ms). Attempt, not
# success: a dead network or a spent quota must not turn
# the 30 s autosave into a 30 s retry drum; manual/quit
# force past the gate when it matters.
var _mirror_attempt_ms: Dictionary = {}


## True when this offer may go up now; stamps the attempt
## when it may. Pure apart from the stamp, so the driven
## test can walk the clock without a network. A slot with
## no stamp yet is always due — a world's first mirror
## never waits, forced or not.
func mirror_gate(slot: String, force: bool, now_ms: int) -> bool:
	if force:
		_mirror_attempt_ms[slot] = now_ms
		return true
	var last := int(_mirror_attempt_ms.get(slot, 0))
	if last != 0 and now_ms - last < MIRROR_COALESCE_MS:
		return false
	_mirror_attempt_ms[slot] = now_ms
	return true


## `words_path` is injectable for the driven test.
func _init(words_path: String = DEFAULT_WORDS_PATH) -> void:
	_words_path = words_path


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


## The canonical passphrase: lowercase, single spaces,
## exactly three list-shaped words (3–8 letters each).
## The forgiving door — "Oak  FERN star" and
## "oak fern star" are the same words. Returns "" for
## anything that isn't a three-word passphrase, so a
## typo reads as "no worlds under those words".
static func canonicalize_passphrase(input: String) -> String:
	var words := input.strip_edges().to_lower().split(
		" ", false)
	# split(" ", false) drops empties but tabs survive;
	# normalize whitespace the forgiving way.
	if words.size() != 3:
		var cleaned := input.strip_edges().to_lower() \
			.replace("\t", " ").replace("\n", " ")
		words = cleaned.split(" ", false)
	if words.size() != 3:
		return ""
	for word: String in words:
		if word.length() < 3 or word.length() > 8:
			return ""
		for i in range(word.length()):
			var code := word.unicode_at(i)
			if code < 97 or code > 122:
				return ""
	return " ".join(words)


## Draw three fresh words from the shared list. Crypto
## randomness, like web's getRandomValues — the draw is
## the secret, so it comes from the OS, not randi().
static func generate_passphrase() -> String:
	var crypto := Crypto.new()
	var bytes := crypto.generate_random_bytes(12)
	var words: Array[String] = []
	for i in range(3):
		var draw := bytes.decode_u32(i * 4)
		words.append(BioForgeCloudWords.WORDS[
			draw % BioForgeCloudWords.WORDS.size()])
	return " ".join(words)


## This device's remembered words, or "" when cloud
## saves are off here. A stored value that no longer
## canonicalizes reads as off (never as a broken key).
func stored_passphrase() -> String:
	if not FileAccess.file_exists(_words_path):
		return ""
	var file := FileAccess.open(_words_path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return ""
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return ""
	return canonicalize_passphrase(
		String(parsed.get("words", "")))


## Remember (or forget, on "") this device's words.
func store_passphrase(secret: String) -> void:
	if secret.is_empty():
		if FileAccess.file_exists(_words_path):
			DirAccess.remove_absolute(
				ProjectSettings.globalize_path(_words_path))
		return
	var file := FileAccess.open(_words_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"words": secret}))
	file.close()


## The mirror's last successful trip up (epoch ms), so
## the start screen can say "last copy up: …" as a fact
## rather than a promise. 0 = never on this device.
func last_sync_ms() -> int:
	if not FileAccess.file_exists(_words_path):
		return 0
	var file := FileAccess.open(_words_path, FileAccess.READ)
	if file == null:
		return 0
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return 0
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return 0
	return int(parsed.get("last_sync_ms", 0))


## Stamp a successful mirror trip; failure is harmless.
func note_sync_success(now_ms: int) -> void:
	var secret := stored_passphrase()
	if secret.is_empty():
		return
	var file := FileAccess.open(_words_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"words": secret, "last_sync_ms": now_ms}))
	file.close()


## The envelope the box stores, built from a local
## record — the record travels VERBATIM inside it (the
## box never re-serializes; byte-identical round-trips
## are its law). Web buildCloudEnvelope shape.
static func build_envelope(record: Dictionary) -> Dictionary:
	var saved_at := int(record.get("saved_at", 0))
	return {
		"v": 1,
		"slot": String(record.get("id", "")),
		"name": String(record.get("name", "")),
		"seed": String(record.get("world_seed", "")),
		"updatedAt": Time.get_datetime_string_from_unix_time(
			saved_at / 1000) + "Z",
		"record": record,
	}


# ----------------------------------------------------------------
# The box's doors. Every callback resolves null/false on
# ANY failure — offline, throttled, a malformed answer —
# because the mirror must never interrupt the game.
# ----------------------------------------------------------------

## The player's cloud world list: callback(entries) with
## an Array of {slot, name, seed, updatedAt, size}; []
## for words with no worlds yet; null when unreachable.
func cloud_index(secret: String, callback: Callable) -> void:
	_enqueue(secret, "/index", HTTPClient.METHOD_GET, "",
		func(result: int, code: int, body: PackedByteArray) -> void:
			if result != HTTPRequest.RESULT_SUCCESS \
					or code < 200 or code >= 300:
				callback.call(null)
				return
			var json := JSON.new()
			if json.parse(body.get_string_from_utf8()) != OK:
				callback.call(null)
				return
			var parsed: Variant = json.data
			if not parsed is Dictionary \
					or not parsed.get("saves") is Array:
				callback.call(null)
				return
			callback.call(parsed["saves"]))


## Send one local record up: callback(true) when the box
## took it. Fire-and-forget by law — the local save is
## the master and never waits on the mirror. `force`
## (manual save / quit / first save) jumps the coalesce
## gate; `now_ms` is injectable for the driven test.
func cloud_put_save(
	secret: String, record: Dictionary, callback: Callable,
	force: bool = false, now_ms: int = -1
) -> void:
	var stamp := now_ms if now_ms >= 0 else int(
		Time.get_unix_time_from_system() * 1000.0)
	if not mirror_gate(String(record.get("id", "")), force, stamp):
		# Coalesced: honest false (the box did not take
		# this record); the funnel's next offer past the
		# window carries a fresher one up.
		callback.call(false)
		return
	_enqueue(secret, "/save", HTTPClient.METHOD_PUT,
		JSON.stringify(build_envelope(record)),
		func(result: int, code: int, _body: PackedByteArray) -> void:
			callback.call(
				result == HTTPRequest.RESULT_SUCCESS
				and code >= 200 and code < 300))


## Bring one world down: callback(record) or null. The
## caller lands it as a NEW local save — this never
## writes anything local itself.
func cloud_get_record(
	secret: String, slot: String, callback: Callable
) -> void:
	_enqueue(secret,
		"/save?slot=" + slot.uri_encode(),
		HTTPClient.METHOD_GET, "",
		func(result: int, code: int, body: PackedByteArray) -> void:
			if result != HTTPRequest.RESULT_SUCCESS \
					or code < 200 or code >= 300:
				callback.call(null)
				return
			var json := JSON.new()
			if json.parse(body.get_string_from_utf8()) != OK:
				callback.call(null)
				return
			var parsed: Variant = json.data
			if not parsed is Dictionary:
				callback.call(null)
				return
			var record: Variant = parsed.get("record")
			if not record is Dictionary \
					or String(record.get("id", "")).is_empty() \
					or not record.has("parked"):
				callback.call(null)
				return
			callback.call(record))


## Remove one world from the cloud (explicit-only; the
## local list's delete never reaches up here).
func cloud_delete_save(
	secret: String, slot: String, callback: Callable
) -> void:
	_enqueue(secret,
		"/save?slot=" + slot.uri_encode(),
		HTTPClient.METHOD_DELETE, "",
		func(result: int, code: int, _body: PackedByteArray) -> void:
			callback.call(
				result == HTTPRequest.RESULT_SUCCESS
				and code >= 200 and code < 300))


func _enqueue(
	secret: String, path: String, method: int,
	body: String, callback: Callable
) -> void:
	_queue.append({
		"secret": secret, "path": path, "method": method,
		"body": body, "callback": callback,
	})
	_pump()


func _pump() -> void:
	if _busy or _queue.is_empty():
		return
	var job: Dictionary = _queue.pop_front()
	_busy = true
	_pending_callback = job["callback"]
	var headers := PackedStringArray([
		"x-bioforge-secret: " + String(job["secret"]),
		"content-type: application/json",
	])
	var err := _http.request(
		CLOUD_SAVES_URL + String(job["path"]), headers,
		int(job["method"]), String(job["body"]))
	if err != OK:
		_busy = false
		var callback := _pending_callback
		_pending_callback = Callable()
		callback.call(HTTPRequest.RESULT_CANT_CONNECT, 0,
			PackedByteArray())
		_pump()


func _on_request_completed(
	result: int, code: int,
	_headers: PackedStringArray, body: PackedByteArray
) -> void:
	_busy = false
	var callback := _pending_callback
	_pending_callback = Callable()
	if callback.is_valid():
		callback.call(result, code, body)
	_pump()
