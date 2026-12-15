extends SceneTree

const SOURCE_JSONS: Array[String] = [
	"res://Levels/WorldExecuteMe/chart.json",
	"res://Levels/WorldExecuteMe/vocal_events.json",
	"res://Levels/WorldExecuteMe/mv_direction.json",
	"res://Levels/WorldExecuteMe/art_direction.json",
	"res://Levels/WorldExecuteMe/song_story.json",
	"res://Levels/WorldExecuteMe/mv_detail_glyphs.json",
	"res://Levels/WorldExecuteMe/lyric_cues.json",
]

var _done: bool = false

func _meshToArrayMesh(src: Mesh) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	var srcArrays: Array
	if src is PrimitiveMesh:
		srcArrays = (src as PrimitiveMesh).get_mesh_arrays()
	else:
		srcArrays = src.surface_get_arrays(0)
	var trimmed: Array = []
	trimmed.resize(Mesh.ARRAY_MAX)
	trimmed[Mesh.ARRAY_VERTEX] = srcArrays[Mesh.ARRAY_VERTEX]
	trimmed[Mesh.ARRAY_NORMAL] = srcArrays[Mesh.ARRAY_NORMAL]
	if srcArrays[Mesh.ARRAY_INDEX] != null:
		trimmed[Mesh.ARRAY_INDEX] = srcArrays[Mesh.ARRAY_INDEX]
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trimmed, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out

func _buildStudioLyricWords(storyDict: Dictionary) -> Array:
	var words: Array = []
	var skipLineIds: Array[int] = [185, 187, 189, 191, 193, 195]
	var lyricPath: String = "res://Levels/WorldExecuteMe/lyric_cues.json"
	if FileAccess.file_exists(lyricPath):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(lyricPath))
		if parsed is Dictionary:
			for itemRaw: Variant in (parsed as Dictionary).get("cues", []):
				var item: Dictionary = itemRaw as Dictionary
				if int(item.get("line_id", -1)) in skipLineIds:
					continue
				var sMs: int = int(round(float(item.get("start_seconds", 0.0)) * 1000.0))
				var eMs: int = maxi(sMs + 120, int(round(float(item.get("end_seconds", 0.0)) * 1000.0)))
				var wordText: String = str(item.get("text", "")).strip_edges()
				if not wordText.is_empty():
					words.append({"startMs": sMs, "endMs": eMs, "text": wordText})
	if not storyDict.is_empty():
		for cRaw: Variant in storyDict.get("countCues", []):
			var cc: Dictionary = cRaw as Dictionary
			var csMs: int = int(round(float(cc.get("start", 0.0)) * 1000.0))
			var ceMs: int = int(round(float(cc.get("end", 0.0)) * 1000.0))
			words.append({"startMs": csMs, "endMs": ceMs, "text": str(cc.get("text", ""))})
		words.append({"startMs": 161750, "endMs": 162720, "text": "EXECUTION!"})
	words.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["startMs"]) < int(b["startMs"]))
	return words

func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var t0: int = Time.get_ticks_msec()
	WEMRuntimeCache.bypassCache = true

	var sourceHashes: Dictionary = {}
	for path: String in SOURCE_JSONS:
		if not FileAccess.file_exists(path):
			push_error("Missing source JSON: " + path)
			quit(1)
			return true
		sourceHashes[path] = FileAccess.get_sha256(path)

	# 1. Instantiate live scene with cache bypassed to compute exact planSurface() & TextMeshes
	var packed: PackedScene = load("res://Levels/WorldExecuteMe/WorldExecuteMe.tscn") as PackedScene
	var inst: Node = packed.instantiate()
	root.add_child(inst)
	inst.call("ensureWorldFullyBuilt")

	# 2. Compact chart data
	var chartRaw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/chart.json")) as Dictionary
	var rawTurns: Array = chartRaw.get("turns_ms", [])
	var packedTurns: PackedInt32Array = PackedInt32Array()
	packedTurns.resize(rawTurns.size())
	for i: int in range(rawTurns.size()):
		packedTurns[i] = int(rawTurns[i])
	var compactChart: Dictionary = {
		"audio_path": str(chartRaw.get("audio_path", "Levels/WorldExecuteMe/audio.mp3")),
		"duration_ms": float(chartRaw.get("duration_ms", 212362.449)),
		"turns_ms": packedTurns,
	}

	# 3. Compact vocal envelope + studio metadata/onsets
	var vocalRaw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/vocal_events.json")) as Dictionary
	var envArr: Array = vocalRaw.get("envelope", [])
	var packedEnv: PackedFloat32Array = PackedFloat32Array()
	packedEnv.resize(envArr.size())
	for i: int in range(envArr.size()):
		packedEnv[i] = float((envArr[i] as Dictionary).get("strength", 0.0))
	var onsetList: Array[int] = []
	for evRaw: Variant in vocalRaw.get("events", []):
		var ev: Dictionary = evRaw as Dictionary
		if ev.has("time_ms"):
			onsetList.append(int(ev["time_ms"]))
	for candRaw: Variant in vocalRaw.get("acoustic_candidates", []):
		var cand: Dictionary = candRaw as Dictionary
		if float(cand.get("confidence", 0.0)) >= 0.45 and cand.has("time_ms"):
			onsetList.append(int(cand["time_ms"]))
	onsetList.sort()
	var dedupOnsets: PackedInt32Array = PackedInt32Array()
	for msVal: int in onsetList:
		if dedupOnsets.is_empty() or abs(msVal - dedupOnsets[dedupOnsets.size() - 1]) >= 18:
			dedupOnsets.append(msVal)
	var vocalStudio: Dictionary = {
		"duration_ms": int(vocalRaw.get("duration_ms", 212362)),
		"envelope_interval_ms": maxi(10, int(vocalRaw.get("envelope_interval_ms", 50))),
		"onsets_ms": dedupOnsets,
	}

	# 4. Direction, art direction, story, studio lyrics
	var mvDir: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/mv_direction.json")) as Dictionary
	var artDir: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/art_direction.json")) as Dictionary
	var storyDict: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/song_story.json")) as Dictionary
	var studioLyrics: Array = _buildStudioLyricWords(storyDict)

	# 5. Subset mv_detail_glyphs.json to characters actually used by mvDetails ("mv-63-code")
	var detailFontRaw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Levels/WorldExecuteMe/mv_detail_glyphs.json")) as Dictionary
	var allGlyphs: Dictionary = detailFontRaw.get("glyphs", {}) as Dictionary
	var allKerning: Dictionary = detailFontRaw.get("kerning", {}) as Dictionary
	var lastDetail: Dictionary = (mvDir["details"] as Array)[-1] as Dictionary
	var neededCaption: String = str(lastDetail.get("caption", "world.execute(me);")) + "world.execute(me);0123456789%"
	var subGlyphs: Dictionary = {}
	for ci: int in range(neededCaption.length()):
		var ch: String = neededCaption.substr(ci, 1)
		if allGlyphs.has(ch):
			subGlyphs[ch] = allGlyphs[ch]
	var subKerning: Dictionary = {}
	for pairKey: Variant in allKerning:
		var pk: String = str(pairKey)
		if pk.length() == 2 and subGlyphs.has(pk.substr(0, 1)) and subGlyphs.has(pk.substr(1, 1)):
			subKerning[pk] = allKerning[pairKey]
	var detailGlyphsSubset: Dictionary = {"glyphs": subGlyphs, "kerning": subKerning}

	# 6. PlanSurface cache from live LyricRoad
	var lr: Node = inst.get("mvGameplay") as Node
	var planData: Dictionary = lr.call("exportPlanSurfaceData") as Dictionary

	# Save runtime_data.res
	var dataRes: Resource = Resource.new()
	dataRes.set_meta("schema", WEMRuntimeCache.SCHEMA)
	dataRes.set_meta("source_hashes", sourceHashes)
	dataRes.set_meta("chart", compactChart)
	dataRes.set_meta("vocal_envelope", packedEnv)
	dataRes.set_meta("vocal_studio", vocalStudio)
	dataRes.set_meta("mv_direction", mvDir)
	dataRes.set_meta("art_direction", artDir)
	dataRes.set_meta("song_story", storyDict)
	dataRes.set_meta("detail_glyphs", detailGlyphsSubset)
	dataRes.set_meta("studio_lyric_words", studioLyrics)
	dataRes.set_meta("plan_surface", planData)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Levels/WorldExecuteMe/generated"))
	var err1: Error = ResourceSaver.save(dataRes, WEMRuntimeCache.DATA_PATH, ResourceSaver.FLAG_COMPRESS)
	if err1 != OK:
		push_error("Failed saving runtime_data.res: %d" % err1)
		quit(1)
		return true

	# 7. Bake milestone TextMeshes and AloneArchipelagoStage math equation TextMeshes into ArrayMeshes
	var bakedMilestones: Dictionary = {}
	var rawMilestoneCache: Dictionary = inst.get("milestoneTextSpecCache") as Dictionary
	for k: Variant in rawMilestoneCache:
		var spec: Dictionary = rawMilestoneCache[k] as Dictionary
		bakedMilestones[str(k)] = {
			"mesh": _meshToArrayMesh(spec["mesh"] as Mesh),
			"min": spec["min"],
			"max": spec["max"],
			"center": spec["center"],
			"width": spec["width"],
			"height": spec["height"],
		}

	var bakedAlone: Dictionary = {}
	var aloneNode: Node = lr.get("aloneStage") as Node
	if aloneNode != null:
		var rawAlone: Dictionary = aloneNode.get("bakedTextCapture") as Dictionary
		for ak: Variant in rawAlone:
			var aEntry: Dictionary = rawAlone[ak] as Dictionary
			bakedAlone[str(ak)] = {
				"mesh": _meshToArrayMesh(aEntry["mesh"] as Mesh),
				"aabb": aEntry["aabb"],
			}

	var textRes: Resource = Resource.new()
	textRes.set_meta("schema", WEMRuntimeCache.SCHEMA)
	textRes.set_meta("milestones", bakedMilestones)
	textRes.set_meta("alone_texts", bakedAlone)
	var err2: Error = ResourceSaver.save(textRes, WEMRuntimeCache.TEXT_MESH_PATH, ResourceSaver.FLAG_COMPRESS)
	if err2 != OK:
		push_error("Failed saving baked_text_meshes.res: %d" % err2)
		quit(1)
		return true

	var f1: FileAccess = FileAccess.open(WEMRuntimeCache.DATA_PATH, FileAccess.READ)
	var f2: FileAccess = FileAccess.open(WEMRuntimeCache.TEXT_MESH_PATH, FileAccess.READ)
	var sz1: int = f1.get_length() if f1 != null else -1
	var sz2: int = f2.get_length() if f2 != null else -1
	if f1 != null: f1.close()
	if f2 != null: f2.close()
	print("BAKE_RUNTIME_CACHE_OK ms=%d runtime_data_kb=%.1f baked_text_kb=%.1f milestones=%d alone_texts=%d turns=%d env=%d glyphs=%d" % [
		Time.get_ticks_msec() - t0,
		float(sz1) / 1024.0,
		float(sz2) / 1024.0,
		bakedMilestones.size(),
		bakedAlone.size(),
		packedTurns.size(),
		packedEnv.size(),
		subGlyphs.size(),
	])
	quit(0)
	return true
