extends Node
## Develop only the small print when it is unfolded. Decode one original at
## a time off the render thread without evicting the street Anne is on.
signal developed(pictures: Array)
const Art := preload("res://scripts/rebuild/raw_art.gd")
const Streets := preload("res://scripts/rebuild/street_texture_cache.gd")
static var _album := {}
var _job := -1
var _token: String
var _cuts: Array[Image] = []
var _pictures: Array[Texture2D] = []

func begin(token: String, plate: Array) -> void:
    _token = token
    # Cut directly from the present street. Keep these large textures only
    # for the life of the open paper, never in the two-print notebook cache.
    var box: Rect2i = plate[1]
    var paintings := Streets.loaded_periods(plate[0])
    if paintings.size() == 4:
        for texture in paintings:
            if not texture or not Rect2i(Vector2i.ZERO, Vector2i(texture.get_size())).encloses(box): break
            var panel := AtlasTexture.new()
            panel.atlas = texture
            panel.region = Rect2(box)
            panel.filter_clip = true
            _pictures.append(panel)
        if _pictures.size() == 4:
            developed.emit(_pictures)
            queue_free()
            return
        _pictures.clear()
    if _album.has(token):
        developed.emit(_album[token])
        queue_free()
        return
    var paths := Streets.paths_for(plate[0])
    _job = WorkerThreadPool.add_task(_develop.bind(paths, box))

func _develop(paths: Array[String], box: Rect2i) -> void:
    for path in paths:
        var original := Art.read(path)
        if original == null or not Rect2i(Vector2i.ZERO, original.get_size()).encloses(box): return
        _cuts.append(original.get_region(box))

func _process(_delta: float) -> void:
    if _job != -1:
        if not WorkerThreadPool.is_task_completed(_job): return
        WorkerThreadPool.wait_for_task_completion(_job)
        _job = -1
    if _cuts.size() != 4:
        developed.emit([])
        queue_free()
        return
    _pictures.append(ImageTexture.create_from_image(_cuts[_pictures.size()]))
    if _pictures.size() == 4:
        if _album.size() >= 2: _album.erase(_album.keys()[0])
        _album[_token] = _pictures
        developed.emit(_pictures)
        queue_free()

func _exit_tree() -> void:
    if _job != -1: WorkerThreadPool.wait_for_task_completion(_job)
