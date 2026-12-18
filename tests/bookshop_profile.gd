extends SceneTree
const Library=preload("res://scripts/bookshop/profile.gd")
const Desk=preload("res://scripts/bookshop/desk.gd")
var total:=0
var failures:=0
func check(condition:bool,title:String)->void:
	total+=1
	if not condition:
		failures+=1
		push_error(title)

func _initialize()->void:run.call_deferred()
func run()->void:
	var path:="user://qa/bookshop-"+Library.uid()+".json"
	DirAccess.make_dir_recursive_absolute("user://qa")
	var lib:=Library.new(path)
	var other:=Library.new(path)
	var count:=0
	for id:String in Library.BOOKS:
		if Library.readable(id):count+=1
		else:check(not lib.loan(id,"Anne",true),"closed edition "+id)
	check(count==91 and Library.BOOKS.size()==178,"catalogue and editions")
	check(lib.loan("004","Anne",true) and lib.loan("004","",false),"translation-only loan and return")
	check(lib.loan("S03","Anne",true),"borrow")
	check(not other.loan("S02","Anne",true),"other window")
	check(not lib.loan("S03","Anne",true),"duplicate loan")
	check(lib.remember("S03",{"paragraph":1}),"save progress")
	check(lib.loan("S03","",false),"return")
	var saved:=Library.new(path)
	check(saved.data.anchors.S03.paragraph==1 and saved.data.loans.is_empty(),"retain anchor after return")
	var bad:=FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("interrupted")
	bad.close()
	var restored:=Library.new(path)
	check(restored.recovered and restored.data.anchors.S03.paragraph==1,"recover")
	check(restored.store("settings","pt",27),"save after recovery")
	check(not Library.new("user://qa/missing/blocked/invalid.json").loan("S03","Anne",true),"save failure")
	print("LIBRARY_CHECKS ",total," FAILURES ",failures)
	quit(1 if failures else 0)
