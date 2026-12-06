class BotJun extends HumanBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[6] = Texture'junmodel.junjun_chestpain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[5] = Texture'junmodel.junjun_headpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[2] = Texture'junmodel.junjun_armpain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[4] = Texture'junmodel.junjun_armpain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[3] = Texture'junmodel.junjun_armpain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[1] = Texture'junmodel.junjun_armpain';
            break;
    }
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 5:                 return BODYPART_HEAD;
        case 2:                     return BODYPART_LARM1;
        case 4:                     return BODYPART_RARM1;
        case 3:                     return BODYPART_LLEG1;
        case 1:                     return BODYPART_RLEG1;
        case 7:
        case 6:                     return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {

        case BODYPART_HEAD:
            SkelGroupSkins[7] = Texture'runefx.gore_bone';
            SkelGroupFlags[7] = SkelGroupFlags[7] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            return class'JunModel.JunArm';
        case BODYPART_RARM1:
            return class'JunModel.JunArm';
        case BODYPART_HEAD:
            return class'JunModel.JunHead';
            break;
    }

    return None;
}

defaultproperties
{
    bIsFemale=True
    StartStowWeapon=Class'RuneI.DwarfBattleHammer'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    Die=Sound'CreaturesSnd.Val.valdeath01'
    Die2=Sound'CreaturesSnd.Val.valdeath02'
    Die3=Sound'CreaturesSnd.Val.valdeath03'
    LandGrunt=Sound'CreaturesSnd.Val.valhit03'
    SubstituteMesh=SkelModel'JunModel.Jun'
}
