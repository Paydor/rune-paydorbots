class BotSnake extends ValhallaBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[4] = Texture'lm_BodyPain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[1] = Texture'lm_HeadPain';
            SkelGroupSkins[2] = Texture'lm_HeadPain';
            SkelGroupSkins[3] = Texture'lm_HeadPain';
            SkelGroupSkins[7] = Texture'lm_HeadPain';
            SkelGroupSkins[14] = Texture'lm_HeadPain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[11] = Texture'lm_ArmsPain';
            SkelGroupSkins[13] = Texture'lm_ArmsPain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[10] = Texture'lm_ArmsPain';
            SkelGroupSkins[12] = Texture'lm_ArmsPain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[6] = Texture'lm_LegsPain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[5] = Texture'lm_LegsPain';
            break;
    }
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 1: case 2: case 3: case 14:    return BODYPART_HEAD;
        case 13:                            return BODYPART_LARM1;
        case 12:                            return BODYPART_RARM1;
        case 6:                             return BODYPART_LLEG1;
        case 5:                             return BODYPART_RLEG1;
        case 4: case 7: case 8: case 9:
        case 10: case 11: case 15:          return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[9] = Texture'runefx.gore_bone';
            SkelGroupFlags[9] = SkelGroupFlags[9] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[8] = Texture'runefx.gore_bone';
            SkelGroupFlags[8] = SkelGroupFlags[8] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[15] = Texture'players.ragnarb_neckgore';
            SkelGroupFlags[15] = SkelGroupFlags[15] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            return class'SnakeArm';
        case BODYPART_RARM1:
            return class'SnakeArm';
        case BODYPART_HEAD:
            return class'SnakeHead';
            break;
    }

    return None;
}

defaultproperties
{
    EdgeGrabSound=Sound'Addon.snakeman.stepup'
    CarcassType=Class'RuneI.PlayerBerserkerCarcass'
    Die=Sound'Addon.snakeman.death01'
    Die2=Sound'Addon.snakeman.death02'
    Die3=Sound'Addon.snakeman.death03'
    SkelMesh=2
    SkelGroupSkins(0)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(1)=Texture'HallsOfValhalla.lm_head'
    SkelGroupSkins(2)=Texture'HallsOfValhalla.lm_head'
    SkelGroupSkins(3)=Texture'HallsOfValhalla.lm_head'
    SkelGroupSkins(4)=Texture'HallsOfValhalla.lm_Body'
    SkelGroupSkins(5)=Texture'HallsOfValhalla.lm_Legs'
    SkelGroupSkins(6)=Texture'HallsOfValhalla.lm_Legs'
    SkelGroupSkins(7)=Texture'HallsOfValhalla.lm_head'
    SkelGroupSkins(8)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(9)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(10)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(11)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(12)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(13)=Texture'HallsOfValhalla.lm_Arms'
    SkelGroupSkins(14)=Texture'HallsOfValhalla.lm_head'
    SkelGroupSkins(15)=Texture'Players.Ragnarb_neckgore'
}
