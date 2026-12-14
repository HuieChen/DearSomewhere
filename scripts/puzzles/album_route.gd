extends RefCounted
const SLEEVES:=[["bookshop","reading"],["post","interview"],["bookshop","interview"],["post","sorting"]]
const CORRECT:=2

static func valid(state:Dictionary)->bool:
    return state.get("read_back",false) and not state.get("reverse",false)

static func ready(state:Dictionary)->bool:
    return valid(state) and int(state.get("sleeve",-1))==CORRECT
