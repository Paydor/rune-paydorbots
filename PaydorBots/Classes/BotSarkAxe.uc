class BotSarkAxe extends HumanBot;

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 1: case 14:        return BODYPART_LLEG1;
        case 2: case 7:         return BODYPART_RLEG1;
        case 5:                 return BODYPART_HEAD;
        case 6: case 8:         return BODYPART_RARM1;
        case 11: case 13:       return BODYPART_LARM1;
        case 3: case 4: case 9:
        case 10: case 12:       return BODYPART_TORSO;
    }

    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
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
            return class'AxeSarkArm';
        case BODYPART_HEAD:
            return class'SarkAxeHead';
    }

    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.DwarfBattleAxe'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    CarcassType=Class'RuneI.PlayerSarkAxeCarcass'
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
    SkelMesh=17
    SkelGroupSkins(0)=Texture'Players.Ragnarragd_arms'
    SkelGroupSkins(1)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(2)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(3)=Texture'Players.Ragnarss_torso'
    SkelGroupSkins(4)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(5)=Texture'Players.Ragnarsa_head'
    SkelGroupSkins(6)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(7)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(8)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(9)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(10)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(11)=Texture'Players.Ragnarss_armleg'
    SkelGroupSkins(12)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(13)=Texture'Players.Ragnarsa_armor'
    SkelGroupSkins(14)=Texture'Players.Ragnarsa_armor'
}
