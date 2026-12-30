extends RefCounted
## Starting point for tests of the private draft, long after the clasp.
## The continuous playthrough opens the suitcase and the journal by input.
static func ready_for_draft(j)->void:
    var order:=["Sign","Observe","Make","Eat","Wander","Hear","Exchange","Rest","Exhale"]
    j.state.heirloom={"words":order.duplicate(),"order":order,"collected":true,"open":true}
    j.state.flags.farewell_page=true
    j.state.flags.journal_clasp_released=true
    j.state.flags.notebook_seen=4095
    j.state.evidence.notebook=true
