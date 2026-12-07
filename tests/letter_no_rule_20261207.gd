extends "res://tests/five_day_playthrough.gd"
var count:=0
func run()->void:
 root.unfocusable=true;root.position=Vector2i(-15000,-15000);root.size=Vector2i(1600,900)
 root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
 var prefix:="user://qa/line/%s/"%Time.get_ticks_usec()
 host.core.save_path=prefix+"legacy.json";host.campaign.journey.path=prefix+"journey.json";host.preferences.path=prefix+"preferences.json"
 host.preferences.values.language="en" if "--english" in OS.get_cmdline_user_args() else "zh"
 host.core.new_game();host.campaign.journey.new_journey();host._post_office_room(0)
 for job in [["mayor",0],["portfolio",0]]:
  var hand=preload("res://scripts/campaign/letter_handling.gd").new()
  host.add_child(hand);hand.position=Vector2(160,250);hand.size=Vector2(1280,560)
  hand.configure(job[0],job[1],host._tr("展开信纸","Unfold the letter"),host._tr,host.sound)
  hand.handled.connect(func():count+=1)
  hand.from_piece.grab_focus();await settle(.15)
  verify(hand.from_piece.get_theme_stylebox("focus") is StyleBoxEmpty,"paper focus has no overhanging line")
  verify(hand.find_children("*","Line2D",true,false).is_empty(),"no permanent printed crease overlay")
  await shot("focused-paper-"+job[0])
  await key(KEY_ENTER);await settle(.1)
  verify(hand.held and root.gui_get_focus_owner()==hand.to_piece,"keyboard grasps paper and focuses receiving edge")
  await key(KEY_ENTER);await settle(.6)
  verify(count==1,"keyboard completes one paper action")
  hand.queue_free();await process_frame;count=0
 print("LETTER_NO_RULE ",checks," ",errors)
 FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":errors}))
 if errors.is_empty():
  root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
 else:
  quit(1)
