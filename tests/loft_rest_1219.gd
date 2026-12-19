extends "res://tests/full_flow_responsiveness.gd"
## Continuous new game with --qa-v5. Route clicks through the actual
## window transform, including the pillow slip on the fourth night.
const REST_POINTS:=[Vector2(695,462),Vector2(669,310),Vector2(675,603),Vector2(729,337)]

func click(id: String) -> bool:
    if id not in ["CampaignSleep","PillowSlip"]:return await super.click(id)
    var target:=node(id)
    if not verify(is_instance_valid(target) and target.is_visible_in_tree(),"visible "+id):return false
    var day:int=host.campaign.journey.state.day
    if id=="PillowSlip":
        verify(day==4,"pillow slip before sleep")
        await click_at(target.get_global_transform()*Vector2(26,-6))
        print("PILLOW_EDGE ",day)
        return true
    if not verify(day>=1 and day<=4,"only the first four nights include rest"):return false
    var inverse:=target.get_global_transform().affine_inverse()
    for point in REST_POINTS:
        verify(target._has_point(inverse*point),"can rest at "+str(point))
    for point in [Vector2(420,303),Vector2(940,330),Vector2(480,744),Vector2(996,612),Vector2(512,788)]:
        verify(not target._has_point(inverse*point),"no sleep on room props "+str(point))
    var at:Vector2=REST_POINTS[day-1]
    await click_at(at)
    print("BED_INPUT ",day," ",at)
    return true
