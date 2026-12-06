class BotSarkConrack extends HumanBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[3] = Texture'players.Ragnarsc_torsopain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[2] = Texture'players.Ragnarsc_head';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[7] = Texture'players.ragnarsc_armlegpain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[6] = Texture'players.ragnarsc_armlegpain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[1] = Texture'players.ragnarsc_armlegpain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[1] = Texture'players.ragnarsc_armlegpain';
            break;
    }
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 2:                     return BODYPART_HEAD;
        case 6:                     return BODYPART_LARM1;
        case 7:                     return BODYPART_RARM1;
        case 1:                     return BODYPART_LLEG1;
        case 1:                     return BODYPART_RLEG1;
        case 4: case 5: case 10:
        case 8: case 9:
        case 3:                     return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[4] = Texture'runefx.gore_bone';
            SkelGroupFlags[4] = SkelGroupFlags[4] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[5] = Texture'runefx.gore_bone';
            SkelGroupFlags[5] = SkelGroupFlags[5] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[10] = Texture'runefx.gore_bone';
            SkelGroupFlags[10] = SkelGroupFlags[10] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return class'SarkConArm';
        case BODYPART_HEAD:
            return class'SarkConHead';
    }

    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.DwarfWorkSword'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    CarcassType=Class'RuneI.PlayerSarkConrackCarcass'
    Die=Sound'CreaturesSnd.Ragnar.ragsarkdeath01'
    Die2=Sound'CreaturesSnd.Ragnar.ragsarkdeath02'
    Die3=Sound'CreaturesSnd.Ragnar.ragsarkdeath03'
    LandGrunt=Sound'CreaturesSnd.Ragnar.ragsarkhit02'
    LandSoundWood=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundMetal=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundStone=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundFlesh=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundIce=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundSnow=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundEarth=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundWater=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundMud=Sound'CreaturesSnd.Sark.sarkland02'
    LandSoundLava=Sound'CreaturesSnd.Sark.sarkland02'
    MaxMouthRot=7000
    MaxMouthRotRate=65535
    SkelMesh=16
    SkelGroupSkins(0)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(1)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(2)=Texture'Players.Ragnarsc_head'
    SkelGroupSkins(3)=Texture'Players.Ragnarsc_torso'
    SkelGroupSkins(4)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(5)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(6)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(7)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(8)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(9)=Texture'Players.Ragnarsc_armleg'
    SkelGroupSkins(10)=Texture'Players.Ragnarsc_torso'
}
