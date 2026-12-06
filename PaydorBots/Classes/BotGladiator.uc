class BotGladiator extends ValhallaBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[3] = Texture'Gladiatortorsopain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[4] = Texture'Gladiatorheadpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[8] = Texture'Gladiatorarmpain';
            SkelGroupSkins[5] = Texture'Gladiatorlegpain';
            SkelGroupSkins[6] = Texture'Gladiatorlegpain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[9] = Texture'Gladiatorarmpain';
            SkelGroupSkins[10] = Texture'Gladiatorarmpain';
            break;
        case BODYPART_LLEG1:
        case BODYPART_RLEG1:
            SkelGroupSkins[2] = Texture'Gladiatorlegpain';
            break;
    }

    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 4:                     return BODYPART_HEAD;
        case 8:                     return BODYPART_LARM1;
        case 9:                     return BODYPART_RARM1;
        case 2:                     return BODYPART_LLEG1;
        case 1: case 11: case 7:
        case 3:                     return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[7] = Texture'runefx.gore_bone';
            SkelGroupFlags[7] = SkelGroupFlags[7] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[11] = Texture'runefx.gore_bone';
            SkelGroupFlags[11] = SkelGroupFlags[11] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[1] = Texture'runefx.gore_bone';
            SkelGroupFlags[1] = SkelGroupFlags[1] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return class'GladiatorArm';
        case BODYPART_HEAD:
            return class'GladiatorHead';
            break;
    }

    return None;
}

defaultproperties
{
    Die=Sound'Addon.wgladiator.death01'
    Die2=Sound'Addon.wgladiator.death02'
    Die3=Sound'Addon.wgladiator.death03'
    SubstituteMesh=SkelModel'HallsOfValhalla.Gladiator'
}
