extends RefCounted
## Presentation only. Never change the catalogue or infer a mood from translated text.
## Offsets are local to the authored step. Keep cross-mail leads on the delivery path.
const ROUTES={
    "xanni:0":[[0,1,2,3,5,6,7,8,13,14,15,16,17,18],[9,10,11,12]],
    "war_letter:2":[[2,3,4,5,14,17,21],[7,8,9,26,27]],
    "radio:3":[[0,8],[7]],
}
# Local sound sources only. Leave the private exchange and Rae's recording alone.
const BEATS={
    "offer:1/0":["hopeful",""],
    "offer:1/2":["disappointed",""],
    "offer:1/1":["hopeful",""],
    "offer:1/4":["disappointed",""],
    "offer:1/10":["wry",""],
    "offer:1/14":["wry",""],
    "offer:1/art1":["hopeful",""],
    "offer:1/art3":["warm","paper_slide.wav"],
    "returned_mayor:1/1":["question","puppy_bark_cc0.wav"],
    "c09_0392":["surprised",""],
    "c09_0398":["playful",""],
    "c13_0181":["thoughtful",""],
    "c13_0197":["reserved",""],
    "c13_0202":["warm",""],
    "c13_0208":["wry","chess_stone.wav"],
    "c24_0049":["surprised",""],
    "rae:2/4":["hesitant",""],
    "radio:3/8":["relieved",""],
    "c25_0235":["thoughtful",""],
    "performance:0/0":["warm",""]
}

static func prepare(step:Dictionary,token:String)->void:
    var path:Array=ROUTES.get(token,[])
    var turns:Array=step.turns
    # If the manuscript changes, keep its original grouping until reviewed.
    if not path.is_empty() and turns.size()!=int({"xanni:0":20,"war_letter:2":28,"radio:3":15}[token]):
        return
    for index in turns.size():
        var turn:Dictionary=turns[index]
        turn.line_id=turn.get("source_id",token+"/"+str(index))
        if path.is_empty():continue
        turn.round_line=index in path[0]
        turn.asked_line=index in path[1]
    if token=="war_letter:2":
        step.optional_question=["您和艾琳是怎么认识的？","How did you meet Irene?"]
    if not path.is_empty():
        var ordered:Array=[]
        for i:int in path[0]+path[1]:
            ordered.append(turns[i])
        # The story catalogue retains the complete original turns.
        step.turns=ordered

static func beat(line_id:String)->Array:
    return BEATS.get(line_id,["neutral",""])
