extends "res://tests/outgoing_mail_input.gd"

# Exercise the old three-item gift before preparation and again before posting.
# The base route then sends it, checks save failure and resumes the loft letter.
func shot(label:String)->void:
    await super.shot(label)
    if label not in ["gift-legacy-three","dog_gift-ready"]:return
    var before:String=journey.token()
    var summary:String=host.campaign._task_summary()
    var paper:=node("LetterHandling")
    verify(before=="dog_gift:3" and is_instance_valid(paper),"gift is live before focus changes")
    for n in 2:
        root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
        root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
        await settle(.24)
        root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
        root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
        await settle(.25)
        verify(journey.token()==before and host.campaign._task_summary()==summary,"focus leaves the player's packing step intact")
        verify(is_instance_valid(paper) and node("LetterHandling")==paper and node("SequenceAction")!=null,"original parcel and controls return")
    print("GIFT_FOCUS_RETURN ",label," ",journey.token())
