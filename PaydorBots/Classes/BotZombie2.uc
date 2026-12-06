class BotZombie2 extends HumanBot;

function EMatterType MatterForJoint(int joint)
{
    return MATTER_EARTH;
}

function Texture PainSkin(int BodyPart)
{
    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 1: case 3:         return BODYPART_RARM1;
        case 2:                 return BODYPART_RLEG1;
        case 4:                 return BODYPART_TORSO;
        case 5:                 return BODYPART_HEAD;
        case 6:                 return BODYPART_LLEG1;
        case 7: case 8:         return BODYPART_LARM1;
    }
    return BODYPART_BODY;
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            return class'ZombieLArm';
        case BODYPART_RARM1:
            return class'ZombieRArm';
        case BODYPART_HEAD:
            return class'ZombieHead';
    }

    return None;
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.TrialPitMace'
    EdgeGrabSound=Sound'CreaturesSnd.Ragnar.ragpickup02'
    CarcassType=Class'RuneI.PlayerZombie2Carcass'
    Die=Sound'CreaturesSnd.Zombie.zombiedeath01'
    Die2=Sound'CreaturesSnd.Zombie.zombiedeath03'
    Die3=Sound'CreaturesSnd.Zombie.zombiedeath01'
    LandGrunt=Sound'CreaturesSnd.Ragnar.ragsarkhit02'
    SkelMesh=11
    SkelGroupSkins(1)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(2)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(3)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(4)=Texture'Players.Ragnarz_body1'
    SkelGroupSkins(5)=Texture'Players.Ragnarz_head1'
    SkelGroupSkins(6)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(7)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(8)=Texture'Players.Ragnarz_armleg1'
    SkelGroupSkins(9)=Texture'Players.Ragnarz_head1'
}
