class BotSarkRagnar extends HumanBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[1] = Texture'players.RagnarRagsrk_bodypain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[13] = Texture'players.RagnarRagsrk_headpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[10] = Texture'players.RagnarRagsrk_armspain';
            SkelGroupSkins[11] = Texture'players.RagnarRagsrk_armspain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[6] = Texture'players.RagnarRagsrk_armspain';
            SkelGroupSkins[7] = Texture'players.RagnarRagsrk_armspain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[3] = Texture'players.RagnarRagsrk_legspain';
            SkelGroupSkins[8] = Texture'players.RagnarRagsrk_legspain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[2] = Texture'players.RagnarRagsrk_legspain';
            SkelGroupSkins[4] = Texture'players.RagnarRagsrk_legspain';
            break;
    }
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 13:                            return BODYPART_HEAD;
        case 10:                            return BODYPART_LARM1;
        case 6: case 14: case 15:           return BODYPART_RARM1;
        case 8:                             return BODYPART_LLEG1;
        case 4:                             return BODYPART_RLEG1;
        case 1: case 2: case 3: case 5: case 7: case 9: case 11:
        case 12:                            return BODYPART_TORSO;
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
            SkelGroupSkins[5] = Texture'runefx.gore_bone';
            SkelGroupFlags[5] = SkelGroupFlags[5] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[12] = Texture'runefx.gore_bone';
            SkelGroupFlags[12] = SkelGroupFlags[12] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return class'SarkRagnarArm';
        case BODYPART_HEAD:
            return class'SarkRagnarHead';
    }
    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.romansword'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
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
    SkelMesh=24
    SkelGroupSkins(0)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(1)=Texture'Players.RagnarRagsrk_body'
    SkelGroupSkins(2)=Texture'Players.RagnarRagsrk_legs'
    SkelGroupSkins(3)=Texture'Players.RagnarRagsrk_legs'
    SkelGroupSkins(4)=Texture'Players.RagnarRagsrk_legs'
    SkelGroupSkins(5)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(6)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(7)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(8)=Texture'Players.RagnarRagsrk_legs'
    SkelGroupSkins(9)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(10)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(11)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(12)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(13)=Texture'Players.RagnarRagsrk_head'
    SkelGroupSkins(14)=Texture'Players.RagnarRagsrk_arms'
    SkelGroupSkins(15)=Texture'Players.RagnarRagsrk_arms'
}
