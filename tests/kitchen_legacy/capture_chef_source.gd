extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var folder=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
 if folder.is_empty():quit(2);return
 var art=preload("res://scripts/rebuild/authored_dialogue_art.gd")
 for key in ["chef_source.jpg","cast/chef_chibi.png"]:
  var texture=art.texture(key)
  var path=folder.path_join(key.replace("/","_").replace(".jpg",".png"))
  print(key," ",texture.get_size()," ",path)
  texture.get_image().save_png(path)
 quit()
