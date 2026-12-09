extends SceneTree
const Ink=preload("res://scripts/rebuild/character_handwriting.gd")
func _initialize():
 var count:=0
 for speaker:String in Ink.PROFILES:
  for english:bool in [false,true]:
   var old:=Ink.font_for(speaker,english)
   var original:=old.variation_embolden
   var face:=Ink.dialogue_font_for(speaker,english)
   assert(face.base_font==old.base_font)
   assert(face.variation_transform==old.variation_transform)
   assert(face.spacing_glyph==old.spacing_glyph)
   assert(face.variation_embolden>=original)
   assert(old.variation_embolden==original)
   assert(face==Ink.dialogue_font_for(speaker,english))
   var sample:="The letter arrived this morning. I will keep it safe." if english else "今天的信已经送到了。我会替你保管好，等你回来。"
   var p:=TextParagraph.new()
   p.width=790
   p.add_string(sample,face,int(Ink.profile(speaker)[1]))
   assert(p.get_size().y<150)
   count+=1
 for alias:String in Ink.ALIASES:
  for english:bool in [false,true]:
   assert(Ink.dialogue_font_for(alias,english)==Ink.dialogue_font_for(Ink.ALIASES[alias],english))
 print("DIALOGUE_INK_PASS profiles/locales=",count)
 quit()
