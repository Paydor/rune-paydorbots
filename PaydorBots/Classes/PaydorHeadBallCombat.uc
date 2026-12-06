class PaydorHeadBallCombat extends Mutator;

var PaydorHeadBallAI Controller;

function MutatorJointDamaged(out int ActualDamage, Pawn Victim, Pawn Instigator, out vector HitLocation,
    out vector Momentum, name DamageType, out int Joint)
{
    local Bots Attacker;
    local int HeadJoint;
    local vector HeadPosition, WallHit, WallNormal;

    Super.MutatorJointDamaged(ActualDamage, Victim, Instigator, HitLocation, Momentum, DamageType, Joint);
    Attacker = Bots(Instigator);
    if (ActualDamage <= 0 || Attacker == None || Attacker.PlayerReplicationInfo == None
        || Controller == None || !Controller.IsOpponent(Attacker, Victim))
        return;

    if (DamageType == 'blunt' || DamageType == 'sever' || DamageType == 'bluntsever'
        || DamageType == 'thrownweaponblunt' || DamageType == 'thrownweaponsever'
        || DamageType == 'thrownweaponbluntsever')
        Controller.NoteCombatAction(Attacker);

    // Guide a real close-range blade sweep toward the neck when its contact was already high.
    if ((DamageType != 'sever' && DamageType != 'bluntsever') || Attacker.Weapon == None
        || !Attacker.Weapon.IsInState('Swinging') || !Attacker.InMeleeRange(Victim)
        || (Victim.Shield != None && Victim.Shield.IsInState('Active'))
        || Victim.BodyPartForJoint(Joint) == BODYPART_HEAD || !Victim.BodyPartSeverable(BODYPART_HEAD)
        || Victim.BodyPartMissing(BODYPART_HEAD))
        return;
    HeadJoint = Victim.JointNamed('head');
    if (HeadJoint <= 0 || Victim.BodyPartForJoint(HeadJoint) != BODYPART_HEAD)
        return;
    HeadPosition = Victim.GetJointPos(HeadJoint);
    if (HitLocation.Z < HeadPosition.Z - 24 || VSize(HeadPosition - HitLocation) > 27
        || Attacker.Trace(WallHit, WallNormal, HeadPosition, HitLocation, false) != None)
        return;
    Joint = HeadJoint;
    HitLocation = HeadPosition;
}

defaultproperties
{
    RemoteRole=ROLE_None
}
