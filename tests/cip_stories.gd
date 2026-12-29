extends SceneTree
const Stories=preload("res://scripts/campaign/naonao_stories.gd")
class Journal:
    var state:={"day":2}
    var writable:=true
    func save()->bool:return writable
var failures:=[]
var checks:=0
func check(ok:bool,desc:String)->void:
    checks+=1
    if not ok:failures.append(desc)
func _initialize()->void:
    var j:=Journal.new()
    var rng:=RandomNumberGenerator.new()
    rng.seed=72
    var fixture:=[]
    for i in 100:
        fixture.append({"id":"J%03d"%(i+1),"source_url":"https://example.invalid/","locator":"fixture",
            "scene":["casual"],"enabled":true,"zh":"中"+str(i),"en":"E"+str(i),
            "rights_review":"approved","sensitivity_review":"approved","translation_review":"approved","humor_review":"approved"})
    check(Stories.eligible(Stories.RELEASED,"chess_stall").is_empty(),"no pending candidates in release")
    check(Stories.appropriate(j.state,"tarot_damage:0"),"ordinary lunch")
    for tag in ["old_quarrel:1","war_letter:2","maya_truth:0","rae:2","last_letter:1","somewhere:0","performance:1"]:
        check(not Stories.appropriate(j.state,tag),"no interruption "+tag)
    j.state.events={"war_letter":{"collected":true}}
    check(not Stories.appropriate(j.state,"visible:1"),"letter in bag")
    j.state.events.clear()
    for key in ["rights_review","humor_review","translation_review","sensitivity_review","source_url","locator","en","zh"]:
        var row:Dictionary=fixture[0].duplicate(true)
        row[key]=""
        check(Stories.eligible([row],"chess_stall").is_empty(),key)
    var seen:={"zh":[],"en":[]}
    for i in 100:
        for language:String in ["zh","en"]:
            var entry:=Stories.draw(j.state,fixture,language,"street",false,rng)
            if entry.is_empty():
                check(false,"early stop "+language)
                break
            check(entry.id not in seen[language],"no repeat before 100 "+language)
            check(entry.text.begins_with("中" if language=="zh" else "E"),"correct language")
            if i==37:
                var original:=j.state.duplicate(true)
                j.writable=false
                check(not Stories.claim(j,entry,language) and j.state==original,"transaction rollback")
                j.writable=true
            check(Stories.claim(j,entry,language),"save")
            seen[language].append(entry.id)
            if i%13==4:j.state=JSON.parse_string(JSON.stringify(j.state))
    for lang in seen:
        check(seen[lang].size()==100,"hundred distinct "+lang)
        check(Stories.draw(j.state,fixture,lang,"street",false,rng).is_empty(),"only repeat on request")
        var next:=Stories.draw(j.state,fixture,lang,"street",true,rng)
        check(not next.is_empty() and next.id!=seen[lang].back(),"fresh cycle")
    print("STORY ROTATION (fixtures only) ",checks," ",failures)
    quit(int(not failures.is_empty()))
