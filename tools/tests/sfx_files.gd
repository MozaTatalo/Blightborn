extends SceneTree
func _init() -> void:
	var m = load("res://src/audio/sfx_manifest.gd")
	var ok := 0
	var bad := 0
	for id in m.FILES:
		for p in m.FILES[id]:
			var s = load(p)
			if s is AudioStream: ok += 1
			else: bad += 1; print("falhou ", p)
	print("ok ", ok, " falhas ", bad)
	quit()
