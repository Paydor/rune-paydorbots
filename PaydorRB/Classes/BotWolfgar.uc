class BotWolfgar extends HumanBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[3] = Texture'players.ragnarwolf_chestpain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[10] = Texture'players.ragnarwolf_headpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[7] = Texture'players.ragnarwolf_armlegpain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[6] = Texture'players.ragnarwolf_armlegpain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[2] = Texture'players.ragnarwolf_armlegpain';
            SkelGroupSkins[12] = Texture'players.ragnarwolf_armlegpain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[1] = Texture'players.ragnarwolf_armlegpain';
            SkelGroupSkins[13] = Texture'players.ragnarwolf_armlegpain';
            break;
    }
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 10:                    return BODYPART_HEAD;
        case 7:                     return BODYPART_LARM1;
        case 6:                     return BODYPART_RARM1;
        case 2: case 12:            return BODYPART_LLEG1;
        case 1: case 13:            return BODYPART_RLEG1;
        case 4: case 9:
        case 5: case 8: case 11:
        case 3:                     return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[8] = Texture'runefx.gore_bone';
            SkelGroupFlags[8] = SkelGroupFlags[8] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[5] = Texture'runefx.gore_bone';
            SkelGroupFlags[5] = SkelGroupFlags[5] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[11] = Texture'runefx.gore_bone';
            SkelGroupFlags[11] = SkelGroupFlags[11] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            return class'WolfLArm';
        case BODYPART_RARM1:
            return class'WolfRArm';
        case BODYPART_HEAD:
            return class'WolfHead';
            break;
    }

    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.VikingBroadSword'
    CarcassType=Class'RuneI.PlayerWolfgarCarcass'
    Die=Sound'CreaturesSnd.Vikings.vike2death01'
    Die2=Sound'CreaturesSnd.Vikings.vike2death02'
    Die3=Sound'CreaturesSnd.Vikings.vike2death03'
    MaxMouthRot=7000
    MaxMouthRotRate=65535
    SkelMesh=10
    SkelGroupSkins(0)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(1)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(2)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(3)=Texture'Players.Ragnarwolf_chest'
    SkelGroupSkins(4)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(5)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(6)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(7)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(8)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(9)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(10)=Texture'Players.Ragnarwolf_head'
    SkelGroupSkins(11)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(12)=Texture'Players.Ragnarwolf_armleg'
    SkelGroupSkins(13)=Texture'Players.Ragnarwolf_armleg'
}
