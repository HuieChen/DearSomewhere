extends "res://tests/arthur_keepsake_27.gd"
# An old dial save still opens the conversation. The receiver is playable
# after signing, with no correct station, tune prompt, retry, or extra save.
func _day_state(day:int,complete:bool)->void:
    super._day_state(day,complete)
    host.campaign.journey.state.events.radio.work["3"]={"radio_dial":.24,"radio_tuned":true}
