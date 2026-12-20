class_name BioForgeLiveSurfaces
extends RefCounted
## Live surfaces law — parity landing (news / feedback /
## credits / donate / Playtest Kit), ported from web
## game/systemFeed.ts + game/links.ts + game/buildNotes.ts
## + components/kitLock.ts + components/playtestSearch.ts.
##
## Pure logic only: the defensive feed parse, seen-state,
## stale-build lines, feedback payloads, the kit lock
## fingerprint, the broadcast envelope, and the search
## ranking. Panels render and fetch; nothing here touches
## a node, a save, or the network.
##
## THE GAME NEVER BLOCKS ON THE FEED (web law): fetch
## failure is silence and play proceeds. Seen-state is
## per-device (user://), never in the save: what you have
## read is a fact about your screen, not your world.

## Where the feed lives (web SYSTEM_FEED_URL verbatim):
## a tiny JSON document served by the bioforge-feed
## Worker, outside the game build.
const SYSTEM_FEED_URL := \
	"https://bioforge-feed.nomadthegrey71.workers.dev/"

## The doors out (web game/links.ts verbatim). DONATE_URL
## stays empty until the itch page stands — the door
## renders capped and honest, exactly as web.
const KOFI_URL := "https://ko-fi.com/nomadthegrey"
const DONATE_URL := ""
const FEEDBACK_EMAIL := "bioforge.game@gmail.com"

## EmailJS public config. The web build carries NO
## EmailJS config (checked committed links.ts +
## FeedbackModal.tsx 2026-12-20: delivery is the player's
## own mail program via mailto, copy-address beside it),
## so these stay empty and the mailto door is the live
## one. The day Adam supplies public service/template/
## user IDs they land here — public IDs only, never a
## private key — and the panel sends through EmailJS
## instead, payload shaped by emailjs_payload() below.
const EMAILJS_SERVICE_ID := ""
const EMAILJS_TEMPLATE_ID := ""
const EMAILJS_PUBLIC_KEY := ""
const EMAILJS_ENDPOINT := \
	"https://api.emailjs.com/api/v1.0/email/send"

## This build's stamp + notes (web buildNotes.ts shape).
## "godot-dev" never calls itself stale against the web
## feed's ISO stamps (lexicographic compare, web law).
const BUILD_ID := "godot-dev"
const BUILD_NOTES_TITLE := "The live doors open"
const BUILD_NOTES_LINES: Array[String] = [
	"News, feedback, credits, and support now live in " \
		+ "this build too — on the start screen and in " \
		+ "the HUD, plain doors with plain words.",
	"Word from the grower arrives here when there is " \
		+ "word. Nothing posted means nothing owed: the " \
		+ "world stays free, and quiet is honest.",
]

const FEED_ACTIONS: Array[String] = [
	"none", "refresh", "refresh-required", "new-game"]
const STALE_BUILD_LINES := {
	"refresh": "A new build is live — refresh when you " \
		+ "reach a good stopping point. Your world " \
		+ "saves as always.",
	"refresh-required": "A new build is live, and this " \
		+ "one matters — please refresh soon. The old " \
		+ "build and the new world may not agree until " \
		+ "you do.",
	"new-game": "A new build is live — and it asks for " \
		+ "a fresh world. Your atlas keeps the old ones " \
		+ "safe; start a new game when you are ready.",
}

const SEEN_PATH := "user://bioforge_system_feed_seen.json"
const KIT_REMEMBER_PATH := "user://bioforge_kit_unlock.txt"


# --- Feed parse (web parseSystemFeed, defensive) ---

## Garbled in, silence out: returns {} for anything that
## is not a feed-shaped document. Broadcasts missing id/
## title/body are dropped, never rendered as nonsense.
static func parse_feed(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var doc: Dictionary = raw
	var action := String(doc.get("action", "none"))
	if not FEED_ACTIONS.has(action):
		action = "none"
	var broadcasts: Array = []
	var raw_list: Variant = doc.get("broadcasts", [])
	if raw_list is Array:
		for entry: Variant in raw_list:
			if not entry is Dictionary:
				continue
			var b: Dictionary = entry
			if not b.get("id") is String \
					or not b.get("title") is String \
					or not b.get("body") is String:
				continue
			broadcasts.append({
				"id": String(b["id"]),
				"date": String(b.get("date", "")) \
					if b.get("date") is String else "",
				"title": String(b["title"]),
				"body": String(b["body"]),
				"priority": "notice" \
					if String(b.get("priority", "")) \
						== "notice" else "panel",
				"expires": String(b.get("expires", "")) \
					if b.get("expires") is String else "",
			})
	return {
		"latest_build": String(doc.get("latestBuild", "")) \
			if doc.get("latestBuild") is String else "",
		"action": action,
		"broadcasts": broadcasts,
	}


## Broadcasts still alive on `today` (YYYY-MM-DD): an
## expiring broadcast shows THROUGH its expiry day.
static func active_broadcasts(
		feed: Dictionary, today: String) -> Array:
	var out: Array = []
	for b: Dictionary in feed.get("broadcasts", []):
		var expires := String(b.get("expires", ""))
		if expires.is_empty() or expires >= today:
			out.append(b)
	return out


## The stale-build verdict (web staleBuildLine): a newer
## stamp than mine speaks at its action level; "none"
## and dev builds stay silent.
static func stale_build_line(
		feed: Dictionary, my_build: String = BUILD_ID) -> String:
	if my_build == "dev" or my_build == BUILD_ID:
		return ""
	var latest := String(feed.get("latest_build", ""))
	if latest.is_empty() or latest <= my_build:
		return ""
	return String(STALE_BUILD_LINES.get(
		String(feed.get("action", "none")), ""))


static func today_iso() -> String:
	return Time.get_date_string_from_system(true)


# --- Seen-state (device-local, never the save) ---

static func load_seen(path: String = SEEN_PATH) -> Dictionary:
	var empty := {"last_seen_build": "", "seen_broadcasts": []}
	if not FileAccess.file_exists(path):
		return empty
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return empty
	var seen_ids: Array = []
	var raw_ids: Variant = parsed.get("seen_broadcasts", [])
	if raw_ids is Array:
		for value: Variant in raw_ids:
			if value is String:
				seen_ids.append(value)
	return {
		"last_seen_build": String(
			parsed.get("last_seen_build", "")) \
			if parsed.get("last_seen_build") is String else "",
		"seen_broadcasts": seen_ids,
	}


static func save_seen(
		seen: Dictionary, path: String = SEEN_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(seen))
	return true


## How much news stands unread: the build greeting counts
## once until seen; each unseen live broadcast once.
static func unread_count(
		feed: Dictionary, seen: Dictionary,
		today: String) -> int:
	var n := 0
	if String(seen.get("last_seen_build", "")) != BUILD_ID:
		n += 1
	var seen_ids: Array = seen.get("seen_broadcasts", [])
	for b: Dictionary in active_broadcasts(feed, today):
		if not seen_ids.has(String(b["id"])):
			n += 1
	return n


## Everything currently shown becomes seen (web markSeen).
static func mark_seen(
		feed: Dictionary, seen: Dictionary,
		today: String) -> Dictionary:
	var ids: Array = []
	for value: Variant in seen.get("seen_broadcasts", []):
		if not ids.has(value):
			ids.append(value)
	for b: Dictionary in active_broadcasts(feed, today):
		if not ids.has(String(b["id"])):
			ids.append(String(b["id"]))
	return {"last_seen_build": BUILD_ID, "seen_broadcasts": ids}


# --- Feedback payloads (web FeedbackModal compose half) ---

## The composed note: subject from kind + first line,
## footer with build + where, when the player allows it.
static func feedback_note(
		kind: String, message: String,
		include_context: bool, context_line: String) -> Dictionary:
	var kind_word := "Issue" if kind == "issue" \
		else "Recommendation"
	var trimmed := message.strip_edges()
	var first_line := ""
	if not trimmed.is_empty():
		first_line = trimmed.split("\n")[0].substr(0, 48)
	var subject := "BioForge — " + kind_word
	if not first_line.is_empty():
		subject += ": " + first_line
	var body := trimmed
	if include_context:
		body += "\n\n— — —\nBuild: " + BUILD_ID
		if not context_line.is_empty():
			body += "\nWhere: " + context_line
	return {"subject": subject, "body": body, "kind": kind}


## The live door today (web handleSend): the player's own
## mail program, pre-addressed and pre-written.
static func feedback_mailto(note: Dictionary) -> String:
	return "mailto:" + FEEDBACK_EMAIL \
		+ "?subject=" + String(note["subject"]).uri_encode() \
		+ "&body=" + String(note["body"]).uri_encode()


## The EmailJS envelope, shaped but unsent until public
## IDs exist above. Config is injectable so the driven
## test proves the shape without any real IDs — and
## without sending anything, ever.
static func emailjs_payload(
		note: Dictionary, service_id: String,
		template_id: String, public_key: String) -> Dictionary:
	return {
		"service_id": service_id,
		"template_id": template_id,
		"user_id": public_key,
		"template_params": {
			"to_email": FEEDBACK_EMAIL,
			"subject": String(note["subject"]),
			"message": String(note["body"]),
			"kind": String(note["kind"]),
			"build": BUILD_ID,
		},
	}


static func emailjs_configured() -> bool:
	return not EMAILJS_SERVICE_ID.is_empty() \
		and not EMAILJS_TEMPLATE_ID.is_empty() \
		and not EMAILJS_PUBLIC_KEY.is_empty()


# --- Playtest search (web playtestSearch.ts ranking) ---

## Rows are {id, name}. Name-prefix first, then name
## contains, then id-only; alphabetical inside each band.
## Underscores in ids read as spaces ("lantern shield"
## finds lantern_shield).
static func filter_search_rows(
		rows: Array, query: String, limit: int = 8) -> Array:
	var q := query.strip_edges().to_lower()
	if q.is_empty():
		return rows.slice(0, limit)
	var banded: Array = []
	for row: Dictionary in rows:
		var name := String(row["name"]).to_lower()
		var id := String(row["id"]).to_lower()
		var band := -1
		if name.begins_with(q):
			band = 0
		elif name.contains(q):
			band = 1
		elif id.replace("_", " ").contains(q) \
				or id.contains(q):
			band = 2
		if band >= 0:
			banded.append({"row": row, "band": band})
	banded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["band"]) != int(b["band"]):
			return int(a["band"]) < int(b["band"])
		return String(a["row"]["name"]) < String(b["row"]["name"]))
	var out: Array = []
	for entry: Dictionary in banded.slice(0, limit):
		out.append(entry["row"])
	return out


# --- Kit lock + broadcast (web kitLock.ts) ---
#
# THE LOCK IS A COURTESY SCREEN, not a security boundary:
# it keeps a curious hand on a shared machine out of the
# debug kit. What ships is the same iterated FNV-1a
# FINGERPRINT the web bundle carries — the code itself
# appears nowhere here, in this repo, or in any chat.
# The real door is the feed Worker's: publishing checks
# a secret that lives only in the Worker's settings.
# The publish code is never stored; it is typed per send.

const KIT_HASH_ROUNDS := 1000
const KIT_HASH_SALT := "bioforge-kit:"
const KIT_CODE_FINGERPRINT := "029f96a5"


static func kit_code_fingerprint(code: String) -> String:
	var h := 0x811c9dc5
	var input := KIT_HASH_SALT + code
	for round_index in KIT_HASH_ROUNDS:
		for i in input.length():
			h = (h ^ input.unicode_at(i)) & 0xffffffff
			h = (h * 0x01000193) & 0xffffffff
		h = (h ^ (round_index + 1)) & 0xffffffff
		h = (h * 0x01000193) & 0xffffffff
	return "%08x" % h


static func kit_unlocks(code: String) -> bool:
	return not code.is_empty() \
		and kit_code_fingerprint(code) == KIT_CODE_FINGERPRINT


## Remember-this-device: a flag file holding the public
## fingerprint, nothing more (web loadKitRemembered).
static func load_kit_remembered(
		path: String = KIT_REMEMBER_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return FileAccess.get_file_as_string(path).strip_edges() \
		== KIT_CODE_FINGERPRINT


static func save_kit_remembered(
		on: bool, path: String = KIT_REMEMBER_PATH) -> void:
	if on:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(KIT_CODE_FINGERPRINT)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## The broadcast envelope (web buildPublishBody). The
## code travels in the request and is checked by the
## Worker; this side only shapes it.
static func publish_body(
		code: String, title: String, body: String,
		priority: String) -> Dictionary:
	return {
		"code": code,
		"title": title.strip_edges(),
		"body": body.strip_edges(),
		"priority": "notice" if priority == "notice" else "panel",
	}
