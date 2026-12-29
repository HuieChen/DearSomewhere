@tool
extends EditorPlugin

# Godot 4.7 queues every thumbnail in tree-only mode before restoring the
# saved dock layout. Use the dock's own split action while its tree is empty.
# This changes neither the importers nor the game's texture quality.
func _enter_tree() -> void:
    if DisplayServer.get_name() == "headless":
        return
    var files := EditorInterface.get_resource_filesystem()
    if not files.is_scanning() or files.get_filesystem().get_subdir_count() != 0:
        return
    var dock := EditorInterface.get_file_system_dock()
    for node in dock.find_children("*", "Button", true, false):
        var button := node as Button
        if button.tooltip_text != "Change Split Mode":
            continue
        if button.icon != null and button.icon == button.get_theme_icon(&"Panels1", &"EditorIcons"):
            button.pressed.emit()
        return
