extends SceneTree
## State-only integration. No player path, window manipulation or campaign UI.
## All writes go into a new sandbox folder beneath --qa-out or the OS temp dir.
## godot --headless --audio-driver Dummy --path <project> --script res://tests/sharing_flow.gd -- --qa-out=<scratch>
const State = preload("res://scripts/campaign/five_day_state.gd")
const Smoke = preload("res://tests/five_day_state_smoke.gd")
const Week = preload("res://scripts/sharing/week.gd")
const Boxes = preload("res://scripts/sharing/parcel_rules.gd")
const Papers = preload("res://scripts/sharing/paper_rules.gd")
const Reply = preload("res://scripts/sharing/reply.gd")
const SENTINEL := "A-private-sentence-that-must-not-appear"
var checks := 0
var errors: Array[String] = []
var scratch := ""
var visited: Array[String] = []
var total_steps := 0
var completed: Array[String] = []

func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or AudioServer.get_driver_name() != "Dummy":
		push_error("Use headless display and Dummy audio only.")
		quit(2)
		return
	var temp := OS.get_environment("TEMP")
	if temp.is_empty():
		temp = OS.get_environment("TMPDIR")
	if temp.is_empty() and OS.has_feature("linux"):
		temp = "/tmp"
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--qa-out="):
			temp = option.trim_prefix("--qa-out=")
	if not temp.is_absolute_path() or temp.contains("://"):
		push_error("Use an absolute QA scratch folder.")
		quit(2)
		return
	scratch = temp.replace("\\", "/").simplify_path().path_join("sharing-flow-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if scratch.to_lower().begins_with(OS.get_user_data_dir().replace("\\", "/").to_lower()) or DirAccess.dir_exists_absolute(scratch) or DirAccess.make_dir_recursive_absolute(scratch) != OK:
		push_error("A fresh non-player directory is required.")
		quit(2)
		return
	_run.call_deferred()

func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		push_error(what)
		errors.append(what)
	return ok

func _slot(tag: String) -> State:
	var s := State.new()
	s.path = scratch.path_join(tag + ".json")
	return s

func _reload(s: State, tag: String) -> bool:
	# JSON numbers come back as floats and typed arrays as untyped arrays.
	# Compare the complete wire representation, including nested chapter data.
	var expected: Dictionary = JSON.parse_string(JSON.stringify(s.state.get("sharing_week", {})))
	if not check(s.load_journey() and not s.recovered_backup, tag + " loads primary file"):
		return false
	if not check(s.state.get("sharing_week", {}) == expected, tag + " exact sharing contents"):
		return false
	var fresh := State.new()
	fresh.path = s.path
	return check(fresh.load_journey() and not fresh.recovered_backup and fresh.state.get("sharing_week", {}) == expected and fresh.token() == s.token(), tag + " cold instance agrees")

func _fail_write(s: State, attempt: Callable, tag: String) -> void:
	var normal := s.path
	var disk := FileAccess.get_sha256(normal)
	var before := s.state.duplicate(true)
	s.path = normal.path_join("not-a-directory/save.json")
	var result: bool = attempt.call()
	s.path = normal
	check(not result and before == s.state and not disk.is_empty() and FileAccess.get_sha256(normal) == disk, tag + " rolls back memory and disk")

func _sources() -> void:
	check(not Week.active({"sharing_week": []}) and not Week.valid([], 1), "malformed week is not a journey")
	for n in range(1, 16):
		var id := "C%02d" % n
		var ticket := Week.owner_item(id)
		check(ticket.owner == "Anne" and not Week.gift_origin(id, false).is_empty() and not Week.gift_origin(id, true).is_empty(), "personal origin " + id)
		check(ticket.source == Week.Gifts.data[id].source and ticket.donation_policy == ("copy" if Week.Gifts.data[id].copy else "give"), "policy " + id)
		if ticket.source == "atelier":
			check(not Week.pick(Week.fresh(), id, "atelier", 1, SENTINEL), "no raw letter as a copy " + id)
			continue
		var issued := Week.fresh()
		for place: String in Week.TRAY:
			if id in Week.TRAY[place]:
				check(Week.pick(issued, id, place, 1) and Week.allowed(issued, id), "issued from " + place + " " + id)
				break
		check(issued.bag.has(id) and Week.valid(JSON.parse_string(JSON.stringify(issued)), 1), "wire ticket " + id)
	var w := Week.fresh()
	check(not Week.pick(w, "C11", "market", 1) and not Week.pick(w, "C11", "community_center", 1, SENTINEL), "neither a market gift nor a hidden print")
	check(Week.pick(w, "C11", "community_center", 1) and Week.toggle(w, "C11"), "Mingming's stickers")
	check(w.bag.C11.source == "grocer" and Week.gift_origin("C11", false).contains("冥冥") and Week.gift_origin("C11", true).contains("Mingming"), "same giver in both languages")
	check(Week.items("C11", 1)[0].donor_id == "Anne" and Week.items("G16", 3)[0].donor_id == "grocer", "personal sample and entrusted gift have distinct senders")
	var counter := Week.fresh()
	counter.seen.bookmark_demo = true
	counter.seen.counter_1 = true
	check(Week.valid(counter, 1) and "G02" not in Week.local_choices(counter, "bookstore", 1) and not Week.pick(counter, "G02", "bookstore", 1), "no doorstep repeat after opening the tray")
	check(Week.pick(counter, "C08", "bookstore", 1), "Maya's optional spare is independent")
	counter.seen.erase("counter_1")
	counter.drafts.P01 = Boxes.solution("P01")
	check(Week.valid(counter, 1) and not Week.pick(counter, "G01", "post_office_room", 1), "a saved placement also closes the resident handoff")
	check(Week.pick(counter, "G07", "food_truck", 2), "the next day is independent")
	for field: String in ["source", "owner", "donation_policy", "container_parent_id", "is_story_locked", "private_letter"]:
		var changed := w.duplicate(true)
		changed.bag.C11[field] = SENTINEL
		check(not Week.allowed(changed, "C11") and not Week.valid(changed, 1), "reject altered " + field)
	for field: String in ["seen", "offered", "ledger", "books", "copies", "drafts", "bag", "done", "edits"]:
		var wrong := w.duplicate(true)
		wrong[field][1] = null
		check(not Week.valid(wrong, 1), "non-string key in " + field)
	for patch: Dictionary in [
		{"bag": {"C11": null}}, {"offered": {"G01": []}}, {"offered": {"G01": "market"}},
		{"seen": {"shelf": {"day": 3, "book": "future"}}}, {"seen": {"N31": true, "N32": true}}, {"seen": {"counter_3": true}},
		{"books": {"food": {"mark": 2.5}}}, {"books": {"records": {"played_ids": [null]}}},
		{"copies": {"C11": SENTINEL}}, {"drafts": {"P01": []}}, {"packed": ["C11", "C11"]},
		{"ledger": {"1": []}}, {"note": {}}, {"post_note": true}, {"reply": {"zh": ["fake"]}}
	]:
		var wrong := w.duplicate(true)
		wrong.merge(patch, true)
		check(not Week.valid(wrong, 1), "bad field " + str(patch.keys()[0]))

func _bad_receipts(w: Dictionary, day: int) -> void:
	var k := str(day)
	var first: String = Week.groups(day)[0]
	for field: String in ["batch_id", "recipient_id", "note_id", "gift_policy", "rights_id", "shape_state", "protection_state", "container_parent_id", "dimensions", "physical_height", "slot", "returned"]:
		var altered := w.duplicate(true)
		altered.ledger[k].items[0][field] = SENTINEL
		check(not Week.valid(altered, day), "wrong " + field + " on batch " + k)
	var damaged:=w.duplicate(true)
	damaged.ledger[k].items[0].dimensions[0]=SENTINEL
	check(not Week.valid(damaged,day),"wrong measure on batch "+k)
	damaged=w.duplicate(true)
	damaged.ledger[k].sent_at=SENTINEL
	check(not Week.valid(damaged,day),"invalid dispatch day "+k)
	var missing := w.duplicate(true)
	missing.ledger[k].via.erase(first)
	check(not Week.valid(missing, day), "missing handoff " + k)
	var wrong := w.duplicate(true)
	wrong.ledger[k].via[first] = "Anne"
	check(not Week.valid(wrong, day), "wrong handoff " + k)
	var forged := w.duplicate(true)
	forged.ledger[k].art.C06 = SENTINEL
	check(not Week.valid(forged, day), "unauthorized art " + k)
	var doubled := w.duplicate(true)
	doubled.ledger[k].items[1] = doubled.ledger[k].items[0].duplicate(true)
	check(not Week.valid(doubled, day), "repeat ID " + k)
	if day == 3 and w.offered.has("G12"):
		var switched := w.duplicate(true)
		switched.ledger[k].via.G12 = "record_store" if w.offered.G12 == "bookstore" else "bookstore"
		check(not Week.valid(switched, day), "a legal but different G12 pickup point is still wrong")
	if not w.ledger[k].extra.is_empty():
		var swapped := w.duplicate(true)
		swapped.ledger[k].via[swapped.ledger[k].extra[0]] = "office"
		check(not Week.valid(swapped, day), "personal gift did not come from official mail")

func _morning(s: State, day: int, shared: bool) -> bool:
	if not check(s.state.day == day and not s.state.finished, "morning " + str(day)):
		return false
	if not check(Week.active(s.state) == shared, "right story edition"):
		return false
	if shared:
		check(not Week.unlocked(s.state), "no sharing before briefing")
		check(not s.commit_sharing(s.state.sharing_week.duplicate(true)), "cannot save a premature announcement")
		check(Week.pending(s.state) == (day <= 4), "one batch a day before the reply")
		check(s.state.sharing_week.ledger.size() == day - 1, "nothing sent ahead")
		if day < 5:
			check(not s.open_sharing_reply() and not s.available("solmere"), "no advance letter")
		if day == 1:
			var future: Dictionary = s.state.sharing_week.duplicate(true)
			future.drafts.P08 = Boxes.solution("P08")
			future.done.P08 = true
			check(not Week.valid(future, day), "no day-four puzzle already signed on day one")
		if day == 4:
			check(s.event("rae").after == ["maya_private", "visible"], "Rae follows Maya and Visible")
			check(not s.available("solmere"), "the reply does not precede the fourth parcel")
	else:
		check(not Week.pending(s.state) and not s.open_sharing_reply(), "classic journey does not need a manifest")
		check(s.event("solmere").day == 4 and s.event("rae").after == ["solmere"], "classic route stays intact")
	# Briefing is the only GUI boundary. Record it as the campaign host does,
	# after the personal opening and never by setting a whole day to done.
	if day == 1:
		for i in 5:
			if s.current_id() != "grandmother":
				break
			if not _step(s, 0):
				return false
		if not check(s.state.events.grandmother.done, "first letter before the handover"):
			return false
		s.state.evidence.notebook = s.event("grandmother").steps[3].gives.notebook
		s.state.flags.notebook_handover = true
	if not s.state.has("briefings"):
		s.state.briefings = {}
	s.state.briefings[str(day)] = true
	return check(s.save() and Week.unlocked(s.state) == shared, "briefing saved")

func _step(s: State, variant: int) -> bool:
	if s.token() == "war_letter:0":
		if not check(s.collect_mail("war_letter", ["war_letter", "cici_forward", "blank"]), "Irene's envelope"):
			return false
	var current := s.current_step()
	var token := s.token()
	if not check(not current.is_empty(), "reachable " + token):
		return false
	var answer := Smoke.solve(current, variant)
	if token == "returned_mayor:0":
		answer.return_disposition = "signed_return"
	if token == "old_quarrel:2" and answer.get("choice") == "edit":
		answer.extracted = true
	if token == "old_quarrel:5":
		answer.ink_text = State.QUARREL_INK
	if current.get("handoff_item", "") == "bone" and not check(s.give_bone(token, current.place), "hand over bone"):
		return false
	if token == "food_application:2" and not check(s.remember("food_application", "stash_recovered", true), "recovered bag"):
		return false
	if token == "somewhere:0":
		var case_data := State.Keepsakes.read(s)
		if not check(case_data.words.size() == 9 and s.needs_case(), "nine real words before farewell"):
			return false
		case_data.collected = true
		case_data.order = ["Sign", "Observe", "Make", "Eat", "Wander", "Hear", "Exchange", "Rest", "Exhale"]
		if not check(State.Keepsakes.write(s, case_data) and State.Keepsakes.unlock(s) and s.needs_last_page(), "case before final notebook page"):
			return false
		s.state.flags.farewell_page = true
	if token == "solmere:0" and Week.active(s.state):
		answer["reply_read"] = false
		check(not s.submit(token, answer, current.place).is_empty() and s.token()==token, "opening isn't reading")
		answer.reply_read = true
		answer["reply_page"] = s.state.sharing_week.reply.zh.size()-1
		answer["reply_put_back"] = true
	var result := s.submit(token, answer, current.place)
	visited.append(token)
	total_steps += 1
	return check(result.is_empty(), "submit " + token + " " + result)

func _batch(s: State, day: int, extras: bool) -> bool:
	var stamp := "batch " + str(day)
	var w: Dictionary = s.state.sharing_week.duplicate(true)
	check(not Week.seal(w, day) and not Week.receive(w, day), "empty " + stamp)
	check(not Week.pick(w, "grandmother", "workbench", day), "no private letter")
	if extras:
		for id: String in Week.groups(day):
			if id == "G06" and day == 4:
				continue
			var found := false
			for site: String in Week.TRAY:
				if id in Week.TRAY[site]:
					found = Week.pick(w, id, site, day)
					check(not Week.pick(w, id, site, day), "one handover for " + id)
					break
			check(found, "reachable donor " + id)
		if day == 1:
			check(Week.pick(w, "C07", "workbench", day), "acquire bookmark")
			check(Week.toggle(w, "C07") and Week.toggle(w, "C07") and Week.allowed(w, "C07"), "remove before sending")
			check(Week.toggle(w, "C07"), "pack again")
			w.note = SENTINEL
			w.post_note = true
			w.books.food = {"page": 4, "mark": 1, "large": true}
		if day == 2:
			check(Week.pick(w, "C01", "shore", day) and Week.toggle(w, "C01"), "shell in parcel")
			check(Week.pick(w, "C02", "shore", day), "stone retained in bag")
			check(not Week.pick(w, "C07", "workbench", day), "posted bookmark cannot be issued twice")
		if day == 4:
			w.drafts.P06b = Papers.solution("P06b")
			w.done.P06b = true
	if day == 4:
		check(not Week.pick(w, "G06", "record_store", 4) and "G06" not in Week.local_choices(w, "record_store", 4), "no second visit to Xanni")
		check(Week.credited(w).get("G06/disc_night") == 1 and not Week.credited(w).has("G06/disc_lamp"), "only three records arrived yesterday")
	w.seen["counter_" + str(day)] = true
	for id: String in Week.TASKS[day]:
		w.drafts[id] = Boxes.solution(id) if id in Boxes.BOXES else Papers.solution(id)
		check(Week.valid_pose(id, w.drafts[id], true), "real solver " + id)
		check(not Week.seal(w, day), "unsigned " + id)
		w.done[id] = true
	if not check(s.commit_sharing(w) and _reload(s, stamp + " before sealing"), stamp + " editable"):
		return false
	w = s.state.sharing_week.duplicate(true)
	var credits := Week.credited(w)
	var wrong_route := w.duplicate(true)
	wrong_route.offered[Week.groups(day)[0]] = "not-a-handoff"
	var untouched := wrong_route.duplicate(true)
	check(not Week.seal(wrong_route, day) and wrong_route == untouched, "forged pickup rejected before removing anything")
	if day==2:
		var revised:=w.duplicate(true)
		revised.joint_draft=SENTINEL
		check(not Week.valid(revised,day),"no private revision before consent")
		revised.erase("joint_draft")
		revised.edits.G10="May we send this?"
		check(not Week.valid(revised,day),"no consent before asking")
		revised.seen.N31=true
		revised.seen.N32=true
		var unsent:=revised.duplicate(true)
		unsent.edits.clear()
		unsent.joint_draft=7
		check(not Week.valid(unsent,day),"joint draft must be text")
		unsent.joint_draft="x".repeat(421)
		check(not Week.valid(unsent,day),"joint draft respects the card length")
		unsent.joint_draft=SENTINEL
		var scratch_slot:=_slot("joint-draft"+str(int(extras)))
		scratch_slot.state=s.state.duplicate(true)
		check(Week.valid(unsent,day) and scratch_slot.commit_sharing(unsent) and _reload(scratch_slot,"approved to draft, not approved to send"), "joint draft restored")
		unsent=scratch_slot.state.sharing_week.duplicate(true)
		check(Week.seal(unsent,day) and not unsent.has("joint_draft") and unsent.ledger["2"].edits.is_empty() and not JSON.stringify(unsent.ledger["2"]).contains(SENTINEL), "unconfirmed text never travels")
		unsent.joint_draft=SENTINEL
		check(not Week.valid(unsent,day),"no editing the sealed joint note")
		revised.joint_draft=SENTINEL
		if not check(Week.valid(revised,day) and Week.seal(revised,day) and Week.valid(revised,day), "agreed text signed"):return false
		check(not revised.has("joint_draft") and revised.ledger["2"].edits.G10=="May we send this?", "only the last approved wording is dispatched")
		var unsigned := revised.duplicate(true)
		unsigned.ledger["2"].edits.clear()
		check(not Week.valid(unsigned, day), "cannot remove the agreed wording from the receipt")
		revised.edits.G15="Never said this"
		check(not Week.valid(revised,day),"pencils are not consent to a rewrite")
	if not check(Week.seal(w, day), stamp + " seals"):
		return false
	if day == 4:
		var games: Array = w.ledger["4"].items.filter(func(piece: Dictionary): return piece.group == "G08")
		check(w.ledger["4"].items.size() == 19 and games.size() == 1 and games[0].instance_id == "G08/board_game/0", "only Arthur's boxed game in the last shipment")
	check(not Week.seal(w, day), "same batch cannot send twice")
	check(Week.credited(w) == credits and w.ledger[str(day)].delivered_at == 0, "sending is not receiving")
	if day in [3, 4]:
		var discs := {}
		for shipped in range(3, day + 1):
			var lot: Dictionary = w.ledger[str(shipped)]
			check(lot.via.G06 == ("record_store" if extras else "office"), "same original pickup both days")
			for item: Dictionary in lot.items:
				if item.group != "G06":
					continue
				check(not discs.has(item.item_id) and Week.batch_day("G06", item.item_id) == shipped and item.donor_id == "record_clerk", "one copy per sleeve")
				discs[item.item_id] = shipped
		check(discs.size() == day and discs.disc_wave == 3 and discs.disc_night == 3 and discs.disc_orange == 3 and discs.get("disc_lamp", 4) == 4, "P05 three sleeves, padded P08 takes the fourth")
		if day == 4:
			for parcel: Dictionary in w.ledger["4"].items:
				if parcel.item_id == "badge2":
					check(parcel.shape_state == "cased" and parcel.physical_height == Boxes.SHAPES.badge_case[2], "P08 second pin in its case")
				if parcel.group == "G17" and parcel.item_id == "novel":
					check(parcel.recipient_id == "reading_room" and parcel.rights_id == "local/novel" and parcel.physical_height == Boxes.SHAPES.reading_book[2], "Chenyuan's book, not a photograph")
	if extras and day == 1:
		check(not w.bag.has("C07") and w.ledger["1"].note == SENTINEL and w.note.is_empty(), "original removed only on successful seal")
	var counterfeit := w.duplicate(true)
	counterfeit.ledger[str(day)].items[0].donor_id = "forged"
	check(not s.commit_sharing(counterfeit), "forged donor rejected " + stamp)
	_bad_receipts(w, day)
	_fail_write(s, s.commit_sharing.bind(w), stamp)
	if not check(s.commit_sharing(w) and _reload(s, stamp + " before night"), "committed " + stamp):
		return false
	if not check(not Week.pending(s.state) and Week.credited(s.state.sharing_week) == credits, "sealed and not yet credited"):
		return false
	print("SEALED ", day, " ", w.ledger[str(day)].items.size(), " ", w.ledger[str(day)].extra)
	return true

# The first release included one extra line in Arthur's receipt. Exercise an
# unsent-to-recipient parcel as well as a completed game with stored chapters.
func _old_receipt(source: State, tag: String) -> void:
	var old := _slot("old-receipt-" + tag)
	old.state = source.state.duplicate(true)
	var chapters: Array = [old.state]
	for key: String in ["4", "5"]:
		if old.state.chapter_saves.has(key):
			chapters.append(old.state.chapter_saves[key])
	for chapter: Dictionary in chapters:
		var lot: Dictionary = chapter.sharing_week.ledger["4"]
		var piece := {"item_id":"cards","group":"G08","instance_id":"G08/cards/0","donor_id":"resident",
			"recipient_id":"activity","batch_id":"4","gift_policy":"in_trust","shape_state":"whole",
			"container_parent_id":"4/activity","protection_state":"wrapped","dimensions":[1,1],
			"physical_height":1,"rights_id":"local/cards","note_id":"G08","sent_at":4,"delivered_at":lot.delivered_at}
		lot.items.append(piece)
	check(not Week.valid(old.state.sharing_week, int(old.state.day)), "the old item cannot enter a new receipt")
	var damaged := old.state.duplicate(true)
	damaged.sharing_week.ledger["4"].items[-1].donor_id = "forged"
	Week.restore_receipt(damaged)
	check(not Week.valid(damaged.sharing_week, int(damaged.day)), "do not hide an invalid old donor")
	if not check(old.save(), "old receipt fixture " + tag):
		return
	var original := FileAccess.get_sha256(old.path)
	if not check(old.load_journey() and not old.recovered_backup, "load old receipt from the primary save " + tag):
		return
	check(FileAccess.get_sha256(old.path) == original, "reading an old receipt leaves the file intact")
	check(old.state.sharing_week == source.state.sharing_week, "keep every other stamp, draft and reply " + tag)
	for key: String in ["4", "5"]:
		if source.state.chapter_saves.has(key):
			check(old.chapter_available(int(key)) and old.state.chapter_saves[key].sharing_week == source.state.chapter_saves[key].sharing_week, "restored chapter " + key)
	check(old.save() and _reload(old, tag + " migrated"), "saving the migrated receipt is stable")

func _missing_deliveries(source: State, mode: String, extras: bool) -> void:
	# Work on an isolated copy of the actual day-five checkpoint. Never forge
	# an empty reply or bypass loading by writing the expected result into it.
	var label := mode + str(int(extras))
	var office := _slot(label)
	office.state = source.state.duplicate(true)
	var draft: Dictionary = office.state.sharing_week
	var original: Dictionary = draft.ledger.duplicate(true)
	for key: String in draft.ledger:
		var lot: Dictionary = draft.ledger[key]
		match mode:
			"unreceived":
				lot.delivered_at = 0
				for parcel: Dictionary in lot.items:
					parcel.delivered_at = 0
			"returned":
				lot.returned = true
			"items-returned":
				for parcel: Dictionary in lot.items:
					parcel.returned = true
			"partial":
				if key == "1":
					lot.delivered_at = 0
					for parcel: Dictionary in lot.items:
						parcel.delivered_at = 0
				if key == "4":
					for parcel: Dictionary in lot.items:
						if parcel.item_id == "gomoku":
							parcel.delivered_at = 0
						elif parcel.item_id == "fashion":
							parcel.returned = true
	if not check(Week.valid(draft, 5) and office.save() and _reload(office, label), "valid original stamps " + label):
		return
	var before: Dictionary = office.state.sharing_week.duplicate(true)
	var digest := FileAccess.get_sha256(office.path)
	if mode == "partial":
		check(not office.sharing_waiting() and not office.retry_sharing_delivery(), "partly arrived is not an empty queue")
		if not check(office.open_sharing_reply(), "can open a partial reply"):
			return
		var current: Dictionary = office.state.sharing_week
		check(current.ledger == before.ledger and current.reply == Reply.compose(before, Week.credited(before)), "no stamp changed on open")
		check("R09" in current.reply.parts and "R04" in current.reply.parts and "R01" not in current.reply.parts and "R02" not in current.reply.parts and "C07" not in current.reply.parts, "no mention of the missing first parcel")
		check("R06" not in current.reply.parts and "R05" not in current.reply.parts and "gomoku_drawing" not in current.reply.attachments and "outfit" not in current.reply.attachments, "unreceived or returned pieces stay out")
		check(not office.retry_sharing_delivery() and _reload(office, label + " frozen"), "cannot rewrite the partial reply")
		return
	check(office.sharing_waiting() and not office.open_sharing_reply(), "no auto-receipt " + label)
	check(office.state.sharing_week == before and before.reply.is_empty() and FileAccess.get_sha256(office.path) == digest, "waiting does not freeze or save a reply " + label)
	check(office.token() == "solmere:0" and not office.available("dog_gift"), "cannot advance while waiting " + label)
	_fail_write(office, office.retry_sharing_delivery, "re-handover " + label)
	if not check(office.retry_sharing_delivery() and _reload(office, label + " explicit re-handover"), "retry " + label):
		return
	check(office.state.sharing_week.ledger == original and office.state.sharing_week.reply.is_empty(), "same IDs, dates and physical goods " + label)
	check(not office.sharing_waiting() and not office.retry_sharing_delivery(), "no duplicate delivery " + label)
	check(office.open_sharing_reply() and _reload(office, label + " reply") and "R01" in office.state.sharing_week.reply.parts, "read only after retry " + label)

func _recovery(source: State) -> void:
	var isolated := _slot("invalid-route-backup")
	isolated.state = source.state.duplicate(true)
	if not check(isolated.save(), "clean receipt for backup"):
		return
	isolated.state.sharing_week.ledger["2"].via.G10 = "lookout"
	if not check(isolated.save(), "damaged primary fixture with sound backup"):
		return
	var loaded := _slot("invalid-route-backup")
	check(loaded.load_journey() and loaded.recovered_backup and loaded.state.sharing_week == source.state.sharing_week, "invalid pickup route recovers the intact backup")

class ReplyCounter extends Control:
	var busy := false
	var _window_close_deferred := false
	var notice := ""
	var closed := 0
	func _tr(_zh: String, en: String) -> String: return en
	func _show_save_problem(text: String, _diagnostic: String) -> void: notice = text
	func _clear_save_problem() -> void: notice = ""
	func _close_window_after_save() -> void: closed += 1

func _retry_at_counter(s: State) -> bool:
	var counter := ReplyCounter.new()
	var campaign = load("res://scripts/campaign/five_day_campaign.gd").new()
	campaign.host = counter
	campaign.journey = s
	campaign.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(counter)
	counter.add_child(campaign)
	var primary := s.path
	var intact := FileAccess.get_sha256(primary)
	var before := s.state.duplicate(true)
	s.path = primary.path_join("not-a-directory/reply.json")
	counter._window_close_deferred = true
	await campaign._open_paper(s.current_step())
	s.path = primary
	check(not counter.busy and not counter.notice.is_empty() and not counter._window_close_deferred and counter.closed == 0, "show the failure and let the player retry before closing")
	check(before == s.state and not intact.is_empty() and FileAccess.get_sha256(primary) == intact, "failed reply stays sealed, with the pickup intact")
	counter._window_close_deferred = true
	await campaign._open_paper(s.current_step())
	await process_frame
	check(not counter.busy and counter.notice.is_empty() and counter.closed == 1, "clear failure and honor a close request once after verified retry")
	counter.free()
	return not s.state.sharing_week.reply.is_empty()

func _reply(s: State, extras: bool) -> bool:
	if not check(s.token() == "solmere:0" and not s.available("dog_gift"), "open reply before Star South"):
		return false
	for mode: String in ["unreceived", "returned", "partial"]:
		_missing_deliveries(s, mode, extras)
	# A separately posted personal note is credited even if all physical items
	# were returned. Test item-only returns on the no-note journey.
	if not extras:
		_missing_deliveries(s, "items-returned", false)
		_recovery(s)
	var early := _slot("no-proof" + str(int(extras)))
	early.state = s.state.duplicate(true)
	var step := early.current_step()
	check(not early.submit(early.token(), Smoke.solve(step), step.place).is_empty(), "cannot file a reply that was never opened")
	_fail_write(s, s.open_sharing_reply, "opening the reply")
	if not check(await _retry_at_counter(s), "compose only on day five"):
		return false
	var w: Dictionary = s.state.sharing_week.duplicate(true)
	var snapshot: Dictionary = w.reply
	var credits := Week.credited(w)
	check(snapshot == Reply.compose(w, credits), "reply uses actual received goods")
	for disc: String in ["disc_wave", "disc_night", "disc_orange", "disc_lamp"]:
		check(credits.get("G06/" + disc) == 1, "credit one delivered sleeve " + disc)
	check(snapshot.zh.size() == snapshot.en.size() and snapshot.zh.size() > 1, "bilingual leaves")
	check(not JSON.stringify(snapshot).contains(SENTINEL), "free text not echoed")
	for id in ["R01", "R02", "R09", "R08", "R14", "R04", "R05", "R18"]:
		check(id in snapshot.parts, "expected letter section " + id)
	check(("C07" in snapshot.parts) == extras and ("R21" in snapshot.parts) == extras, "only real extras")
	check(("return_card" in snapshot.attachments) == extras and not credits.has("C02"), "unpacked stone not credited")
	var removed := w.duplicate(true)
	removed.ledger["1"].returned = true
	var fewer := Reply.compose(removed, Week.credited(removed))
	check("R01" not in fewer.parts and "R02" not in fewer.parts and "C07" not in fewer.parts, "returned package not credited")
	if not _reload(s, "reply"):
		return false
	check(s.current_step().letter_pages == snapshot.zh and s.current_step().letter_pages_en == snapshot.en, "actual letter manuscript on disk")
	var digest := FileAccess.get_sha256(s.path)
	check(s.open_sharing_reply() and s.state.sharing_week.reply == snapshot and FileAccess.get_sha256(s.path) == digest, "rereading is idempotent")
	if extras:
		var late: Dictionary = s.state.sharing_week.duplicate(true)
		check(not Week.seal(late,5), "no empty packet on day five")
		check(Week.toggle(late,"C02") and Week.seal(late,5), "place kept stone in tomorrow's packet")
		check(not Week.receive(late,5) and not Week.seal(late,5), "no same-day or double delivery")
		check(Week.credited(late)==credits and late.ledger["5"].delivered_at==0, "no false credit")
		_fail_write(s, s.commit_sharing.bind(late), "late dispatch")
		if not check(s.commit_sharing(late) and _reload(s, "waiting on the counter"), "late packet saved"):
			return false
		check(s.state.sharing_week.reply==snapshot and not s.state.sharing_week.bag.has("C02"), "late gift cannot rewrite the letter")
	check(await s.file_sharing_reply(self) and s.state.sharing_week.reply == snapshot, "opening a saved reply cannot rewrite it")
	if not _step(s, 0) or not check(s.token() == "solmere:6", "no four extra referrals"):
		return false
	if not _step(s, 0) or not check(s.token() == "dog_gift:0", "noticeboard unlocks dog gift"):
		return false
	print("REPLY ", snapshot.parts, " ", snapshot.zh.size(), " leaves ", snapshot.attachments)
	return true

func _chapters(s: State, shared: bool) -> bool:
	var letter := s.event("solmere").duplicate(true)
	var old: Dictionary = s.state.chapter_saves["3"].duplicate(true)
	var current: Dictionary = s.state.get("sharing_week", {}).duplicate(true)
	s.state.chapter_saves["3"].day = 2
	check(not s.select_chapter(3), "slot label cannot masquerade as another day")
	s.state.chapter_saves["3"] = old.duplicate(true)
	if shared:
		s.state.chapter_saves["3"].sharing_week.ledger.erase("1")
		check(not s.select_chapter(3), "missing earlier shipment rejected")
		s.state.chapter_saves["3"] = old.duplicate(true)
		s.state.chapter_saves["3"].sharing_week.ledger["1"].via.G01 = "lookout"
		check(not s.chapter_available(3) and not s.select_chapter(3), "wrong source cannot replace a chapter")
		s.state.chapter_saves["3"] = old.duplicate(true)
		s.state.chapter_saves["3"].erase("sharing_week")
		check(not s.chapter_available(3), "a classic snapshot cannot replace a sharing chapter")
		s.state.chapter_saves["3"] = old
	else:
		# A valid sharing slot from another journey cannot replace a classic one.
		var foreign := _slot("no-extras")
		if not check(foreign.load_journey() and not foreign.recovered_backup and foreign.chapter_available(3), "read genuine foreign slot"):
			return false
		s.state.chapter_saves["3"] = foreign.state.chapter_saves["3"].duplicate(true)
		check(not s.select_chapter(3), "a sharing snapshot cannot replace a classic chapter")
		s.state.chapter_saves["3"] = old
	if not check(s.select_chapter(3) and _reload(s, "chapter 3"), "reenter chapter 3"):
		return false
	if shared:
		check(s.state.sharing_week.ledger.size() == 3 and s.state.sharing_week.reply.is_empty(), "future letter invisible in earlier chapter")
	if not check(s.select_chapter(5) and _reload(s, "chapter 5"), "resume chapter 5"):
		return false
	check(s.state.get("sharing_week", {}) == current and s.event("solmere") == letter, "chapter round trip preserves edition and reply")
	return true

func _journey(tag: String, shared: bool, extras: bool) -> void:
	var s := _slot(tag)
	visited.clear()
	if shared:
		if not check(s.new_journey(), "fresh slot " + tag):
			return
	else:
		s.state = s._first_morning()
		if not check(s.save(), "save v1 prior to Sharing Week"):
			return
	if not _reload(s, tag + " opening"):
		return
	for day in range(1, 6):
		if not _morning(s, day, shared):
			return
		if day == 5 and shared and not await _reply(s, extras):
			return
		while not s.day_complete() and visited.size() < 165:
			if not _step(s, int(extras)):
				return
		if not check(s.day_complete(), "complete day " + str(day)):
			return
		if day == 5:
			break
		for i in s.catalog.nights[day - 1].objects.size():
			if not check(s.inspect_attic(i), "inspect night object"):
				return
		if shared:
			check(not s.sleep() and s.state.day == day, "cannot sleep before shipment")
			if not _batch(s, day, extras):
				return
			if day == 4 and not extras:
				_old_receipt(s, "sent")
			_fail_write(s, s.sleep, "night " + str(day))
		if not check(s.sleep() and _reload(s, tag + " night " + str(day)), "overnight"):
			return
		if shared:
			var w: Dictionary = s.state.sharing_week
			var batch: Dictionary = w.ledger[str(day)]
			check(batch.delivered_at == day and not Week.receive(w, day), "one delivery on night " + str(day))
			for line: Dictionary in batch.items:
				check(line.delivered_at == day and line.batch_id == str(day), "stamped " + str(line.instance_id))
	check(s.state.finished and not s.sleep(), "five days only")
	check(("solmere:1" in visited) == (not shared), "no change to classic referrals")
	check(visited.count("solmere:0") == 1 and visited.count("solmere:6") == 1, "one letter, one notice")
	if not _chapters(s, shared):
		return
	if shared:
		_old_receipt(s, tag)
	completed.append(tag)
	print("SHARING_ROUTE ", tag, " steps=", visited.size(), " day=", s.state.day)

# The detached controller has no window or resident nodes. Exercise its real
# one-at-a-time loader, sharing between days, and release on returning to title.
func _desk_prints() -> void:
	var campaign = load("res://scripts/campaign/five_day_campaign.gd").new()
	var art = preload("res://scripts/sharing/art.gd")
	var sheets := ["tray","sent_tray"]
	var retained := {}
	for day in range(1, 6):
		campaign.journey.state = {"day":day, "sharing_week":Week.fresh()}
		var before: Dictionary = campaign.journey.state.duplicate(true)
		campaign.prepare_desk(day)
		var deadline := Time.get_ticks_msec() + 20000
		while (not campaign._desk_queue.is_empty() or not campaign._desk_request.is_empty()) and Time.get_ticks_msec() < deadline:
			campaign._warm_mail()
			await process_frame
		check(campaign._desk_queue.is_empty() and campaign._desk_request.is_empty(), "completed mail queue")
		var today: Array[String] = art.desk_prints(day)
		for key: String in sheets + art.DAILY_PRINTS[day]:
			var picture := art.texture(key) as AtlasTexture
			var path := picture.atlas.resource_path
			check(campaign._desk_papers.get(path) == picture.atlas, "same texture for "+key)
			if key in sheets:
				check(retained.get(key,picture.atlas) == picture.atlas, "no reload at dawn "+key)
				retained[key] = picture.atlas
		for path: String in campaign._desk_papers:
			if path.contains("/sharing_0102/"):
				check(path in today, "yesterday's artwork released "+path)
		check(campaign.journey.state == before, "no artwork queue writes to the player's inventory")
	campaign.journey.state = {}
	campaign.prepare_desk(5)
	for path: String in campaign._desk_papers.keys() + campaign._desk_queue:
		check(not path.contains("/sharing_0102/"), "same-day old journey has no sharing stock")
	campaign.prepare_desk(0)
	check(campaign._desk_papers.is_empty() and campaign._desk_queue.is_empty(), "title releases the day's stock")
	campaign.free()

func _check_catalogs() -> void:
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(State.CATALOG))
	var legacy := State.new()
	var active := State.new()
	active.state = {"sharing_week": Week.fresh()}
	check(active.event("solmere").day == 5 and active.event("dog_gift").after == ["solmere"], "new route in a private catalog")
	active.event("solmere").steps[0].letter_pages.append(SENTINEL)
	active.event("rae").after.clear()
	active.mail_details.radio.turn.zh = SENTINEL
	check(legacy.catalog == original and State.new().catalog == original, "editing a route cannot reach the previous or next journey")
	active.state = {}
	check(active.catalog == original, "returning to a classic route restores the original story")

func _run() -> void:
	_check_catalogs()
	_sources()
	await _desk_prints()
	await _journey("no-extras", true, false)
	await _journey("historic", false, false)
	await _journey("with-extras", true, true)
	check(completed == ["no-extras", "historic", "with-extras"], "all three full five-day loops")
	# The same live State object must switch the catalogue in both directions.
	var s := _slot("historic")
	if check(s.load_journey(), "historic re-open"):
		var original := s.event("solmere").duplicate(true)
		s.path = scratch.path_join("with-extras.json")
		check(s.load_journey() and s.event("solmere").day == 5 and not s.event("solmere").steps[0].letter_pages.is_empty(), "switch to sharing save")
		s.path = scratch.path_join("historic.json")
		check(s.load_journey() and s.event("solmere") == original and s.event("rae").after == ["solmere"], "switch back restores original letter")
	print("SHARING_FLOW checks=", checks, " failures=", errors.size(), " steps=", total_steps, " scratch=", scratch)
	quit(0 if errors.is_empty() else 1)
