extends "res://tests/five_day_playthrough.gd"
const Sheet=preload("res://scripts/campaign/first_letter_sheet.gd")
func run()->void:
    root.unfocusable=true
    root.content_scale_size=Vector2i(1600,900)
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    DirAccess.make_dir_recursive_absolute(evidence)
    host=Host.new();host.allow_display_changes=false;root.add_child(host);host.size=Vector2(1600,900)
    var prefix:="user://qa/letter-legibility/"+str(Time.get_ticks_usec())+"/"
    host.core.save_path=prefix+"legacy.json";host.preferences.path=prefix+"preferences.json"
    var journey=host.campaign.journey;journey.path=prefix+"campaign.json"
    host.core.new_game();journey.new_journey()
    journey.state.selected="grandmother";journey.state.intro_seen=true
    journey.state.events.grandmother.step=3;journey.state.events.grandmother.collected=true
    host._post_office_room(0)
    for locale in ["zh","en"]:
        host.preferences.set_value("language",locale)
        for viewport_size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
            root.size=viewport_size
            host.campaign.open_current();await settle(.2)
            host.modal.answer.page=0;host.modal._build();await settle(.2)
            var pages:Array=journey.current_step().pages_en if locale=="en" else journey.current_step().pages
            for page_index in pages.size():
                if page_index>0:await click("PageNext")
                var document:RichTextLabel=node("CampaignDocument")
                var tag:="%s-%d-%d"%[locale,viewport_size.x,page_index]
                verify(document.get_parsed_text()==pages[page_index],"original text retained "+tag)
                verify(document.get_content_height()<=document.size.y,"all lines fit "+tag)
                verify(not document.text.contains("时侯"),"correct spelling of 时候 "+tag)
                var missing:=""
                for ch in document.text:
                    if ch.unicode_at(0)>0x3000 and not document.get_theme_font("normal_font").has_char(ch.unicode_at(0)):missing+=ch
                verify(missing.is_empty(),"Chinese glyph coverage "+tag+missing)
                var count:Control=node("LetterFolioCount")
                print("FOLIO ",tag," ",count.get_global_rect()," min=",count.get_minimum_size()," height=",document.get_content_height())
                verify(count.get_global_rect().end.y<=900,"folio stays in viewport "+tag)
                node("LoupeDock").grab_focus();await settle(.1)
                await shot("letter-"+tag)
            await key(KEY_ESCAPE)
            verify(host.modal==null,"Esc returns to the desk "+locale+str(viewport_size.x))
    print("LETTER_READABILITY checks=%d failures=%d"%[checks,errors.size()])
    FileAccess.open(evidence+"receipt.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"errors":errors}))
    host.sound.shutdown();host.queue_free();await process_frame;quit(0 if errors.is_empty() else 1)
