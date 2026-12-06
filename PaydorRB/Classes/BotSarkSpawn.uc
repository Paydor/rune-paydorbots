class BotSarkSpawn extends HumanBot;

function Texture PainSkin(int BodyPart)
{
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 2:                 return BODYPART_LLEG1;
        case 3:                 return BODYPART_RLEG1;
        case 5:                 return BODYPART_LARM1;
        case 10:                return BODYPART_RARM1;
        case 4: case 6: case 7:
        case 8: case 9: case 11:return BODYPART_TORSO;
        case 1:                 return BODYPART_HEAD;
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
            SkelGroupSkins[9] = Texture'runefx.gore_bone';
            SkelGroupFlags[9] = SkelGroupFlags[9] & ~POLYFLAG_INVISIBLE;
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
        case BODYPART_RARM1:
            return class'SarkArm';
        case BODYPART_HEAD:
            return class'SarkHead';
    }
    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.boneclub'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    CarcassType=Class'RuneI.PlayerSarkSpawnCarcass'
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
    SkelMesh=12
    SkelGroupSkins(0)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(1)=Texture'Players.Ragnarss_head'
    SkelGroupSkins(2)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(3)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(4)=Texture'Players.Ragnarss_torso'
    SkelGroupSkins(5)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(6)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(7)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(8)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(9)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(10)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(11)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(12)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(13)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(14)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(15)=Texture'Players.Ragnarragd_arms'
}
