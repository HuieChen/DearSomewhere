extends "res://tests/five_day_playthrough.gd"
## Optional render holds at the bookshop (--qa-stall) and on the promenade (--qa-roll-stall).
var film
var draw_at:=0
var waits:=0
var samples:=0
var gap:=0
var worst_step:=0.0
var worst_alpha:=0.0
var previous_clock:=0.0
var previous_alpha:=0.0
var trace:=PackedStringArray()
var inject:="--qa-stall" in OS.get_cmdline_user_args()

func before_draw()->void:
	if film.phase!="memories" or film.index!=4:return
	draw_at=Time.get_ticks_usec()
	if samples==22 and inject:
		waits+=1
		OS.delay_msec(407)

func after_draw()->void:
	if film.phase!="memories" or film.index!=4:return
	var alpha:float=film.current.modulate.a
	var now:=Time.get_ticks_usec()
	gap=maxi(gap,now-draw_at)
	trace.append("%d,%d,%d,%.6f,%.6f,%d,%d"%[samples,draw_at,now,film.clock,alpha,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)])
	if samples>0 and samples<45:
		worst_step=maxf(worst_step,film.clock-previous_clock)
		worst_alpha=maxf(worst_alpha,absf(alpha-previous_alpha))
	previous_clock=film.clock
	previous_alpha=alpha
	samples+=1

func run()->void:
	if not OS.get_user_data_dir().contains("letter-office-qa"):
		push_error("Use an isolated letter-office-qa profile")
		quit(2)
		return
	var english:="--english" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.size=Vector2i(960,540) if english else Vector2i(1600,900)
	root.content_scale_size=Vector2i(1600,900)
	DirAccess.make_dir_recursive_absolute(evidence)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.core.save_path="user://qa/credits/legacy.json"
	host.preferences.path="user://qa/credits/prefs.json"
	host.preferences.values.language="en" if english else "zh"
	var j=host.campaign.journey
	j.path="user://qa/credits/campaign.json"
	if not verify(j.new_journey(),"isolated save"):quit(1);return
	j.state.intro_seen=true
	host._post_office_room(1)
	await settle(.7)
	j.state.day=5
	j.state.finished=true
	j.state.events.somewhere={"choices":{"0":{"recipient":"未来的自己","text":"PRIVATE_BODY_483"}}}
	if inject:Engine.time_scale=4
	host._close_last_shift()
	var until:=Time.get_ticks_msec()+120000
	while not is_instance_valid(film) and Time.get_ticks_msec()<until:
		await process_frame
		film=node("EndingReel")
	if not verify(is_instance_valid(film),"film is mounted"):quit(1);return
	RenderingServer.frame_pre_draw.connect(before_draw)
	RenderingServer.frame_post_draw.connect(after_draw)
	while film.index<3 and Time.get_ticks_msec()<until:await process_frame
	Engine.time_scale=1
	while samples<90 and Time.get_ticks_msec()<until:await process_frame
	RenderingServer.frame_pre_draw.disconnect(before_draw)
	RenderingServer.frame_post_draw.disconnect(after_draw)
	var csv:=FileAccess.open(evidence+"dissolve.csv",FileAccess.WRITE)
	if csv:
		csv.store_line("frame,pre_us,post_us,clock,opacity,draw_calls,texture_bytes")
		csv.store_line("\n".join(trace))
		csv.close()
	print("FILM_DISSOLVE injected=",inject," samples=",samples," max_draw_ms=",gap*.001," max_step_ms=",worst_step*1000," max_alpha=",worst_alpha)
	verify(samples>=90 and film.index==4 and film.current.get_meta("planned_texture"),"real shop image presented")
	verify(film.plan[3][1].ends_with("desk.webp") and film.plan[4][1].ends_with("shop.webp"),"target shot order")
	verify(waits==int(inject) and (not inject or gap>400000),"stall only when requested")
	verify(worst_step<.055 and worst_alpha<.074,"no camera or dissolve jump after the wait")
	verify(film.previous==null and film.current.modulate.a==1.0,"outgoing layer retires")
	await key(KEY_ESCAPE)
	var stopped:float=film.clock
	await settle(.22)
	verify(film.paused and stopped==film.clock,"pause holds all cues")
	await key(KEY_ESCAPE)
	await settle(.12)
	verify(not film.paused and film.clock>stopped,"resume")
	if "--qa-roll-stall" in OS.get_cmdline_user_args():await check_roll_recovery()
	await key(KEY_ESCAPE)
	await key(KEY_S)
	await wait_ready()
	await settle(.6)
	await wait_ready()
	verify(host.view=="title" and node("NewShift")!=null,"skip returns to title")
	print("FILM_PACING checks=%d failures=%d"%[checks,errors.size()])
	if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:quit(1)

# Count a missed draw in the scroll after the title separately from the
# earlier dissolve. Use real time before, during and after the 159 ms hold.
func check_roll_recovery()->void:
	var deadline:=Time.get_ticks_msec()+120000
	Engine.time_scale=6.0
	while film.flight.promenade<14.5 and Time.get_ticks_msec()<deadline:
		await process_frame
	Engine.time_scale=1
	var roll:=node("ClosingCredits")
	var actor:=node("AnneOnThePromenade")
	if not verify(film.phase=="credits" and roll!=null and actor!=null,"playing the real closing walk"):return
	while film.flight.promenade<16.02 and Time.get_ticks_msec()<deadline:
		await process_frame
	if not verify(absf(film.flight.promenade-16.02)<.08,"reach sixteen seconds with the roll visible"):return
	var speed:float=(roll.get_meta("roll_extent")+836.0)/20.0
	await RenderingServer.frame_pre_draw
	var start:=Time.get_ticks_usec()
	OS.delay_msec(159)
	await RenderingServer.frame_post_draw
	var draw:=Time.get_ticks_usec()-start
	var last:float=film.flight.promenade
	var y:float=roll.position.y
	var x:float=actor.foot.x
	var largest:=0.0
	var paper:=0.0
	var feet:=0.0
	for i in 15:
		await RenderingServer.frame_post_draw
		largest=maxf(largest,film.flight.promenade-last)
		paper=maxf(paper,y-roll.position.y)
		feet=maxf(feet,actor.foot.x-x)
		last=film.flight.promenade
		y=roll.position.y
		x=actor.foot.x
	print("ROLL_RESTORE held_ms=",draw*.001," max_step_ms=",largest*1000," ink_px=",paper," foot_px=",feet)
	verify(draw>=155000,"one simulated stall")
	verify(largest>0 and largest<.055,"flight stays on the scroll clock")
	verify(paper>0 and paper<speed*.055,"signatures do not jump after recovery")
	verify(feet>0 and feet<actor.max_speed*.055+.01,"Anne does not lurch on recovery")
