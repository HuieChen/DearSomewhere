extends Node
## A root-owned reaper survives recorder closure until its private worker joins.
## Only the main thread touches nodes; the worker owns its fresh WAV resource.
signal completed(result:Dictionary)
class Work extends RefCounted:
	var mutex:=Mutex.new()
	var cancelled:=false
	func cancel()->void:
		mutex.lock();cancelled=true;mutex.unlock()
	func is_cancelled()->bool:
		mutex.lock();var value:=cancelled;mutex.unlock();return value
	func run(path:String)->Dictionary:
		if is_cancelled():return {}
		var stream:=AudioStreamWAV.load_from_file(path)
		if stream==null or is_cancelled():return {}
		var gain:=0.0
		var envelope:=PackedVector2Array()
		var frames_per_bin:=maxi(1,roundi(stream.mix_rate*.04))
		if stream.format==AudioStreamWAV.FORMAT_16_BITS:
			# Keep the two peaks per 40 ms while finding the normalization
			# gain. Nothing is added to the WAV or to the user's notes.
			var bytes:=stream.data
			var stride:=4 if stream.stereo else 2
			var usable:=bytes.size()-bytes.size()%stride
			var window:=frames_per_bin*stride
			var peak:=0
			for first in range(0,usable,window):
				if is_cancelled():return {}
				var left:=0
				var right:=0
				var last:=mini(first+window,usable)
				if stream.stereo:
					for i in range(first,last,4):
						left=maxi(left,absi(bytes.decode_s16(i)))
						right=maxi(right,absi(bytes.decode_s16(i+2)))
				else:
					for i in range(first,last,2):left=maxi(left,absi(bytes.decode_s16(i)))
					right=left
				peak=maxi(peak,maxi(left,right))
				envelope.append(Vector2(left,right)/32768.0)
			gain=clampf(-6.0-linear_to_db(maxf(float(peak)/32768.0,.00001)),0.0,12.0)
		return {"stream":stream,"gain":gain,"envelope":envelope,"rate":float(stream.mix_rate)/frames_per_bin}
var work:=Work.new()
var thread:=Thread.new()
func start(path:String)->Error:
	return thread.start(work.run.bind(path),Thread.PRIORITY_LOW)
func cancel()->void:work.cancel()
func _process(_delta:float)->void:
	if not thread.is_started():queue_free();return
	if thread.is_alive():return
	var result:Dictionary=thread.wait_to_finish()
	if not work.is_cancelled():completed.emit(result)
	queue_free()
func _exit_tree()->void:
	work.cancel()
	if thread.is_started():thread.wait_to_finish()
