extends RefCounted

const RATE := 22050
var clips: Array[Dictionary] = []
var muted := [false, false, false, false]
var gains := [1.0, 1.0, 1.0, 1.0]
var prompt := "像素 · 随声音变化"
var seed_value := 23817
var cache: Dictionary = {}
var error := ""
var hosted_role := ""
var recording_directory := "user://recordings"
var project_path := "user://projects/current.json"
# Only the local, unfinished mix owns this label. Never store image data here.
var sleeve_draft: Dictionary = {}
# A failed local read must not turn into a writable empty tape on the next autosave.
var local_read_failed := false

func length() -> float:
	var result := 0.0
	for clip in clips:
		# A rhythm can end with rests. Keep them in the render without
		# stretching the sound, inventing a recording, or changing the fade.
		var span := float(clip.length)
		if clip.has("beat_span") and valid_number(clip.beat_span):
			span = maxf(span, clampf(float(clip.beat_span), 0.0, 4.0))
		result = maxf(result, float(clip.start) + span)
	return minf(result, 60.0)

func add_sample(item: Dictionary, track: int, at: float) -> int:
	if not is_finite(at): return -1
	at = clampf(at, 0.0, 60.0)
	var duration := minf(float(item.duration), 60.0 - at)
	if duration <= 0:
		return -1
	clips.append({"sample_id": item.id, "name": item.name, "sound_kind":str(item.get("sound_kind","pulse")), "mv_seed":int(item.get("mv_seed",seed_value)), "mv_events":item.get("mv_events",[]).duplicate(true), "track": clampi(track, 0, 3), "start": at,
		"source_start": 0.0, "source_end": float(item.duration), "volume": 1.0, "speed": 1.0,
		"loop": false, "fade_in": 0.0, "fade_out": 0.0, "length": duration})
	return clips.size() - 1

func split(index: int, at: float) -> bool:
	if index < 0 or index >= clips.size():
		return false
	var clip := clips[index]
	var offset := at - float(clip.start)
	if offset <= 0.01 or offset >= float(clip.length) - 0.01:
		return false
	var other := clip.duplicate(true)
	other.start = at
	if clip.has("beat_span") and valid_number(clip.beat_span):
		other.beat_span = float(clip.beat_span) - offset
		clip.erase("beat_span")
	other.length = float(clip.length) - offset
	# Phase is independent of trim bounds so splitting a loop remains seamless.
	other.phase = float(clip.get("phase", 0.0)) + offset * float(clip.speed)
	clip.length = offset
	clip.fade_out = 0.0
	other.fade_in = 0.0
	clips.insert(index + 1, other)
	return true

func duplicate_clip(index: int) -> int:
	if index < 0 or index >= clips.size():
		return -1
	var clip := clips[index].duplicate(true)
	clip.start = minf(60.0 - float(clip.length), float(clip.start) + float(clip.length))
	clips.append(clip)
	return clips.size() - 1

func remove_range(begin: float, end: float, track: int) -> void:
	if not is_finite(begin) or not is_finite(end) or end <= begin: return
	begin = clampf(begin, 0, 60)
	end = clampf(end, 0, 60)
	var result: Array[Dictionary] = []
	for clip in clips:
		var finish := float(clip.start) + float(clip.length)
		if int(clip.track) != track or finish <= begin or float(clip.start) >= end:
			result.append(clip)
			continue
		if float(clip.start) < begin:
			var left := clip.duplicate(true)
			left.length = begin - float(clip.start)
			left.erase("beat_span")
			left.fade_out = 0.0
			result.append(left)
		if finish > end:
			var right := clip.duplicate(true)
			right.start = end
			if clip.has("beat_span") and valid_number(clip.beat_span):
				right.beat_span = float(clip.beat_span) - (end - float(clip.start))
			right.length = finish - end
			right.phase = float(clip.get("phase", 0.0)) + (end - float(clip.start)) * float(clip.speed)
			right.fade_in = 0.0
			result.append(right)
	clips = result

func keep_range(begin: float, end: float, track: int) -> void:
	if not is_finite(begin) or not is_finite(end) or end <= begin: return
	remove_range(end, 60.0, track)
	remove_range(0.0, begin, track)

func load_pcm(sample_id: String) -> Dictionary:
	if cache.has(sample_id):
		return cache[sample_id]
	var wav: AudioStreamWAV
	if sample_id in ["shop_wind","shop_water","shop_fire"]:
		wav = load("res://art/town_sound_cc0/"+sample_id.trim_prefix("shop_")+".wav")
	elif sample_id.begins_with("field_") and sample_id == sample_id.get_file():
		var path := recording_directory.path_join(sample_id.trim_prefix("field_"))
		if FileAccess.file_exists(path):
			wav = AudioStreamWAV.load_from_file(path)
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		error = "无法读取录音 PCM。"
		return {}
	var bytes := wav.data
	var channels := 2 if wav.stereo else 1
	var pcm := PackedFloat32Array()
	pcm.resize(bytes.size() / (2 * channels))
	for i in pcm.size():
		var sample_value := float(bytes.decode_s16(i * 2 * channels)) / 32768.0
		if channels == 2: sample_value = (sample_value + float(bytes.decode_s16(i * 4 + 2)) / 32768.0) * 0.5
		pcm[i] = sample_value
	cache[sample_id] = {"pcm": pcm, "rate": wav.mix_rate}
	return cache[sample_id]

func mix() -> AudioStreamWAV:
	error = ""
	var seconds := length()
	if seconds <= 0:
		error = "时间轴还是空的。"
		return null
	var output := PackedFloat32Array()
	output.resize(ceili(seconds * RATE))
	for clip in clips:
		if muted[int(clip.track)]:
			continue
		var source := load_pcm(clip.sample_id)
		if source.is_empty():
			return null
		var pcm: PackedFloat32Array = source.pcm
		var rate := float(source.rate)
		var span := float(clip.source_end) - float(clip.source_start)
		if span <= 0:
			continue
		var begin := int(round(float(clip.start) * RATE))
		var count := mini(int(round(float(clip.length) * RATE)), output.size() - begin)
		for frame in count:
			var time := float(frame) / RATE
			var offset := time * float(clip.speed) + float(clip.get("phase", 0.0))
			if clip.loop:
				offset = fposmod(offset, span)
			elif offset >= span:
				break
			var position := (float(clip.source_start) + offset) * rate
			var left := int(position)
			if left < 0 or left >= pcm.size():
				continue
			var value := lerpf(pcm[left], pcm[mini(left + 1, pcm.size() - 1)], position - left)
			var envelope := 1.0
			if float(clip.fade_in) > 0:
				envelope *= minf(1.0, time / float(clip.fade_in))
			if float(clip.fade_out) > 0:
				envelope *= minf(1.0, (float(clip.length) - time) / float(clip.fade_out))
			output[begin + frame] += value * envelope * float(clip.volume) * float(gains[int(clip.track)])
	var bytes := PackedByteArray()
	bytes.resize(output.size() * 2)
	for i in output.size():
		bytes.encode_s16(i * 2, int(clampf(output[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func mix_async():
	# Mix an immutable snapshot off the main thread. UI edits made while mixing
	# become the next mix instead of racing the current PCM render.
	var snapshot = get_script().new()
	snapshot.clips = clips.duplicate(true)
	snapshot.muted = muted.duplicate()
	snapshot.gains = gains.duplicate()
	# Packed PCM arrays are copy-on-write, so this reuses decoded samples without
	# copying their buffers or allowing the worker to mutate the live cache.
	snapshot.cache = cache.duplicate(true)
	snapshot.recording_directory = recording_directory
	snapshot.project_path = project_path
	var worker := Thread.new()
	var start_error := worker.start(Callable(snapshot, "mix"))
	if start_error != OK:
		error = "无法启动后台混音：%s" % error_string(start_error)
		return null
	while worker.is_alive():
		await (Engine.get_main_loop() as SceneTree).process_frame
	var result = worker.wait_to_finish()
	error = snapshot.error
	return result

func save_project() -> bool:
	if not hosted_role.is_empty():
		var root=Engine.get_main_loop().root
		var state=root.get_node("GameState")
		if state.current_role!=hosted_role: return false
		state.artifacts.get_or_add("minigame_drafts",{})["sound_sampling"]={"version":1,"clips":clips.duplicate(true),"muted":muted.duplicate(),"gains":gains.duplicate(),"prompt":prompt,"seed":seed_value}
		return root.get_node("SaveManager").save_or_report("声音工程未能保存")
	if local_read_failed:
		return false
	error = ""
	DirAccess.make_dir_recursive_absolute(project_path.get_base_dir())
	if DirAccess.dir_exists_absolute(project_path + ".tmp"):
		error = "工程无法写入。"
		return false
	var file := FileAccess.open(project_path + ".tmp", FileAccess.WRITE)
	if file == null:
		error = "工程无法写入。"
		return false
	var project := {"version": 1, "clips": clips, "muted": muted, "gains": gains,
		"prompt": prompt, "seed": seed_value}
	if not clips.is_empty() and not sleeve_draft.is_empty():
		project.sleeve_draft = sleeve_draft
	file.store_string(JSON.stringify(project, "\t"))
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		error = "工程写入不完整。"
		return false
	result = DirAccess.rename_absolute(project_path + ".tmp", project_path)
	if result != OK:
		error = "工程保存失败。"
	return result == OK

func load_project() -> bool:
	var value: Dictionary
	if not hosted_role.is_empty():
		value=Engine.get_main_loop().root.get_node("GameState").artifacts.get("minigame_drafts",{}).get("sound_sampling",{}).duplicate(true)
		if value.is_empty(): return false
	else:
		error = ""
		local_read_failed = true
		if DirAccess.dir_exists_absolute(project_path):
			error = "无法读取声音工程。"
			return false
		var file := FileAccess.open(project_path, FileAccess.READ)
		if file == null:
			var missing := FileAccess.get_open_error() == ERR_FILE_NOT_FOUND
			var folder := project_path.get_base_dir()
			var blocked := not DirAccess.dir_exists_absolute(folder) and FileAccess.file_exists(folder)
			if missing and not blocked and not FileAccess.file_exists(project_path):
				local_read_failed = false
			else:
				error = "无法读取声音工程。"
			return false
		var size := file.get_length()
		var bytes := file.get_buffer(size)
		file.close()
		var parser := JSON.new()
		if bytes.is_empty() or bytes.size() != size or parser.parse(bytes.get_string_from_utf8()) != OK or not parser.data is Dictionary:
			error = "工程损坏，保留原文件。"
			return false
		value = parser.data
	if not value.get("clips") is Array or not value.get("muted") is Array or not value.get("gains") is Array:
		error = "工程结构无效。"
		return false
	if value.muted.size() != 4 or value.gains.size() != 4:
		error = "工程轨道数量无效。"
		return false
	for i in 4:
		if not value.muted[i] is bool or not valid_number(value.gains[i]) or float(value.gains[i]) < 0 or float(value.gains[i]) > 1.5:
			error = "工程轨道音量无效。"
			return false
	var restored: Array[Dictionary] = []
	for clip in value.clips:
		if not clip is Dictionary or not clip.has_all(["sample_id", "name", "track", "start", "source_start", "source_end", "volume", "speed", "loop", "fade_in", "fade_out", "length"]):
			error = "工程片段信息不完整。"
			return false
		for key in ["track", "start", "source_start", "source_end", "volume", "speed", "fade_in", "fade_out", "length"]:
			if not valid_number(clip[key]):
				error = "工程片段数值无效。"
				return false
		if not clip.sample_id is String or str(clip.sample_id).get_file() != clip.sample_id or not clip.loop is bool or not valid_number(clip.get("phase", 0)):
			error = "工程片段来源无效。"
			return false
		if float(clip.source_start) < 0 or float(clip.source_end) <= float(clip.source_start) or float(clip.volume) < 0 or float(clip.volume) > 2 or float(clip.fade_in) < 0 or float(clip.fade_out) < 0:
			error = "工程裁剪或音量无效。"
			return false
		if float(clip.start) < 0 or float(clip.length) <= 0 or float(clip.start) + float(clip.length) > 60.01 or int(clip.track) < 0 or int(clip.track) > 3 or float(clip.speed) < 0.5 or float(clip.speed) > 2:
			error = "工程片段超出范围。"
			return false
		restored.append(clip)
	# Old projects and invalid optional labels still open with their tape intact.
	sleeve_draft = {}
	var draft: Variant = value.get("sleeve_draft")
	if hosted_role.is_empty() and not restored.is_empty() and draft is Dictionary:
		if draft.get("title") is String and draft.get("artist") is String and draft.get("note") is String:
			sleeve_draft = draft
	clips = restored
	muted = value.muted
	gains = value.gains
	prompt = str(value.get("prompt", ""))
	seed_value = int(value.get("seed", 23817))
	if hosted_role.is_empty(): local_read_failed = false
	return true

static func valid_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
