class BotWren extends ValhallaBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[1] = Texture'V2_bodypain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[2] = Texture'V2_headpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[5] = Texture'V2_armlegpain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[6] = Texture'V2_armlegpain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[10] = Texture'V2_armlegpain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[8] = Texture'V2_armlegpain';
            break;
    }

    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 2:                     return BODYPART_HEAD;
        case 5:                     return BODYPART_LARM1;
        case 6:                     return BODYPART_RARM1;
        case 10:                    return BODYPART_LLEG1;
        case 8:                     return BODYPART_RLEG1;
        case 4: case 7: case 11:
        case 1:                     return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[7] = Texture'runefx.gore_bone';
            SkelGroupFlags[7] = SkelGroupFlags[8] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[4] = Texture'runefx.gore_bone';
            SkelGroupFlags[4] = SkelGroupFlags[7] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[11] = Texture'runefx.gore_bone';
            SkelGroupFlags[11] = SkelGroupFlags[4] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return class'WrenArm';
        case BODYPART_HEAD:
            return class'WrenHead';
            break;
    }
    return None;
}

defaultproperties
{
    bIsFemale=True
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    Die=Sound'CreaturesSnd.Val.valdeath01'
    Die2=Sound'CreaturesSnd.Val.valdeath02'
    Die3=Sound'CreaturesSnd.Val.valdeath03'
    SubstituteMesh=SkelModel'HallsOfValhalla.Valkyrie'
    SkelGroupSkins(0)=Texture'HallsOfValhalla.v2_head'
    SkelGroupSkins(1)=Texture'HallsOfValhalla.v2_Body'
    SkelGroupSkins(2)=Texture'HallsOfValhalla.v2_head'
    SkelGroupSkins(3)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(4)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(5)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(6)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(7)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(8)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(9)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(10)=Texture'HallsOfValhalla.v2_Armleg'
    SkelGroupSkins(11)=Texture'HallsOfValhalla.v2_head'
}
