class Bots extends ScriptPawn;

var LimbWeapon HeadBallItem;
var Weapon HeadBallStowedWeapon;
var bool bHeadBallObjective;
var bool bHeadBallHunt;
var float HeadBallThrowUntil;
var float NextWeaponThrowCheck;
var float NextMatchScan;
var Pawn WeaponThrowTarget;
var bool bArenaPreparing, bArenaReadyToQueue, bPauseForPassing;
var int ArenaRestarts;
var float CombatTemperament, NextCombatManeuver, LastEnemySwing;
var vector CombatStep;
var Pawn CombatOpponent;

const DEFAULT_TWEEN = 0.15;
const MatchTargetSwitchMargin = 55;
var string  EnemyStr;
var Weapon  StowWeapon;
var class<Weapon>   StartStowWeapon;
var(Sounds) sound       PaceSound;
var(Sounds) sound   JumpSound;
var private int breathcounter;
var name    PreUninterrupedState;
var name    CrucifiedAnim;
var vector  JumpDestination;
var vector  DebugJumpApex;
var vector  DebugJumpLand;
var Actor   RoamTarget;
var pawn    OldEnemy;
var float GrabLocationDist;
var(Sounds) sound EdgeGrabSound;
var(Sounds) sound StepupSound;
var Weapon  EnemyDropped;
var vector  WanderDir;
var float   LastInvFind;

function PreBeginPlay()
{
    bIsPlayer = true;
    bIsHuman = true;
    bArenaPreparing = Level.Game.IsA('PaydorArena');
    NextWeaponThrowCheck = Level.TimeSeconds + RandRange(10, 25);
    CombatTemperament = FRand();
    Super.PreBeginPlay();
    UpdateMovementSpeed();
}

function StartWeapon()
{
    local Weapon newWeapon;

    newWeapon=Spawn(StartStowWeapon,,,Location);
    if( newWeapon != None )
    {
        newWeapon.bTossedOut = true;
        newWeapon.Instigator = Self;
        newWeapon.BecomeItem();
        AddInventory(newWeapon);
        AcquireInventory(newWeapon);
        Weapon = newWeapon;
        newWeapon.GotoState('Active');
    }
}

function SwitchToBattleAxe()
{
    local Weapon newWeapon;

    newWeapon=Spawn(Class'HandAxe',,,Location);
    if( newWeapon != None )
    {
        newWeapon.bTossedOut = true;
        newWeapon.Instigator = Self;
        newWeapon.BecomeItem();
        AddInventory(newWeapon);
        AcquireInventory(newWeapon);
        Weapon = newWeapon;
        newWeapon.GotoState('Active');
    }
}

function SwitchBackToSword()
{
    local Weapon newWeapon;

    newWeapon=Spawn(Class'VikingBroadSword',,,Location);
    if( newWeapon != None )
    {
        newWeapon.bTossedOut = true;
        newWeapon.Instigator = Self;
        newWeapon.BecomeItem();
        AddInventory(newWeapon);
        AcquireInventory(newWeapon);
        Weapon = newWeapon;
        newWeapon.GotoState('Active');
    }
}

function bool CanAttackInReach(optional bool bCheckFacing)
{
    local vector Gap, Forward, Closing;
    local float Reach;

    if (!ValidEnemy() || bArenaPreparing || bPauseForPassing || bHeadBallObjective)
        return false;
    if (Level.Game.IsA('PaydorTeamGame') && !IsMatchOpponent(Enemy))
        return false;
    Gap = Enemy.Location - Location;
    if (Abs(Gap.Z) > FMin(62, (CollisionHeight + Enemy.CollisionHeight) * 0.68))
        return false;
    if (!InMeleeRange(Enemy))
    {
        Reach = CollisionRadius + Enemy.CollisionRadius + MeleeRange;
        Closing = Velocity * 0.35 - Enemy.Velocity;
        if (VSize(Gap) > Reach + 28 || VSize(Gap - Closing * 0.18) > Reach)
            return false;
    }
    if (bCheckFacing)
    {
        Forward = Gap;
        Forward.Z = 0;
        if ((vector(Rotation) Dot Normal(Forward)) < 0.45)
            return false;
    }
    return FastTrace(Enemy.Location, Location + vect(0,0,9));
}

function bool CanThrowAt(Pawn Target)
{
    local float Distance;

    if (Weapon == None || Weapon.A_Throw == '' || Weapon.bPoweredUp || LimbWeapon(Weapon) != None
        || Target == None || Target != Enemy || !ValidEnemy() || Target.bHidden
        || bArenaPreparing || bHeadBallObjective || bPauseForPassing || Level.TimeSeconds < HeadBallThrowUntil
        || Physics != PHYS_Walking || AttitudeTo(Target) >= ATTITUDE_Ignore)
        return false;
    Distance = VSize(Target.Location - Location);
    return Distance >= 175 && Distance <= 530 && Abs(Target.Location.Z - Location.Z) <= 135
        && FastTrace(Target.Location, Location + vect(0,0,20));
}

function bool ChooseWeaponThrow()
{
    if (Level.TimeSeconds < NextWeaponThrowCheck)
        return false;
    NextWeaponThrowCheck = Level.TimeSeconds + RandRange(3, 5);
    if (!CanThrowAt(Enemy) || FRand() >= 0.025)
        return false;
    WeaponThrowTarget = Enemy;
    return true;
}

function DoThrow()
{
    local Pawn Target;
    local Weapon Thrown;
    local int Hand;
    local vector Origin, Aim, Launch, Hit, HitNormal, Extent;

    Target = WeaponThrowTarget;
    WeaponThrowTarget = None;
    if (!CanThrowAt(Target))
        return;
    Hand = JointNamed(WeaponJoint);
    if (Hand <= 0 || ActorAttachedTo(Hand) != Weapon)
        return;
    Origin = GetJointPos(Hand);
    Aim = Target.Location + Target.Velocity * FClamp(VSize(Target.Location - Origin) / 1400, 0.12, 0.28);
    Extent.X = FMin(Weapon.CollisionRadius, 8);
    Extent.Y = Extent.X;
    Extent.Z = FMin(Weapon.CollisionHeight, 8);
    if (Trace(Hit, HitNormal, Aim, Origin, false, Extent) != None)
        return;
    Launch = CalcArcVelocity(ThrowTrajectory, Origin, Aim);
    Thrown = Weapon(DetachActorFromJoint(Hand));
    if (Thrown == None)
        return;

    NextWeaponThrowCheck = Level.TimeSeconds + RandRange(55, 85);
    Thrown.DisableSwipeTrail();
    Thrown.bCarriedItem = false;
    Thrown.bOnlyOwnerSee = false;
    DeleteInventory(Thrown);
    if (Weapon == Thrown)
        Weapon = None;
    Thrown.Instigator = Self;
    Thrown.LastThrower = Self;
    Thrown.GotoState('Throw');
    Thrown.SetPhysics(PHYS_Falling);
    Thrown.bCollideWorld = true;
    Thrown.Acceleration = vect(0,0,0);
    Thrown.Velocity = Launch;
}

function float CombatExperience()
{
    return FClamp(Level.Game.Difficulty / 3.0 + Skill * 0.1, 0, 1);
}

function float CombatReactionDelay()
{
    local float Experience;
    if (CombatOpponent == Enemy)
        return 0;
    CombatOpponent = Enemy;
    LastEnemySwing = -10;
    Experience = CombatExperience();
    return 0.09 + 0.38 * (1 - Experience) + FRand() * (0.08 + 0.16 * (1 - Experience));
}

function bool PlanCombatStep()
{
    local vector Away, Probe, Floor, SurfaceNormal, Side;
    local float Reach, DesiredGap, Gap, Chance;

    if (bHeadBallHunt || Physics != PHYS_Walking || Level.TimeSeconds < NextCombatManeuver)
        return false;
    if (Level.TimeSeconds - LastEnemySwing < 0.45 && !(Enemy.bSwingingHigh || Enemy.bSwingingLow))
        return false;
    Reach = CollisionRadius + Enemy.CollisionRadius + MeleeRange;
    DesiredGap = Reach * (0.53 + 0.24 * CombatTemperament);
    if (Weapon.MeleeType == MELEE_HAMMER)
        DesiredGap += 14;
    else if (Weapon.MeleeType == MELEE_NON_STOW)
        DesiredGap -= 12;
    Away = Location - Enemy.Location;
    Away.Z = 0;
    Gap = VSize(Away);
    Away = Normal(Away);
    Chance = 0.10 + 0.22 * CombatTemperament + 0.12 * CombatExperience();
    if (FRand() > Chance)
        return false;
    Side = vect(0,0,1) Cross Away;
    if (FRand() < 0.5)
        Side *= -1;
    Probe = Location + Side * (45 + 40 * CombatTemperament);
    if (Gap < DesiredGap)
        Probe += Away * FMin(42, DesiredGap - Gap);
    if (Trace(Floor, SurfaceNormal, Probe - vect(0,0,95), Probe + vect(0,0,18), false) == None
        || SurfaceNormal.Z < 0.7)
        return false;
    Probe = Floor + vect(0,0,1) * (CollisionHeight + 3);
    if (Abs(Probe.Z - Location.Z) > MaxStepHeight || !PointReachable(Probe))
        return false;
    CombatStep = Probe;
    NextCombatManeuver = Level.TimeSeconds + 1.15;
    return true;
}

function DropWeapon()
{
    local vector X,Y,Z;
    local int joint;

    if(Weapon == None)
        return;

    if(Weapon.bPoweredUp)
        Weapon.PowerupEnd();

    joint = JointNamed(WeaponJoint);
    if (joint != 0)
    {
        DetachActorFromJoint(joint);

        GetAxes(Rotation, X, Y, Z);
        Weapon.DropFrom(GetJointPos(joint));
        Weapon.Damage = Weapon.Default.Damage;

        if (Weapon != None)
        {
            Weapon.SetPhysics(PHYS_Falling);
            Weapon.Velocity = Y * 100 + X * 75;
            Weapon.Velocity.Z = 50;
            Weapon.GotoState('Drop');
            Weapon.DisableSwipeTrail();

            DeleteInventory( Weapon );
        }
    }
}

function UnderLift(Mover M)
{
    local NavigationPoint N;

    if ( (MoveTarget != None) && MoveTarget.IsA('LiftCenter') )
        for ( N=Level.NavigationPointList; N!=None; N=N.NextNavigationPoint )
            if ( N.IsA('LiftExit') && (LiftExit(N).LiftTag == M.Tag)
                && ActorReachable(N) )
            {
                MoveTarget = N;
                return;
            }
}

function UpdateMovementSpeed()
{
    Super.UpdateMovementSpeed();
    MovementSpeed *= 1.3;
}

function Killed(pawn Killer, pawn Other, name damageType)
{
    local Pawn aPawn;

    if ( Killer == self )
        Other.Health = FMin(Other.Health, -11);

    if ( Health <= 0 )
        return;

    if ( OldEnemy == Other )
        OldEnemy = None;

    if ( Enemy == Other )
    {
        EnemyDropped = Enemy.Weapon;
        Enemy = None;
        if (Level.Game.IsA('PaydorDeathMatch'))
        {
            NextMatchScan = 0;
            FindMatchOpponent();
            GotoState('Fighting');
            return;
        }
        if ( (Killer == self) && (OldEnemy == None) )
        {
            for ( aPawn=Level.PawnList; aPawn!=None; aPawn=aPawn.nextPawn )
                if ( aPawn.bIsPlayer && aPawn.bCollideActors
                    && (VSize(Location - aPawn.Location) < 1600)
                    && CanSee(aPawn) && SetEnemy(aPawn) )
                {
                    GotoState('Fighting');
                    return;
                }
        }
        else
            GotoState('Fighting');
    }
}

function bool GrabEdge(float grabDistance, vector grabNormal)
{
    GotoState('EdgeHanging');
    return(true);
}

function PlayPullUp(optional float tween)
{
    PlaySound(EdgeGrabSound, SLOT_Talk, 1.0, false, 1200, FRand() * 0.4 + 0.8);
    PlayAnim('intropullupA', 1.0, tween);
}

function PlayStepUp(optional float tween)
{
    PlaySound(StepupSound, SLOT_Talk, 1.0, false, 1200, FRand() * 0.4 + 0.8);
    PlayAnim('pullupTest', 1.0, tween);
}

state EdgeHanging
{
ignores SeePlayer, HearNoise, Bump, GrabEdge;

    function AnimEnd()
    {
        if(AnimSequence == 'intropullupA')
        {
            PlayStepUp(0.1);
        }
        else if(AnimSequence == 'pullupTest')
        {
            PlayWaiting(0.2);
            SetPhysics(PHYS_Walking);
        }
    }

    function BeginState()
    {
        PlayPullUp(0.0);

        SetPhysics(PHYS_Flying);
        Velocity = vect(0, 0, 0);
        Acceleration = vect(0, 0, 0);
    }

begin:
    PlayPullUp(0.0);
    GotoState('Roaming');
}

function UseRunePowerup()
{
    local int power;

    if(Weapon == None)
        return;

    if(!Weapon.bCanBePoweredUp || Region.Zone.bWaterZone || Weapon.Region.Zone.bWaterZone || Weapon.bPoweredUp)
        return;

    if(Weapon.RunePowerRequired > RunePower)
        return;

    PowerUpWeapon();

    if(Weapon.A_Powerup != '')
        PlayAnim(Weapon.A_Powerup, 1.0, 0.1);
}

function SetJumpSpeed()
{
    local vector vel;

    vel = 150 * vector(Rotation);
    vel.Z = 400;
    AddVelocity(vel);
    SetPhysics(PHYS_Falling);
}

function bool ValidEnemy()
{
    return (Enemy!=None && Enemy.Health>0 && !Enemy.bInvisible);
}

function bool IsMatchOpponent(Pawn Other)
{
    return Other != None && Other != Self && Other.bIsPlayer && Other.Health > 0
        && !Other.bHidden && !Other.bInvisible && Other.PlayerReplicationInfo != None
        && !Other.PlayerReplicationInfo.bIsSpectator && !Other.IsA('Spectator')
        && (!Level.Game.bTeamGame || (PlayerReplicationInfo != None
            && Other.PlayerReplicationInfo.Team < 4
            && Other.PlayerReplicationInfo.Team != PlayerReplicationInfo.Team));
}

function bool UsesMatchTargeting()
{
    return Level.Game.IsA('PaydorDeathMatch') || Level.Game.IsA('PaydorTeamGame');
}

function float MatchTargetDistance(Pawn Other)
{
    local float Distance;
    Distance = VSize(Other.Location - Location);
    if (!LineOfSightTo(Other))
        Distance += 320;
    return Distance;
}

function bool FindMatchOpponent()
{
    local Pawn Candidate, Closest;
    local float Distance, BestDistance;

    if (bPauseForPassing || Level.TimeSeconds < NextMatchScan)
        return false;
    NextMatchScan = Level.TimeSeconds + RandRange(0.65, 0.9);
    BestDistance = FMin(SightRadius, 1600);
    if (IsMatchOpponent(Enemy))
        BestDistance = FMin(BestDistance, MatchTargetDistance(Enemy) - MatchTargetSwitchMargin);
    for (Candidate = Level.PawnList; Candidate != None; Candidate = Candidate.NextPawn)
        if (Candidate != Enemy && IsMatchOpponent(Candidate))
        {
            Distance = VSize(Candidate.Location - Location);
            if (Distance < BestDistance && LineOfSightTo(Candidate))
            {
                Closest = Candidate;
                BestDistance = Distance;
            }
        }
    return Closest != None && SetEnemy(Closest);
}

function CheckForEnemies()
{
    local Pawn P, ClosestEnemy;
    local eAttitude att;
    local float Dist,LeastDist;
    local float radius;

    if (bHeadBallObjective || bArenaPreparing || bPauseForPassing)
        return;
    if (UsesMatchTargeting())
    {
        FindMatchOpponent();
        return;
    }
    ClosestEnemy=None;
    LeastDist=9999999.0;

    if (HuntDistance>0)
        radius = Min(HuntDistance, SightRadius);
    else
        radius = SightRadius;

    foreach RadiusActors(class'Pawn', P, radius)
    {
        if (P==self || P.Class == Class || P.ClassID == ClassID)
            continue;
        if (P.IsA('FlockPawn'))
            continue;

        att = AttitudeTo(P);
        if (att != ATTITUDE_Hate && att != ATTITUDE_Fear)
            continue;

        dist = VSize(P.Location-Location);

        if (HuntDistance>0 && (dist > 2*HuntDistance || VSize(HomeBase-P.Location)>2*HuntDistance))
            continue;

        if (P.bIsPlayer)
            dist *= 0.5;

        if (dist<LeastDist)
        {
            if (actorReachable(P) || FindBestPathToward(P))
            {
                LeastDist=Dist;
                ClosestEnemy=P;
            }
        }
    }

    if (ClosestEnemy != None)
    {
        SetEnemy(ClosestEnemy);
        att = AttitudeTo(ClosestEnemy);
        if (att == ATTITUDE_Fear)
            GotoState('Fleeing');
    }
}

function bool SetEnemy( Actor NewEnemy )
{
    local bool result;
    local eAttitude newAttitude, oldAttitude;
    local float newStrength;

    if (bHeadBallObjective || bArenaPreparing || bPauseForPassing)
        return false;
    if (UsesMatchTargeting())
    {
        if (!IsMatchOpponent(Pawn(NewEnemy)))
            return false;
        if (Enemy != Pawn(NewEnemy) && IsMatchOpponent(Enemy)
            && MatchTargetDistance(Pawn(NewEnemy)) + MatchTargetSwitchMargin >= MatchTargetDistance(Enemy))
            return false;
    }
    if (Enemy == pawn(NewEnemy))
        return true;

    if ( (Pawn(NewEnemy) == Self) || (Pawn(NewEnemy) == None) || (Pawn(NewEnemy).Health <= 0) || Pawn(NewEnemy).IsA('FlockPawn') )
        return false;

    result = false;

    newAttitude = AttitudeTo(Pawn(NewEnemy));

    if ( newAttitude == ATTITUDE_Friendly )
    {
        NewEnemy = Pawn(NewEnemy).Enemy;
        if ( (Pawn(NewEnemy) == Self) || (Pawn(NewEnemy) == None) || (Pawn(NewEnemy).Health <= 0) || Pawn(NewEnemy).IsA('FlockPawn') )
            return false;
        if (Enemy == Pawn(NewEnemy))
            return true;

        newAttitude = AttitudeTo(Pawn(NewEnemy));
    }

    if ( newAttitude >= ATTITUDE_Ignore )
        return false;

    if ( Enemy != None )
    {

            OldEnemy = Enemy;
            Enemy = Pawn(NewEnemy);
            result = true;

    }
    else
    {
        result = true;
        Enemy = Pawn(NewEnemy);
    }

    if ( result )
    {
        LastSeenPos = Enemy.Location;
        LastSeeingPos = Location;
        EnemyAcquired();
    }

    return result;
}

function float AssessThreat( Pawn NewThreat )
{
    local float ThreatValue, NewStrength, Dist;
    local eAttitude NewAttitude;

    NewStrength = RelativeStrength(NewThreat);
    if ( !NewThreat.bIsPlayer )
        return NewStrength;

    ThreatValue = FMax(0, NewStrength);
    if ( NewThreat.Health < 40 )
        ThreatValue += 0.3;

    Dist = VSize(NewThreat.Location - Location);
    if ( Dist < 800 )
        ThreatValue += 0.3;
    else if ( Dist > 0.7 * VSize(Enemy.Location - Location) )
        ThreatValue += 0.15;

    if ( (NewThreat != Enemy) && (Enemy != None) )
    {
        ThreatValue -= 0.2;

        if ( !LineOfSightTo(Enemy) )
        {
            if ( Dist < 1200 )
                ThreatValue += 0.2;
            if ( SpecialPause > 0 )
                ThreatValue += 5;
            if ( IsInState('Hunting') && (NewStrength < 0.2)
                && (Level.TimeSeconds - HuntStartTime < 3)
                && (relativeStrength(Enemy) < FMin(0, NewStrength)) )
                ThreatValue -= 0.3;
        }
    }

    if (NewThreat.IsA('PlayerPawn') && !UsesMatchTargeting())
        ThreatValue += 0.15;

    return ThreatValue;
}

function float RelativeStrength(Pawn Other)
{
    local float compare;
    local int adjustedStrength, adjustedOther;
    local int bTemp;

    adjustedStrength = health;
    adjustedOther = 0.5 * (Other.health + Other.Default.Health);
    compare = 0.01 * float(adjustedOther - adjustedStrength);
    if ( Weapon != None )
    {
        compare -= (Weapon.RateSelf(bTemp) - 0.3);
        if ( Weapon.Rating < 2 )
        {
            compare += 0.2;
            if ( (Other.Weapon != None) && (Other.Weapon.Rating >= 2) )
                compare += 0.3;
        }
    }
    if ( Other.Weapon != None )
        compare += (Other.Weapon.RateSelf(bTemp) - 0.3);
    return compare;
}

function eAttitude AttitudeTo(Pawn Other)
{
    local byte result;
    if ( Other.IsA('Spectator') )
        return ATTITUDE_Ignore;
    if (Level.Game.IsA('PaydorArena') && (Other.Region.Zone.bNeutralZone || Region.Zone.bNeutralZone
        || Other.PlayerReplicationInfo == None || Other.PlayerReplicationInfo.Team > 1))
        return ATTITUDE_Ignore;
    if ( Level.Game.bTeamGame && (PlayerReplicationInfo.Team == Other.PlayerReplicationInfo.Team) )
        return ATTITUDE_Friendly;

    if ( Level.Game.IsA('RB_DeathMatch') )
    {
        result = RB_DeathMatch(Level.Game).AssessBotAttitude(self, Other);
        Switch (result)
        {
            case 0: return ATTITUDE_Fear;
            case 1: return ATTITUDE_Hate;
            case 2: return ATTITUDE_Ignore;
            case 3: return ATTITUDE_Friendly;
        }
    }

    return ATTITUDE_Hate;
}

function bool WantsToPickUp(Inventory item)
{
    if (item.IsA('Weapon'))
        return (Weapon == None || Weapon(item).Rating > Weapon.Rating);
    else if (item.IsA('Shield'))
        return (Shield == None || Shield(item).Rating > Shield.Rating);
    else if(item.IsA('Runes'))
    {
        return(true);
    }
    else if(item.IsA('Food') && Health < 100)
    {
        return(true);
    }
    return(false);
}

function bool CanPickup(Inventory item)
{
    if (Health <= 0 || HeadBallItem != None
        || (LimbWeapon(item) != None && Level.Game.IsA('PaydorHeadBall')))
        return false;

    if (bArenaPreparing)
    {
        if (Weapon(item) != None)
            return Weapon == None && LimbWeapon(item) == None && !BodyPartMissing(BODYPART_RARM1);
        if (Shield(item) != None)
            return Shield == None && Weapon != None && Weapon.A_Defend != 'None'
                && !BodyPartMissing(BODYPART_LARM1);
        return false;
    }

    if (item.IsA('Weapon') && (Health > 0) )
    {
        if(Weapon != None && Weapon.bPoweredUp)
            return false;

        if (BodyPartMissing(BODYPART_RARM1))
            return false;

        if(weapon == None)
            return(true);

        if(weapon == weapon(item))
            return(false);
        else
        {
            if(weapon.Rating >= weapon(item).Rating)
            {
                if(weapon.IsA('sword') && (weapon.Rating < weapon(item).Rating))
                    return (item.IsA('axe') || item.IsA('hammer'));
                else if(weapon.IsA('axe') && (weapon.Rating < weapon(item).Rating))
                    return (item.IsA('sword') || item.IsA('hammer'));
                else if(weapon.IsA('hammer') && (weapon.Rating < weapon(item).Rating))
                    return (item.IsA('axe') || item.IsA('sword'));
                else
                    return(false);
            }
            else
                return(true);
        }
        return(false);
    }
    else if (item.IsA('Shield') && (Health > 0) && (Shield == None))
    {
        if(Weapon != None && Weapon.Rating > 1)
            return false;

        if (BodyPartMissing(BODYPART_LARM1))
            return false;

        if(Weapon != None && Weapon.A_Defend == 'None')
            return(false);

        if(Shield != None && Shield.IsA('MagicShield'))
            return(false);

        if(Shield == Shield(item) && Shield.Health <= Shield(item).Health)
            return(false);
        else
            return(true);

        return(Shield == None);
    }
    else if(item.IsA('Runes'))
    {
        return(true);
    }
    else if(item.IsA('Food') && Health < 100)
    {
        return(true);
    }

    return(false);
}

auto state StartUp
{
    function BeginState()
    {
        SetMovementPhysics();
        if (Physics == PHYS_Walking)
            SetPhysics(PHYS_Falling);
    }

Begin:
    if ( Enemy != None )
        GotoState('Hunting');
    else
        GotoState('Roaming');
}

state Dying
{
ignores SeePlayer, EnemyNotVisible, HearNoise, KilledBy, Trigger, Bump, HitWall, HeadZoneChange, FootZoneChange, ZoneChange, Falling, WarnTarget, Died, LongFall, PainTimer, Landed, EnemyAcquired, CheckForEnemies;

    function ReStartPlayer()
    {
        if( bHidden && Level.Game.RestartPlayer(self) )
        {
            Velocity = vect(0,0,0);
            Acceleration = vect(0,0,0);
            ViewRotation = Rotation;
            SetPhysics(PHYS_Falling);
            GotoState('Roaming');
        }
        else
            GotoState('Dying', 'TryAgain');
    }

    function BeginState()
    {
        if ( (Level.NetMode != NM_Standalone)
            && Level.Game.IsA('RB_DeathMatch')
            && RB_DeathMatch(Level.Game).TooManyBots() )
        {
            Destroy();
            return;
        }
    }

    function SpawnBloodSplot()
    {
        local vector headLoc;
        local vector start, end;
        local vector loc, norm;

        if (!HeadRegion.Zone.bWaterZone)
        {
            headLoc = GetJointPos(JointNamed('head'));
            start = headLoc;
            end = headLoc - vect(0, 0, 50);
            if(Trace(loc, norm, end, start) != None)
            {
                loc = loc + norm * FRand();
                Spawn(class'DecalBlood4',,,loc, rotator(-norm));
            }
        }
    }

    function AmbientSoundTimer()
    {
    }

    function Timer()
    {
        Super.Timer();
        SpawnBloodSplot();
    }
Begin:
    Sleep(0.2);
    if ( !bHidden )
    {
        SpawnCarcass();
        HidePlayer();
    }
TryAgain:
    Sleep(0.25 + RB_DeathMatch(Level.Game).NumBots * FRand());
    ReStartPlayer();
    Goto('TryAgain');
WaitingForStart:
    bHidden = true;
}

State Waiting
{
    function BeginState()
    {
        Enemy = None;
        SetPhysics(PHYS_None);
    }

    function EndState()
    {
        SetMovementPhysics();
        SetTimer(0, false);
    }

    function SeePlayer(actor seen)
    {
        global.SeePlayer(seen);
    }

    function Bump(actor Other)
    {
        SetEnemy(Other);
    }

    function Landed(vector HitNormal, actor HitActor)
    {
        SetPhysics(PHYS_None);
    }

    function Timer()
    {
        if (bCanLook && bWaitLook)
        {
            LookToward(Location + VRand() * 100);
            SetTimer(RandRange(1.5, 3.5), false);
        }
    }

Begin:

Wait:
    GotoState('Roaming', 'Roam');
}

State Roaming
{
    function BeginState()
    {
        bTaskLocked = false;
        Enemy = None;
        LookAt(None);
        bHurrying = false;
        UpdateMovementSpeed();
    }

    function HitWall(vector HitNormal, actor Wall)
    {
        global.HitWall(HitNormal, Wall);
        if (Physics == PHYS_Falling)
            return;
        Focus = Destination;
        if (PickWallAdjust())
            GotoState('Roaming', 'AdjustFromWall');
        else
            MoveTimer = -1.0;
    }

    function PickDestination()
    {
        local NavigationPoint N;
        local int i;
        local Pawn P;
        local actor BestPath;
        local inventory Inv, BestInv, KnowPath;
        local float Bestweight, NewWeight, DroppedDist;
        local bool bCanReach, bMatchTargeting;

        foreach visiblecollidingactors(class'Inventory', Inv, 600)
            if ( Inv.IsInState('Pickup') && (Inv.Location.Z < Location.Z + MaxStepHeight + CollisionHeight) && CanPickup(Inv) )
            {
                BestInv = Inv;
                MoveTarget = BestInv;
                Return;
            }

        if ( (EnemyDropped != None) && !EnemyDropped.bDeleteMe
            && (EnemyDropped.Owner == None) )
        {
            DroppedDist = VSize(EnemyDropped.Location - Location);
            if ( (DroppedDist < 800) && ActorReachable(EnemyDropped) )
            {
                BestWeight = EnemyDropped.BotDesireability(self);
                if ( BestWeight > 0.4 )
                {
                    MoveTarget = EnemyDropped;
                    EnemyDropped = None;
                    return;
                }
                BestInv = EnemyDropped;
                BestWeight = BestWeight/DroppedDist;
                KnowPath = BestInv;
            }
            else
                BestWeight = 0;
        }
        else
            BestWeight = 0;

        EnemyDropped = None;

        foreach visiblecollidingactors(class'Inventory', Inv, 600)
            if ( (Inv.IsInState('PickUp')) && (Inv.MaxDesireability/50 > BestWeight)
                && (Inv.Location.Z < Location.Z + MaxStepHeight + CollisionHeight) && CanPickup(Inv) )
            {
                NewWeight = inv.BotDesireability(self)/VSize(Inv.Location - Location);
                if ( NewWeight > BestWeight )
                {
                    BestWeight = NewWeight;
                    BestInv = Inv;
                    MoveTarget = BestInv;
                }
            }

        if ( BestInv != None )
            bCanReach = ActorReachable(BestInv);
        else
            bCanReach = false;

        if ( bCanReach )
        {
            MoveTarget = BestInv;
            return;
        }
        else if ( KnowPath != None )
        {
            MoveTarget = KnowPath;
            return;
        }

        if ( Level.Game.IsA('RB_DeathMatch') && RB_DeathMatch(Level.Game).OneOnOne() )
        {
            bMatchTargeting = UsesMatchTargeting();
            if (((bMatchTargeting && IsMatchOpponent(Pawn(RoamTarget)))
                || (!bMatchTargeting && PlayerPawn(RoamTarget) != None)) && !LineOfSightTo(RoamTarget))
            {
                BestPath = FindPathToward(RoamTarget,,true);

                if ( BestPath != None )
                {
                    MoveTarget = BestPath;
                    return;
                }
            }
            else
            {
            for ( P=Level.PawnList; P!=None; P=P.NextPawn )
                if (((bMatchTargeting && IsMatchOpponent(P))
                    || (!bMatchTargeting && P.bIsPlayer && P.IsA('PlayerPawn')))
                    && (VSize(P.Location - Location) > 1500 || !LineOfSightTo(P)))
                {
                    BestPath = FindPathToward(P,,true);

                    if ( BestPath != None )
                    {

                        RoamTarget = P;
                        MoveTarget = BestPath;
                        return;
                    }
                }
            }
        }

        if ( RoamTarget == None )
        {
            i = 0;
            for ( N=Level.NavigationPointList; N!=None; N=N.NextNavigationPoint )
                if ( N.IsA('InventorySpot') )
                {

                    i++;
                    if ( (RoamTarget == None) || (Rand(i) == 0) )
                        RoamTarget = N;
                }
        }

        if ( RoamTarget != None )
        {
            if ( ActorReachable(RoamTarget) )
            {

                MoveTarget = RoamTarget;
                RoamTarget = None;
                if ( VSize(MoveTarget.Location - Location) > 2 * CollisionRadius )
                    return;
            }
            else
            {

                BestPath = FindPathToward(RoamTarget,,true);
                if ( BestPath != None )
                {
                    MoveTarget = BestPath;
                    return;
                }
                else
                    RoamTarget = None;
            }
        }

        GotoState('Wandering', 'Wander');
    }

    function PickWaypoint()
    {
        local int numpaths, numpaths2, i, j;
        local NavigationPoint dest, dest2, closest;
        local float closestdist, dist;

        if (NavigationPoint(CurrentPoint) != None)
        {
            numpaths = NavigationPoint(CurrentPoint).NumPaths();
            closest = NavigationPoint(CurrentPoint);
            closestdist = VSize(Enemy.Location - CurrentPoint.Location);
            for (i=0; i<numpaths; i++)
            {

                dest = NavigationPoint(NavigationPoint(CurrentPoint).PathEndPoint(i));
                if (dest != None)
                {
                    dist = VSize(Enemy.Location - dest.Location);
                    if (dist < closestdist)
                    {
                        closestdist = dist;
                        closest = dest;
                    }

                    numpaths2 = dest.NumPaths();
                    for (j=0; j<numpaths2; j++)
                    {
                        dest2 = NavigationPoint(dest.PathEndPoint(j));
                        if (dest2!=None)
                        {
                            dist = VSize(Enemy.Location - dest2.Location);
                            if (dist < closestdist)
                            {
                                closestdist = dist;
                                closest = dest;
                            }
                        }
                    }
                }
            }
            OrderObject = closest;
        }
    }

    function BigJump(Actor JumpDest)
    {
        SetPhysics(PHYS_Falling);
        if ( JumpDest.IsA('LiftCenter') )
        {
            SetJumpSpeed();
            PlayJumping(DEFAULT_TWEEN);

        }
        else
            Return;
        SetFall();
    }

Begin:

    UseRunePowerup();
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }

Roam:
    PickDestination();

Path:
    PickDestination();

    LookToward(MoveTarget.Location);

    if (AngleTo(MoveTarget.Location) > ANGLE_45)
    {
        DesiredRotation.Yaw = Rotator(MoveTarget.Location - Location).Yaw;
        PlayTurning();
        FinishAnim();
    }

    TweenToMoving(0.15);
    WaitForLanding();
    FinishAnim();
    PlayMoving();
    StopLookingToward();

Moving:
    MoveToward(MoveTarget, MovementSpeed);

    if ((!bGlider) &&
        MaxStopWait > 0 &&
        NavigationPoint(MoveTarget) != None &&
        NavigationPoint(MoveTarget).NumPaths() > 2 &&
        NavigationPoint(MoveTarget) != LastNodeVisited)
    {
        Acceleration = vect(0,0,0);
        TweenToWaiting(0.3);
        FinishAnim();

        lookindex = 0;
        while (lookIndex < NavigationPoint(MoveTarget).NumPaths())
        {
            PlayWaiting();
            LookToward(NavigationPoint(MoveTarget).PathEndPoint(lookIndex).Location);
            lookIndex++;
            Sleep(RandRange(MinStopWait, MaxStopWait));
            FinishAnim();
        }
    }

    LastNodeVisited = NavigationPoint(MoveTarget);

    if (MoveTarget != OrderObject)
        Goto('Path');
    else
    {
        SoundChance(RoamSound, 1.0);
        Goto('Roam');
    }

AdjustFromWall:
    StrafeTo(Destination, Focus);
    Destination = Focus;
    Goto('Moving');
}

State Fighting
{
ignores EnemyAcquired;

    function BeginState()
    {
        bAvoidLedges = true;
        LookAt(Enemy);
        SetTimer(0.1, true);
    }

    function EndState()
    {
        bAvoidLedges = false;

        bSwingingHigh = false;
        bSwingingLow  = false;

        if(Weapon != None)
        {
            Weapon.FinishAttack();
            Weapon.DisableSwipeTrail();
        }

        LookAt(None);
        SetTimer(0, false);
    }

    function AmbientSoundTimer()
    {
        PlayAmbientFightSound();
    }

    function bool BlockRatherThanDodge()
    {
        if (Shield == None)
            return false;

        if (EnemyIncidence != INC_FRONT)
            return false;

        return FRand() < BlockChance * (0.42 + 0.4 * CombatExperience());
    }

    function bool CheckStrafeLeft()
    {
        local vector HitLocation, HitNormal;
        local vector extent, end;

        extent.X = CollisionRadius;
        extent.Y = CollisionRadius;
        extent.Z = CollisionHeight * 0.5;

        CalcStrafePosition();

        end = Normal(Destination - Location) * 75;

        if(Trace(HitLocation, HitNormal, end, Location, true, extent) == None)
            return(true);
        else
            return(false);
    }

    function bool CheckStrafeRight()
    {
        local vector HitLocation, HitNormal;
        local vector extent, end;

        extent.X = CollisionRadius;
        extent.Y = CollisionRadius;
        extent.Z = CollisionHeight * 0.5;

        CalcStrafePosition2();

        end = Normal(Destination - Location) * 75;

        if(Trace(HitLocation, HitNormal, end, Location, true, extent) == None)
            return(true);
        else
            return(false);
    }

    function Timer()
    {
        if (!ValidEnemy())
        {
            GotoState('Charging', 'ResumeFromFighting');
            return;
        }
        GetEnemyProximity();

        LastAction = AttackAction;

        if(EnemyMovement == MOVE_STRAFE_LEFT && FRand() < 0.7 && CheckStrafeLeft())
        {
            AttackAction = AA_STRAFE_LEFT;
        }
        else if(EnemyMovement == MOVE_STRAFE_RIGHT && FRand() < 0.7 && CheckStrafeRight())
        {
            AttackAction = AA_STRAFE_RIGHT;
        }
        else if(EnemyMovement == MOVE_STANDING && FRand() < 0.85)
        {
            AttackAction = AA_LUNGE;
        }
        else if(FRand() < 0.75)
        {
            if(FRand() < 0.5 && LastAction != AA_STRAFE_RIGHT || LastAction == AA_STRAFE_LEFT
                && CheckStrafeLeft())
            {
                AttackAction = AA_STRAFE_LEFT;
            }
            else if(LastAction != AA_STRAFE_LEFT || LastAction == AA_STRAFE_RIGHT && CheckStrafeRight())
            {
                AttackAction = AA_STRAFE_RIGHT;
            }
            else
            {
                AttackAction = AA_WAIT;
            }
        }
        else
        {
            AttackAction = AA_WAIT;
        }
        if (ShouldDefend())
        {
            GotoState('Fighting', 'Defend');
        }
    }

    function bool ShouldDefend()
    {
        return (FRand() > FightOrDefend && InDangerFromAttack());
    }

    function bool InDangerFromAttack()
    {
        if ((!Enemy.bSwingingHigh) && (!Enemy.bSwingingLow))
            return false;

        LastEnemySwing = Level.TimeSeconds;
        GetEnemyProximity();

        if (EnemyDist>CollisionRadius+Enemy.CollisionRadius+Enemy.MeleeRange)
            return false;

        return (EnemyVertical==VERT_LEVEL && EnemyFacing==FACE_FRONT);
    }

    function CalcStrafePosition()
    {
        local vector V;
        local rotator R;
        local vector temp;

        if(Enemy == None)
        {
            Destination = Location;
            return;
        }
        V = Location - Enemy.Location;
        R = rotator(V);

        R.Yaw += 2000;

        temp = Enemy.Location;
        temp.Z = Location.Z;

        Destination = temp + vector(R) * CombatRange;
    }

    function CalcStrafePosition2()
    {
        local vector V;
        local rotator R;
        local vector temp;

        if(Enemy == None)
        {
            Destination = Location;
            return;
        }
        V = Location - Enemy.Location;
        R = rotator(V);

        R.Yaw -= 2000;

        temp = Enemy.Location;
        temp.Z = Location.Z;

        Destination = temp + vector(R) * CombatRange;
    }

    function DoStow()
    {
        if(Weapon != None && Weapon.MeleeType == MELEE_NON_STOW)
        {
            DropWeapon();
            Weapon = None;
            return;
        }

        Weapon = StowWeapon;

        switch(Weapon.MeleeType)
        {
        case MELEE_SWORD:
            DetachActorFromJoint(JointNamed('attatch_sword'));
            break;
        case MELEE_AXE:
            DetachActorFromJoint(JointNamed('attach_axe'));
            break;
        case MELEE_AXE:
            DetachActorFromJoint(JointNamed('attach_hammer'));
            break;
        case MELEE_NON_STOW:
            DropWeapon();
            break;
        }

        AttachActorToJoint(Weapon, JointNamed(WeaponJoint));
        Weapon.GotoState('Active');
        StowWeapon = None;
    }

    function UseRunePowerup()
    {
        global.UseRunePowerup();
    }

Begin:

    UseRunePowerup();
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }

    if(Enemy == None)
        Goto('BackFromSubState');

    Acceleration = vect(0,0,0);

    DesiredRotation.Yaw = rotator(Enemy.Location-Location).Yaw;

    if(Weapon != None && Weapon.MeleeType == MELEE_NON_STOW && StowWeapon != None)
    {
        PlayAnim('IDL_ALL_drop1_AA0S', 1.0, DEFAULT_TWEEN);
        FinishAnim();
    }

    if(Weapon == None && StowWeapon != None)
    {
        switch(StowWeapon.MeleeType)
        {
        case MELEE_SWORD:
            PlayAnim('IDL_ALL_sstow1_AA0S', 1.0, DEFAULT_TWEEN);
            break;
        case MELEE_AXE:
            PlayAnim('IDL_ALL_xstow1_AA0S', 1.0, DEFAULT_TWEEN);
            break;
        case MELEE_HAMMER:
            PlayAnim('IDL_ALL_hstow1_AA0S', 1.0, DEFAULT_TWEEN);
            break;
        }
        FinishAnim();
    }

Fight:
    if(!ValidEnemy())
        Goto('BackFromSubState');

    UseRunePowerup();
    GetEnemyProximity();

    if(Weapon == None)
        SwitchBackToSword();

    if (!CanAttackInReach())
        GotoState('Charging', 'ResumeFromFighting');
    if (!CanAttackInReach(true))
    {
        TurnToward(Enemy);
        if (!CanAttackInReach(true))
            GotoState('Charging', 'ResumeFromFighting');
    }

    if(Weapon != None)
    {
        Sleep(CombatReactionDelay());
        if (!CanAttackInReach(true) || Weapon == None)
            GotoState('Charging', 'ResumeFromFighting');
        if (InDangerFromAttack() && FRand() < 0.38 + 0.45 * CombatExperience())
            Goto('Defend');
        if (PlanCombatStep())
        {
            if (CombatTemperament > 0.55 && CombatExperience() > 0.4)
            {
                TweenToMeleeHigh(0.08);
                Sleep(0.12);
                if (!ValidEnemy())
                    GotoState('Charging', 'ResumeFromFighting');
            }
            PlayMoving();
            bStopMoveIfCombatRange = false;
            ActivateShield(true);
            StrafeFacing(CombatStep, Enemy);
            ActivateShield(false);
            bStopMoveIfCombatRange = default.bStopMoveIfCombatRange;
            Sleep(0.10 + CombatTemperament * 0.12);
        }
        else
        {
            WeaponActivate();
            Weapon.EnableSwipeTrail();

            PlayAnim(Weapon.A_AttackStandA, 1.0, 0.1);
            FinishAnim();

            if(Weapon != None && !bHeadBallHunt && CanAttackInReach(true)
                && Weapon.A_AttackStandB != 'None'
                && FRand() < 0.30 + 0.28 * CombatExperience() + (1 - CombatTemperament) * 0.13)
            {
                ClearSwipeArray();
                PlayAnim(Weapon.A_AttackStandB, 1.0, 0.01);
                if(Enemy != None)
                    TurnToward(Enemy);
                FinishAnim();

                WeaponDeactivate();

                if(Weapon != None && Weapon.A_AttackStandBReturn != 'None')
                {
                    PlayAnim(Weapon.A_AttackStandBReturn, 1.0, 0.1);
                    FinishAnim();
                }
            }
            else
            {
                WeaponDeactivate();

                if(Weapon != None && Weapon.A_AttackStandAReturn != 'None')
                {
                    PlayAnim(Weapon.A_AttackStandAReturn, 1.0, 0.1);
                    FinishAnim();
                }
            }

            if(Weapon != None)
                Weapon.DisableSwipeTrail();
        }

        Sleep(TimeBetweenAttacks + (1 - CombatExperience()) * 0.16 + CombatTemperament * 0.08);
    }
    if(CanAttackInReach())
        Goto('Begin');
    GotoState('Charging', 'ResumeFromFighting');

Defend:
    if (!ValidEnemy())
        GotoState('Charging', 'ResumeFromFighting');
    if (BlockRatherThanDodge())
    {
        Disable('Timer');
        if (FRand() < 0.5)
        {
            ActivateShield(true);
            PlayBlockHigh(0.1);
            Sleep(RandRange(0.28, 0.65));
            FinishAnim();
            ActivateShield(false);
        }
        else
        {
            ActivateShield(true);
            PlayBlockLow(0.1);
            Sleep(RandRange(0.28, 0.65));
            FinishAnim();
            ActivateShield(false);
        }
        Enable('Timer');
    }
    else
    {
        switch(EnemyIncidence)
        {
        case INC_RIGHT:
            GotoState('DodgeLeft');
            break;
        case INC_LEFT:
            if (FRand() < 0.5)
                GotoState('DodgeRight');
            else
                GotoState('DodgeBack');
            break;
        case INC_FRONT:
            if (FRand() < 0.5)
                GotoState('DodgeLeft');
            else
                GotoState('DodgeBack');
            break;
        case INC_BACK:
            if (FRand() < 0.5)
                GotoState('DodgeForward');
            else if (FRand() < 0.5)
                GotoState('DodgeLeft');
            else
                GotoState('DodgeRight');
            break;
        }
    }

BackFromSubState:
    GotoState('Charging', 'ResumeFromFighting');
}

function Breath()
{
    local int joint;
    local vector l;

    if (++breathcounter > 1)
    {
        breathcounter = 0;
        OpenMouth(0.5, 0.5);

        if (HeadRegion.Zone.bWaterZone)
        {

            joint = JointNamed('jaw');
            if (joint != 0)
            {
                l = GetJointPos(joint);
                if(FRand() < 0.3)
                {
                    Spawn(class'BubbleSystemOneShot',,, l,);
                }
            }
        }
        else
        {
            PlaySound(BreathSound, SLOT_Interface,,,, 1.0 + FRand()*0.2-0.1);
        }
    }
    else
    {
        OpenMouth(0.0, 0.3);
    }
}

function int BodyPartForJoint(int joint)
{
    switch(joint)
    {
        case 24:                    return BODYPART_LARM1;
        case 31:                    return BODYPART_RARM1;
        case 6:  case 7:            return BODYPART_RLEG1;
        case 2:  case 3:            return BODYPART_LLEG1;
        case 17:                    return BODYPART_HEAD;
        case 11:                    return BODYPART_TORSO;
        default:                    return BODYPART_BODY;
    }
}

function int BodyPartForPolyGroup(int polygroup)
{
    return BODYPART_BODY;
}

function bool BodyPartSeverable(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_HEAD:
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return true;
    }
    return false;
}

function bool BodyPartCritical(int BodyPart)
{
    return (BodyPart == BODYPART_HEAD);
}

function ApplyGoreCap(int BodyPart)
{
}

function LimbSevered(int BodyPart, vector Momentum)
{
    local int joint;
    local actor part;
    local vector X,Y,Z,pos;
    local class<actor> partclass;

    ApplyGoreCap(BodyPart);
    partclass = SeveredLimbClass(BodyPart);

    part = None;
    switch(BodyPart)
    {
        case BODYPART_HEAD:
            joint = JointNamed('head');
            pos = GetJointPos(joint);
            part = Spawn(partclass,,, pos, Rotation);
            if(part != None)
            {
                part.Velocity = 0.75 * (momentum / Mass) + vect(0, 0, 300);
                part.GotoState('Drop');
            }
            part = Spawn(class'BloodSpurt', self,, pos, Rotation);
            if(part != None)
            {
                AttachActorToJoint(part, joint);
            }
            break;
        case BODYPART_LARM1:
            joint = JointNamed('lshoulda');
            pos = GetJointPos(joint);
            part = Spawn(partclass,,, pos, Rotation);
            if(part != None)
            {
                part.Velocity = Y * 100 + vect(0, 0, 175);
                part.GotoState('Drop');
            }
            part = Spawn(class'BloodSpurt', self,, pos, Rotation);
            if(part != None)
            {
                AttachActorToJoint(part, joint);
            }
            break;
        case BODYPART_RARM1:
            joint = JointNamed('rshoulda');
            pos = GetJointPos(joint);
            part = Spawn(partclass,,, pos, Rotation);
            if(part != None)
            {
                part.Velocity = Y * 100 + vect(0, 0, 175);
                part.GotoState('Drop');
            }
            part = Spawn(class'BloodSpurt', self,, pos, Rotation);
            if(part != None)
            {
                AttachActorToJoint(part, joint);
            }
            break;
    }
}

function MakeTwitchable()
{
    local int j;

    for (j=0; j<NumJoints(); j++)
    {
        if ((JointFlags[j] & JOINT_FLAG_COLLISION)==0)
            continue;

        switch(j)
        {
            case 11: case 2: case 6:
                break;
            default:
                JointFlags[j] = JointFlags[j] | JOINT_FLAG_ACCELERATIVE;

                break;
        }
    }
}

function bool InCombatRange(Actor Other)
{
    if(Other == None)
        return(false);

    return (VSize(Location - Other.Location) < CollisionRadius + Other.CollisionRadius + CombatRange);
}

function PlayWaiting(optional float tween)
{
    if(Weapon != None)
    {
        LoopAnim(Weapon.A_Idle, RandRange(0.8, 1.2), 0.2);
    }
    else
    {
        LoopAnim('neutral_idle', RandRange(0.8, 1.2), 0.2);
    }
}

function PlayMeleeHigh(optional float tween)
{
    if(Weapon != None)
    {
        PlayAnim(Weapon.A_AttackA, 1.0, tween);
    }
}
function PlayMeleeLow(optional float tween)
{
    if(Weapon==None)                            PlayAnim  ('swipe',     1.0, tween);
    else                                        PlayAnim  ('attackb',   1.0, tween);
}

function PlayTurning(optional float tween)
{
    if(Weapon != None)
        LoopAnim(Weapon.A_Idle, 1.0, tween);
    else
        LoopAnim('neutral_idle', 1.0, tween);
}

function PlayThrowing(optional float tween)   { PlayAnim('throwA',    1.0, tween); }
function PlayTaunting(optional float tween)   { PlayAnim('s3_taunt', 1.0, tween); }
function PlayInAir(optional float tween)
{
    local name anim;

    if(Weapon != None && Weapon.A_Jump != '')
        anim = Weapon.A_Jump;
    else
        anim = 'MOV_ALL_jump1_AA0S';

    PlayAnim(anim, 1.0, 0.1);
}

function PlayBlockHigh(optional float tween)  { LoopAnim  ('blocklow',  1.0, tween);   }
function PlayBlockLow(optional float tween)   { LoopAnim  ('blocklow',  1.0, tween);   }

function PlayFrontHit(float tweentime)
{
    if(Weapon == None)
    {
        PlayAnim('n_painFront', 1.0, 0.1);
    }
    else
    {
        PlayAnim(Weapon.A_PainFront, 1.0, 0.1);
    }
}

function PlayBackHit(float tweentime)
{
    if(Weapon == None)
    {
        PlayAnim('n_painBack', 1.0, 0.1);
    }
    else
    {
        PlayAnim(Weapon.A_PainBack, 1.0, 0.1);
    }
}

function PlayLeftHit(float tweentime)         { PlayAnim('S1_painLeft', 1.0, 0.08); }
function PlayRightHit(float tweentime)         { PlayAnim('S1_painRight', 1.0, 0.08); }

function PlaySkewerDeath(name DamageType)     { PlayAnim  ('deathb', 1.0, DEFAULT_TWEEN);   }
function PlayDeath(name DamageType)
{
    local name anim;

    if(DamageType == 'decapitated')
        PlayAnim('DeathH', 1.0, DEFAULT_TWEEN);
    if(DamageType == 'fire')
        PlayAnim('DeathF', 1.0, DEFAULT_TWEEN);
    else
    {
        anim = 'DTH_ALL_death1_AN0N';

        switch(RandRange(0, 5))
        {
        case 0:
            anim = 'DTH_ALL_death1_AN0N';
            break;
        case 1:
            anim = 'DeathH';
            break;
        case 2:
            anim = 'DeathL';
            break;
        case 3:
            anim = 'DeathB';
            break;
        case 4:
            anim = 'DeathKnockback';
            break;
        default:
            anim = 'DTH_ALL_death1_AN0N';
            break;
        }

        PlayAnim(anim, 1.0, DEFAULT_TWEEN);
    }
}

function PlayBackDeath(name DamageType)
{
    local name anim;

    if(FRand() < 0.25)
        anim = 'DeathH';
    else
        anim  = 'DeathFront';

    PlayAnim(anim, 1.0, 0.1);
    if(AnimProxy != None)
        AnimProxy.PlayAnim(anim, 1.0, 0.1);
}

function TweenToWaiting(float time)
{
    if(Weapon != None)
        TweenAnim(Weapon.A_Idle, time);
    else
        LoopAnim('neutral_idle', time);
}

function TweenToMoving(float time)
{
    if(Weapon != None)
        TweenAnim(Weapon.A_Forward, time);
    else
        TweenAnim('MOV_ALL_run1_AA0N', time);
}

function TweenToTurning(float time)
{
    if(Weapon != None)
        TweenAnim(Weapon.A_Idle, time);
    else
        TweenAnim('neutral_idle', time);
}

function TweenToJumping(float time)           { TweenAnim ('MOV_ALL_jump1_AA0S', time); }
function TweenToMeleeHigh(float time)
{
}
function TweenToMeleeLow(float time)
{
}
function TweenToThrowing(float time)          { TweenAnim ('throwA',    time);         }

function DoStow()
{
    if(Weapon != None && Weapon.MeleeType == MELEE_NON_STOW)
    {
        DropWeapon();
        Weapon = None;
        return;
    }

    Weapon = StowWeapon;

    switch(Weapon.MeleeType)
    {
    case MELEE_SWORD:
        DetachActorFromJoint(JointNamed('attatch_sword'));
        break;
    case MELEE_AXE:
        DetachActorFromJoint(JointNamed('attach_axe'));
        break;
    case MELEE_AXE:
        DetachActorFromJoint(JointNamed('attach_hammer'));
        break;
    case MELEE_NON_STOW:
        DropWeapon();
        break;
    }

    AttachActorToJoint(Weapon, JointNamed(WeaponJoint));
    Weapon.GotoState('Active');
    StowWeapon = None;
}

state() Crucified
{
ignores AddVelocity;

    function BeginState()
    {
        SetPhysics(PHYS_None);
    }

    function bool CanPickup(Inventory item)
    {
        return false;
    }

    function bool CanGotoPainState()
    {
        return(false);
    }

    function bool JointDamaged(int damage, pawn EventInstigator, vector HitLoc, vector Momentum, name DamageType, int joint)
    {
        if (Health > 10)
        {
            Health -= damage;
            GotoState('Crucified', 'InPain');
        }
        else
        {
            Health -= damage;
            if (Health <= 0)
            {
                Health = 1;
                if (damage > 10)
                {
                    return Super.JointDamaged(1000, EventInstigator, HitLoc, Momentum, 'gibbed', 0);
                }
                else
                {
                    return true;
                }
            }
        }

        return false;
    }

    function EndState()
    {
        SetMovementPhysics();
    }

    function bool BodyPartCritical(int BodyPart)
    {
        return true;
    }

InPain:
    switch(CrucifiedAnim)
    {
        case 'CrucifiedAIdle':
            PlayAnim('CrucifiedAPain', 1.0, 0.1);
            FinishAnim();
            break;
        case 'CrucifiedBIdle':
            PlayAnim('CrucifiedBPain', 1.0, 0.1);
            FinishAnim();
            break;
        case 'CrucifiedC':
            break;
    }
    if (Health > 10)
        Goto('Concious');

Unconcious:
    switch(CrucifiedAnim)
    {
        case 'CrucifiedAIdle':
            PlayAnim('CrucifiedA', 1.0, 0.4);
            break;
        case 'CrucifiedBIdle':
            PlayAnim('CrucifiedB', 1.0, 0.4);
            break;
        case 'CrucifiedC':
            break;
    }
    Goto('Idle');

Begin:
Concious:
    LoopAnim(CrucifiedAnim, 1.0, 0.1);

Idle:
}

function AttackBuddy()
{
    local Pawn V;

    foreach AllActors(class'Pawn', V)
    {
        if(V != self && V.Health > 0 && !V.IsA('PlayerPawn'))
        {
            SetEnemy(V);
            return;
        }
    }
}

function Bump(Actor Other)
{
    if(Other.IsA('Keg') || Other.IsA('Stool') || Other.IsA('Bucket'))
    {
        UseActor = Other;

        if(Other.Location.Z < Location.Z || Weapon == None)
        {
            PlayUninterruptedAnim(UseActor.GetUseAnim());
        }
    }
    else
    {
        Super.Bump(Other);
    }
}

simulated function Debug(Canvas canvas, int mode)
{
    local vector offset;

    Super.Debug(canvas, mode);

    Canvas.DrawText("   DarkViking:");
    Canvas.CurY -= 8;
    Canvas.DrawText("   PreUninterrupt: " $ PreUninterrupedState);
    Canvas.CurY -= 8;
    Canvas.DrawText("   NextOrder/Tag: " $ NextState@NextLabel);
    Canvas.CurY -= 8;
    Canvas.DrawText("   Enemy String: " $ EnemyStr);
    EnemyStr = "None";

    Canvas.CurY -= 8;
    if(EnemyFacing == FACE_FRONT)
    {
        Canvas.DrawText("   Enemy Facing:  FRONT");
    }
    else if(EnemyFacing == FACE_BACK)
    {
        Canvas.DrawText("   Enemy Facing:  BACK");
    }
    else
    {
        Canvas.DrawText("   Enemy Facing:  SIDE");
    }

    Canvas.CurY -= 8;
    if(EnemyVertical == VERT_ABOVE)
    {
        Canvas.DrawText("   Enemy Vertical:  ABOVE");
    }
    else if(EnemyVertical == VERT_BELOW)
    {
        Canvas.DrawText("   Enemy Vertical:  BELOW");
    }
    else
    {
        Canvas.DrawText("   Enemy Vertical:  LEVEL");
    }

    Canvas.CurY -= 8;
    if(EnemyMovement == MOVE_CLOSER)
    {
        Canvas.DrawText("   Enemy Movement:  CLOSER");
    }
    else if(EnemyMovement == MOVE_FARTHER)
    {
        Canvas.DrawText("   Enemy Movement:  FARTHER");
    }
    else if(EnemyMovement == MOVE_STRAFE_LEFT)
    {
        Canvas.DrawText("   Enemy Movement:  STRAFE_LEFT");
    }
    else if(EnemyMovement == MOVE_STRAFE_RIGHT)
    {
        Canvas.DrawText("   Enemy Movement:  STRAFE_RIGHT");
    }
    else
    {
        Canvas.DrawText("   Enemy Movement:  STANDING");
    }

    Canvas.CurY -= 8;
    Canvas.DrawText("   AttackAction:  " $ AttackAction);

    offset = Destination;
    Canvas.DrawLine3D(offset + vect(10, 0, 0), offset + vect(-10, 0, 0), 255, 0, 0);
    Canvas.DrawLine3D(offset + vect(0, 10, 0), offset + vect(0, -10, 0), 255, 0, 0);
    Canvas.DrawLine3D(offset + vect(0, 0, 10), offset+ vect(0, 0, -10), 255, 0, 0);

}

function bool ConsiderInventoryRoute(inventory Inv, float Weight)
{
    return true;
}

State Hunting
{
ignores EnemyNotVisible;

    function BeginState()
    {
        bHurrying = true;
        UpdateMovementSpeed();
        bAvoidLedges = true;
    }

    function EndState()
    {
        bHunting = false;
        bAvoidLedges = false;
        if ( JumpZ > 0 )
            bCanJump = true;
    }

    function HearNoise(float Loudness, Actor NoiseMaker)
    {
        SetEnemy(NoiseMaker.instigator);
    }

    function bool SetEnemy(Actor NewEnemy)
    {
        local float rnd;

        if (Global.SetEnemy(NewEnemy))
        {
            rnd = FRand();
            DesiredRotation = Rotator(Enemy.Location - Location);
            if ( Health > 60*FRand() )
                GotoState('Charging');
            else
                GotoState('Fighting');
            return true;
        }
        return false;
    }

    function HitWall(vector HitNormal, actor Wall)
    {
        global.HitWall(HitNormal, Wall);
        if (Physics == PHYS_Falling)
            return;
        if ( Wall.IsA('Mover') && Mover(Wall).HandleDoor(self) )
        {
            GotoState('Hunting', 'SpecialNavig');
            return;
        }
        Focus = Destination;
        if (PickWallAdjust())
            GotoState('Hunting', 'AdjustFromWall');
        else
            MoveTimer = -1.0;
    }

    function MayFall()
    {
        bCanJump = true;
    }

    function Landed(vector HitNormal, actor HitActor)
    {
        Super.Landed(HitNormal, HitActor);
    }

    function bool ConsiderInventoryRoute(inventory Inv, float Weight)
    {
        local bool success;
        local vector pickdir, collSpec, minDest, HitLocation, HitNormal;
        local Actor HitActor;

        pickdir = Inv.Location - Location;
        if ( Physics == PHYS_Walking )
            pickDir.Z = 0;
        pickDir = Normal(PickDir);

        collSpec.X = CollisionRadius;
        collSpec.Y = CollisionRadius;
        collSpec.Z = FMax(6, CollisionHeight - 18);

        minDest = Location + FMin(160.0, 3*CollisionRadius) * pickDir;
        HitActor = Trace(HitLocation, HitNormal, minDest, Location, false, collSpec);
        if (HitActor == None)
        {
            success = (Physics != PHYS_Walking);
            if ( !success )
            {
                collSpec.X = FMin(14, 0.5 * CollisionRadius);
                collSpec.Y = collSpec.X;
                HitActor = Trace(HitLocation, HitNormal, minDest - (18 + MaxStepHeight) * vect(0,0,1), minDest, false, collSpec);
                success = (HitActor != None);
            }
            if ( success )
            {
                MoveTarget = Inv;
                return true;
            }
        }

        return false;
    }

    function PickDestination()
    {
        local inventory Inv, BestInv, SecondInv;
        local float Bestweight, NewWeight, MaxDist, SecondWeight;
        local NavigationPoint path;
        local actor HitActor;
        local vector HitNormal, HitLocation, nextSpot, ViewSpot;
        local float posZ, elapsed;
        local bool bCanSeeLastSeen;

        HuntTime = 9999;

        if ( !ValidEnemy() )
        {
            GotoState('GoingHome');
            return;
        }

        bAvoidLedges = false;
        elapsed = Level.TimeSeconds - HuntStartTime;
        if ( elapsed > HuntTime )
        {
            GotoState('GoingHome');
            return;
        }

        if ( HuntDistance > 0 && VSize(HomeBase-Location)>HuntDistance)
        {
            GotoState('GoingHome');
            return;
        }

        if ( Level.TimeSeconds - LastInvFind > 0.9)
        {
            LastInvFind = Level.TimeSeconds;

            foreach visiblecollidingactors(class'Inventory', Inv, 600)
                if ( Inv.IsInState('Pickup') && (Inv.Location.Z < Location.Z + MaxStepHeight + CollisionHeight) && CanPickup(Inv) )
                {
                    SecondInv = BestInv;
                    BestInv = Inv;
                    MoveTarget = BestInv;
                    Return;
                }

        }

        numHuntPaths++;
        if ( JumpZ > 0 )
            bCanJump = true;

        if ( ActorReachable(Enemy) )
        {

            Destination = Enemy.Location;
            MoveTarget = None;
            return;
        }

        ViewSpot = Location + EyeHeight * vect(0,0,1);
        bCanSeeLastSeen = false;
        if ( intelligence > BRAINS_Reptile )
        {

            HitActor = Trace(HitLocation, HitNormal, LastSeenPos, ViewSpot, false);
            bCanSeeLastSeen = (HitActor == None);
            if ( bCanSeeLastSeen )
            {
                HitActor = Trace(HitLocation, HitNormal, LastSeenPos, Enemy.Location, false);
                bHunting = (HitActor != None);
            }
            else
                bHunting = true;
            if ( FindBestPathToward(Enemy) )
            {
                teststring = "found a path toward";
                return;
            }
        }

        MoveTarget = None;
        if ( bFromWall )
        {

            teststring = "From Wall";
            bFromWall = false;
            if ( !PickWallAdjust() )
            {
                teststring = "Couldnt wall adjust";
                MoveTarget = FindRandomDest();
                if (MoveTarget != None)
                    Destination = MoveTarget.Location;
            }
            return;
        }

        bFrustrated = true;
        teststring = "resorting to last seen";
        bAvoidLedges = ( (CollisionRadius > 42) && (Intelligence < BRAINS_Human) );
        posZ = LastSeenPos.Z + CollisionHeight - Enemy.CollisionHeight;
        nextSpot = LastSeenPos - Normal(Enemy.Location - Enemy.OldLocation) * CollisionRadius;
        nextSpot.Z = posZ;
        HitActor = Trace(HitLocation, HitNormal, nextSpot , ViewSpot, false);
        if ( HitActor == None )
            Destination = nextSpot;
        else if ( bCanSeeLastSeen )
            Destination = LastSeenPos;
        else
        {
            Destination = LastSeenPos;
            HitActor = Trace(HitLocation, HitNormal, LastSeenPos , ViewSpot, false);
            if ( HitActor != None )
            {

                if ( PickWallAdjust() || FindViewSpot() )
                    GotoState('Hunting', 'AdjustFromWall');
                else
                {
                    teststring = "Could not wall adjust";
                    MoveTarget = FindRandomDest();
                    if (MoveTarget != None)
                        Destination = MoveTarget.Location;
                    return;
                }
            }
        }
        LastSeenPos = Enemy.Location;
    }

    function bool FindViewSpot()
    {
        local vector X,Y,Z, HitLocation, HitNormal;
        local actor HitActor;
        local bool bAlwaysTry;

        GetAxes(Rotation,X,Y,Z);

        bAlwaysTry = bFrustrated;
        bFrustrated = false;

        HitActor = Trace(HitLocation, HitNormal, Enemy.Location, Location + 2 * Y * CollisionRadius, false);
        if ( HitActor == None )
        {
            Destination = Location + 2.5 * Y * CollisionRadius;
            return true;
        }

        HitActor = Trace(HitLocation, HitNormal, Enemy.Location, Location - 2 * Y * CollisionRadius, false);
        if ( HitActor == None )
        {
            Destination = Location - 2.5 * Y * CollisionRadius;
            return true;
        }
        if ( bAlwaysTry )
        {
            if ( FRand() < 0.5 )
                Destination = Location - 2.5 * Y * CollisionRadius;
            else
                Destination = Location - 2.5 * Y * CollisionRadius;
            return true;
        }

        return false;
    }

    function LookAtEndPoint(int index)
    {
        local actor endpoint;

        endpoint = NavigationPoint(MoveTarget).PathEndPoint(index);
        LookToward(endpoint.Location);
    }

AdjustFromWall:
    PlayMoving();
    StrafeTo(Destination, Focus);
    Destination = Focus;
    if ( MoveTarget != None )
        Goto('SpecialNavig');
    else
        Goto('Follow');

Begin:

    UseRunePowerup();
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }
    Acceleration=vect(0,0,0);

Hunt:
    numHuntPaths = 0;
    HuntStartTime = Level.TimeSeconds;

AfterFall:
    TweenToMoving(0.15);
    bFromWall = false;
    FinishAnim();

Follow:
    WaitForLanding();
    if ( CanSee(Enemy) )
        SetEnemy(Enemy);
    PickDestination();

    if (!bMoveWhenUnreachable)
    {

        if (MoveTarget == None)
        {
            if (!pointReachable(Destination))
            {

                teststring2 = string(destination)@"failed pointReachable";
                GotoState('StakeOut');
            }
        }
        else
        {
            if (!actorReachable(MoveTarget))
            {

                teststring2 = MoveTarget.Name@"failed actorReachable";
                GotoState('StakeOut');
            }
        }
    }

    LookToward(Destination);

    if (AngleTo(Destination) > ANGLE_45)
    {
        DesiredRotation.Yaw = Rotator(Destination - Location).Yaw;
        PlayTurning();
        FinishAnim();
    }

    TweenToMoving(0.15);
    WaitForLanding();
    FinishAnim();
    PlayMoving();
    StopLookingToward();

SpecialNavig:
    if (MoveTarget == None)
    {

        MoveTo(Destination, MovementSpeed);
    }
    else
    {

        MoveToward(MoveTarget, MovementSpeed*1.3);

        if ((!bGlider) &&
            MaxStopWait > 0 &&
            NavigationPoint(MoveTarget) != None &&
            NavigationPoint(MoveTarget).NumPaths() > 2 &&
            NavigationPoint(MoveTarget) != LastNodeVisited &&
            FRand() > 0.8)
        {
            TweenToHuntStop(0.3);
            Acceleration = vect(0,0,0);
            FinishAnim();

            lookindex = 0;
            while (lookIndex < NavigationPoint(MoveTarget).NumPaths())
            {
                PlayHuntStop();
                SoundChance(RoamSound, 0.3);
                LookAtEndPoint(lookIndex);
                lookIndex++;
                Sleep(RandRange(MinStopWait, MaxStopWait));
                FinishAnim();
            }
        }

        LastNodeVisited = NavigationPoint(MoveTarget);
    }
    Goto('Follow');
}

state StakeOut
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function BeginState()
    {
        bHurrying = true;
        UpdateMovementSpeed();
        SetTimer(1.0+FRand(), true);
        LastPathTime = Level.TimeSeconds;
    }

    function EndState()
    {
        SetTimer(0, false);
    }

    function Timer()
    {
        CheckReachable();
    }

    function CheckReachable()
    {
        if (Level.TimeSeconds - LastPathTime < 1)
            return;
        if (Enemy == None)
            return;

        if (HuntDistance > 0 && VSize(HomeBase-Enemy.Location)>HuntDistance)
        {
            teststring2 = Enemy.name @"is outside huntdistance";
            return;
        }

        if (actorReachable(Enemy))
        {
            teststring2 = Enemy.name @"is actorreachable";
            GotoState('Charging');
            return;
        }

        LastPathTime = Level.TimeSeconds;

        if ( FindBestPathToward(Enemy) )
        {
            if (HuntDistance > 0 && VSize(HomeBase-Destination)>HuntDistance)
            {
                teststring2 = "path is outside huntdistance";
                return;
            }

            teststring2 = Enemy.name @"is pathable - hunting";
            GotoState('Charging');
            return;
        }

        teststring2 = Enemy.name @"unpathable";
    }

Begin:

    UseRunePowerup();
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }
    Acceleration = vect(0,0,0);
    SetPhysics(PHYS_Falling);

Stay:

    PlayWaiting(0.1);
    GotoState('GoingHome');

}

State Charging
{
ignores EnemyAcquired, SeePlayer, HearNoise;

    function BeginState()
    {
        StopLookingToward();
        LookAt(Enemy);
        SetTimer(0.1, true);
        bHurrying = true;
        bStopMoveIfCombatRange = false;
        UpdateMovementSpeed();
    }

    function EndState()
    {
        bStopMoveIfCombatRange = Default.bStopMoveIfCombatRange;
        LookAt(None);
        SetTimer(0, false);
        if ( JumpZ > 0 )
            bCanJump = true;
    }

    function Timer()
    {
        if ( !ValidEnemy() )
            GotoState('GoingHome');
        else if ( Enemy.Region.Zone.bWaterZone && !bCanSwim)
        {
            GotoState('TacticalDecision');
        }
        else if (!Enemy.Region.Zone.bWaterZone && !bCanFly && !bCanWalk)
        {
            GotoState('GoingHome');
        }
        else
        {
            if (CombatOpponent == Enemy && (Enemy.bSwingingHigh || Enemy.bSwingingLow)
                && InMeleeRange(Enemy) && LineOfSightTo(Enemy))
                GotoState('Fighting', 'Defend');
            else if (CanAttackInReach())
                GotoState('Fighting');
        }
    }

    function EnemyNotVisible()
    {
        GotoState('Hunting');
    }

    function HitWall(vector HitNormal, actor Wall)
    {
        global.HitWall(HitNormal, Wall);

        if (Physics == PHYS_Falling)
            return;

        if (bCanGrabEdges && bCanStrafe)
        {
            SetPhysics(PHYS_Falling);
            return;
        }

        if ( Wall.IsA('Mover') && Mover(Wall).HandleDoor(self) )
        {
            if ( SpecialPause > 0 )
                Acceleration = vect(0,0,0);
            GotoState('Charging', 'SpecialNavig');
            return;
        }
        Focus = Destination;
        if (PickWallAdjust())
            GotoState('Charging', 'AdjustFromWall');
        else
            MoveTimer = -1.0;
    }

    function vector CheckDestination(vector loc)
    {
        if (VSize(loc - HomeBase) > HuntDistance)
        {
            return (Normal(loc-HomeBase)*(HuntDistance*0.95));
        }

        if ( HuntDistance > 0 && VSize(HomeBase-Location)>HuntDistance)
        {
            GotoState('Threatening');
        }
        return loc;
    }

AdjustFromWall:
    StrafeTo(Destination, Focus);
    Goto('CheckEnemy');

ResumeFromFighting:
    Timer();
Begin:

    UseRunePowerup();
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }
    Goto('Threaten');

Threaten:
    Enemy=Enemy;
    Goto('TweenIn');

TweenIn:
    TweenToMoving(0.15);
    FinishAnim();
    PlayMoving();

Charge:
    MoveTimer = 0.0;
    bFromWall = false;
    if ( JumpZ > 0 )
        bCanJump = true;

CheckEnemy:
    Timer();
    if (ChooseWeaponThrow())
        GotoState('WeaponToss');

CloseIn:
    if (Physics == PHYS_Falling)
    {
        if (NeedToTurn(Enemy.Location))
        {
            DesiredRotation = Rotator(Enemy.Location - Location);
            Focus = Enemy.Location;
            Destination = Enemy.Location;
        }
        WaitForLanding();
    }

    if( actorReachable(Enemy) )
    {

        if (HuntDistance > 0 && VSize(Enemy.Location - HomeBase) > HuntDistance)
        {

            Destination = HomeBase + (Normal(Enemy.Location-HomeBase)*(HuntDistance*0.95));
            if (VSize(Destination-Location) > 50)
            {

                PlayMoving(0.1);
                if (bCanStrafe)
                    StrafeFacing(Destination, Enemy);
                else
                    MoveTo(Destination, MovementSpeed);

                if (NeedToTurn(Enemy.Location))
                {
                    PlayTurning(0.1);
                    TurnTo(Enemy.Location);
                }
                PlayWaiting(0.1);
                Sleep(0.5);
                Acceleration=vect(0,0,0);
            }
            else
            {

                Acceleration=vect(0,0,0);
                PlayWaiting(0.1);
                Sleep(0.5);
            }
        }
        else if ( HuntDistance > 0 && VSize(HomeBase-Location)>HuntDistance)
        {

            Destination = HomeBase + (Normal(Enemy.Location-HomeBase)*(HuntDistance*0.95));
            if (VSize(Destination-Location) > 50)
            {

                PlayMoving(0.1);
                if (bCanStrafe)
                    StrafeFacing(Destination, Enemy);
                else
                    MoveTo(Destination, MovementSpeed);
                if (NeedToTurn(Enemy.Location))
                {
                    PlayTurning(0.1);
                    TurnTo(Enemy.Location);
                }
                PlayWaiting(0.1);
                Sleep(0.5);
                Acceleration=vect(0,0,0);
            }
            else
            {

                Acceleration=vect(0,0,0);
                PlayWaiting(0.1);
                Sleep(0.5);
            }
        }
        else
        {

            if (HuntDistance > 0)
                PlayMoving(0.1);

            MoveToward(Enemy, MovementSpeed);
            if (bFromWall)
            {

                bFromWall = false;
                if (PickWallAdjust())
                    StrafeFacing(Destination, Enemy);
                else
                    GotoState('TacticalDecision');
            }
        }
    }
    else
    {

        bFromWall = false;
        if (!FindBestPathToward(Enemy))
        {
            GotoState('Hunting');
        }

        if ( HuntDistance > 0)
        {

            if (VSize(HomeBase-Location)>HuntDistance)
            {
                GotoState('StakeOut');
            }
            else if (VSize(HomeBase-MoveTarget.Location)>HuntDistance)
            {
                GotoState('StakeOut');
            }
        }

        PlayMoving(0.1);
        if (VSize(MoveTarget.Location - Location) < 2.5 * CollisionRadius)
        {

            bCanSwing = true;
            StrafeFacing(MoveTarget.Location, Enemy);
        }
        else
        {

            if ( !bCanStrafe || !LineOfSightTo(Enemy) ||
                (Skill - 2 * FRand() + (Normal(Enemy.Location - Location - vect(0,0,1) * (Enemy.Location.Z - Location.Z))
                    Dot Normal(MoveTarget.Location - Location - vect(0,0,1) * (MoveTarget.Location.Z - Location.Z))) < 0) )
            {
                MoveToward(MoveTarget, MovementSpeed);
            }
            else
            {
                bCanSwing = true;
                StrafeFacing(MoveTarget.Location, Enemy);
            }

        }
    }
    Goto('Charge');
}

state WeaponToss
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function EndState()
    {
        WeaponThrowTarget = None;
    }

Begin:
    if (WeaponThrowTarget == None)
        GotoState('Charging');
    Acceleration = vect(0,0,0);
    TurnToward(WeaponThrowTarget);
    if (CanThrowAt(WeaponThrowTarget))
    {
        PlayAnim(Weapon.A_Throw, 1.0, 0.1);
        FinishAnim();
        DoThrow();
    }
    GotoState('Charging');
}

state ArenaCountdown
{
    ignores SeePlayer, HearNoise, Bump, EnemyAcquired, GrabEdge;

    function BeginState()
    {
        bArenaPreparing = true;
        bPauseForPassing = false;
        Enemy = None;
        MoveTarget = None;
        Velocity = vect(0,0,0);
        Acceleration = vect(0,0,0);
        SetPhysics(PHYS_None);
        PlayWaiting();
    }

    function EndState()
    {
        if (Health > 0 && Physics == PHYS_None)
        {
            Velocity = vect(0,0,0);
            Acceleration = vect(0,0,0);
            SetMovementPhysics();
        }
    }
}

state PaydorTravel
{
    function HitWall(vector HitNormal, Actor Wall)
    {
        if (Mover(Wall) != None)
            Mover(Wall).HandleDoor(Self);
        MoveTimer = -1;
    }

Moving:
    PlayMoving();
    MoveTo(Destination);
    Goto('Hold');

FollowActor:
    PlayMoving();
    if (MoveTarget != None)
        MoveToward(MoveTarget);
Hold:
    Acceleration = vect(0,0,0);
    PlayWaiting();
    Stop;

Passing:
    PlayMoving();
    MoveTo(Destination, 1.0);
    Goto('Hold');
}

State Wandering
{
    function BeginState()
    {
        Enemy = None;
        LookAt(None);
        bHurrying = false;
        UpdateMovementSpeed();
    }

    function SetFall()
    {
        NextState = 'Wandering';
        NextLabel = 'ContinueWander';
        NextAnim  = AnimSequence;

    }

    function HitWall(vector HitNormal, actor Wall)
    {
        global.HitWall(HitNormal, Wall);
        if (Physics == PHYS_Falling)
            return;
        if ( Wall.IsA('Mover') && Mover(Wall).HandleDoor(self) )
        {
            if ( SpecialPause > 0 )
                Acceleration = vect(0,0,0);
            GotoState('Wandering', 'Pausing');
            return;
        }
        Focus = Destination;
        if (PickWallAdjust())
            GotoState('Wandering', 'AdjustFromWall');
        else
            MoveTimer = -1.0;
    }

    function bool TestDirection(vector dir, out vector pick)
    {
        local vector HitLocation, HitNormal, dist;
        local float minDist;
        local actor HitActor;

        minDist = FMin(150.0, 4*CollisionRadius);
        pick = dir * (minDist + (450 + WanderDistance * CollisionRadius) * FRand());

        HitActor = Trace(HitLocation, HitNormal, Location + pick + 1.5 * CollisionRadius * dir , Location, false);
        if (HitActor != None)
        {
            pick = HitLocation + (HitNormal - dir) * 2 * CollisionRadius;
            HitActor = Trace(HitLocation, HitNormal, pick , Location, false);
            if (HitActor != None)
                return false;
        }
        else
        {
            if (Physics == PHYS_Swimming)
            {
                if (!pointReachable(Location+pick))
                {
                    return false;
                }
            }
            pick = Location + pick;
        }

        dist = pick - Location;
        if (Physics == PHYS_Walking)
            dist.Z = 0;

        return (VSize(dist) > minDist);
    }

    function PickDestination()
    {
        local vector pick, pickdir;
        local bool success;
        local float XY;

        OrderObject = FindRandomDest();
        if (OrderObject != None)
        {
            GotoState('Roaming');
            return;
        }

        XY = FRand();
        if (XY < 0.3)
        {
            pickdir.X = 1;
            pickdir.Y = 0;
        }
        else if (XY < 0.6)
        {
            pickdir.X = 0;
            pickdir.Y = 1;
        }
        else
        {
            pickdir.X = 2 * FRand() - 1;
            pickdir.Y = 2 * FRand() - 1;
        }

        if (Physics == PHYS_Swimming)
        {
            pickdir.Z = 2 * FRand() - 1;
            pickdir = Normal(pickdir);
        }
        else if (Physics == PHYS_Flying)
        {
            pickdir.Z = 2 * FRand() - 1;
            pickdir = Normal(pickdir);
        }
        else
        {
            pickdir.Z = 0;
            if (XY >= 0.6)
                pickdir = Normal(pickdir);
        }

        success = TestDirection(pickdir, pick);
        if (!success)
            success = TestDirection(-1 * pickdir, pick);

        if (success)
            Destination = pick;
        else
            GotoState('Wandering', 'Turn');
    }

Begin:
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }

Wander:
    TweenToMoving(0.15);
    WaitForLanding();
    PickDestination();
    FinishAnim();
    PlayMoving();

Moving:
    Enable('HitWall');
    MoveTo(Destination, MovementSpeed);

Pausing:
    SoundChance(RoamSound, 0.3);
    if ((!bGlider) &&
        MaxStopWait > 0)
    {
        Acceleration = vect(0,0,0);

        if ( NearWall(2 * CollisionRadius + 50) )
        {
            PlayTurning();
            TurnTo(Focus);
        }

        TweenToWaiting(0.2);
        FinishAnim();
        PlayWaiting();
        Sleep(RandRange(MinStopWait, MaxStopWait));
    }
    Goto('Wander');

ContinueWander:
    FinishAnim();
    PlayMoving();
    SoundChance(RoamSound, 0.3);
    if (FRand() < 0.2)
        Goto('Turn');
    Goto('Wander');

Turn:
    Acceleration = vect(0,0,0);
    PlayTurning();
    TurnTo(Location + 20 * VRand());
    Goto('Pausing');

AdjustFromWall:
    StrafeTo(Destination, Focus);
    Destination = Focus;
    Goto('Moving');
}

State TacticalDecision
{
ignores EnemyAcquired, SeePlayer, HearNoise;

Begin:
    if(FootRegion.Zone.bPainZone)
    {
        SetJumpSpeed();
        PlayJumping(DEFAULT_TWEEN);
        WaitForLanding();
    }

Think:
    if ( CanDirectlyThreaten() )
        AttackOrders = 'Charging';
    else
        AttackOrders = 'Hunting';

    if (FRand() > FightOrFlight)
        GotoState('Fleeing');

Wait:
    if (AttackOrders == '')
    {
        Sleep(1);
        Goto('Think');
    }
    GotoState(AttackOrders);
}

function PlayMoving(optional float tween)
{
    if (Weapon == None)
        LoopAnim('MOV_ALL_run1_AA0N', 1.0, DEFAULT_TWEEN);
    else
        LoopAnim(Weapon.A_Forward, 1.0, DEFAULT_TWEEN);
}

function PlayStrafeRight(optional float tween)
{
    LoopAnim('MOV_ALL_rstrafe1_AN0N', 1.0, DEFAULT_TWEEN);
}

function PlayBackup(optional float tween)
{
    LoopAnim('MOV_ALL_runback1_AA0S', 1.0, DEFAULT_TWEEN);
}

function PlayJumping(optional float tween)
{
    PlayAnim ('MOV_ALL_jump1_AA0S', 1.0, tween);
}

function PlayDodgeLeft(optional float tween)
{
    local vector X,Y,Z;

    if ( (Physics != PHYS_Walking) || Weapon==None)
        return;
    GetAxes(Rotation,X,Y,Z);

    Velocity = 1.3 * GroundSpeed*Y + (Velocity Dot X)*X;
    Velocity.Z = 180;

    PlaySound(JumpSound, SLOT_Talk, 1.0, true, 800, 1.0 );
    PlayDuck();
    SetPhysics(PHYS_Falling);
}

function PlayDodgeRight(optional float tween)
{
    local vector X,Y,Z;

    if ( (Physics != PHYS_Walking) || Weapon==None)
        return;
    GetAxes(Rotation,X,Y,Z);

    Velocity = -1.3 * GroundSpeed*Y + (Velocity Dot X)*X;
    Velocity.Z = 180;

    PlaySound(JumpSound, SLOT_Talk, 1.0, true, 800, 1.0 );
    PlayDuck();
    SetPhysics(PHYS_Falling);
}

function PlayDodgeForward(optional float tween)
{
    local vector X,Y,Z;

    if ( (Physics != PHYS_Walking) || Weapon==None)
        return;
    GetAxes(Rotation,X,Y,Z);

    Velocity = 1.3 * GroundSpeed*X + (Velocity Dot Y)*Y;
    Velocity.Z = 180;

    PlaySound(JumpSound, SLOT_Talk, 1.0, true, 800, 1.0 );
    PlayDuck();
    SetPhysics(PHYS_Falling);
}

function PlayDodgeBack(optional float tween)
{
    local vector X,Y,Z;

    if ( (Physics != PHYS_Walking) || Weapon==None)
        return;
    GetAxes(Rotation,X,Y,Z);

    Velocity = -1.3 * GroundSpeed*X + (Velocity Dot Y)*Y;
    Velocity.Z = 180;

    PlaySound(JumpSound, SLOT_Talk, 1.0, true, 800, 1.0 );
    PlayDuck();
    SetPhysics(PHYS_Falling);
}

function PlayDuck(optional float tween)
{
    local name n;

    if(Weapon == None || !Weapon.bCrouchTwoHands)
        n = 'crouch_idle';
    else
        n = 'crouch_idle2hands';

    LoopAnim(n, 1.0, 0.1);
}

State DodgeForward
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function AmbientSoundTimer()
    {
        PlayAmbientFightSound();
    }

Begin:
    Acceleration = vect(0,0,0);
    Velocity = vect(0,0,0);
    PlayDodgeForward();
    AddLocalVelocity(300, 0, 50);
    FinishAnim();
    WaitForLanding();
    PlayLanded(Velocity.Z);
    GotoState('Fighting', 'BackFromSubstate');
}

State DodgeBack
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function AmbientSoundTimer()
    {
        PlayAmbientFightSound();
    }

Begin:
    Acceleration = vect(0,0,0);
    Velocity = vect(0,0,0);
    PlayDodgeBack();
    AddLocalVelocity(-200, 0, 50);
    FinishAnim();
    WaitForLanding();
    PlayLanded(Velocity.Z);
    GotoState('Fighting', 'BackFromSubstate');
}

State DodgeRight
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function AmbientSoundTimer()
    {
        PlayAmbientFightSound();
    }

Begin:
    Acceleration = vect(0,0,0);
    PlayDodgeRight();
    AddLocalVelocity(0, 300, 100);
    FinishAnim();
    WaitForLanding();
    GotoState('Fighting', 'BackFromSubstate');
}

State DodgeLeft
{
    ignores SeePlayer, HearNoise, EnemyAcquired;

    function AmbientSoundTimer()
    {
        PlayAmbientFightSound();
    }

Begin:
    Acceleration = vect(0,0,0);
    PlayDodgeLeft();
    AddLocalVelocity(0, -300, 100);
    FinishAnim();
    WaitForLanding();
    GotoState('Fighting', 'BackFromSubstate');
}

function WeaponActivate()
{
    if(Weapon != None && CanAttackInReach(true))
    {
        Weapon.StartAttack();
        Weapon.PlaySwipeSound();

        if(AnimSequence == Weapon.A_AttackA || AnimSequence == Weapon.A_AttackStandA
            || AnimSequence == Weapon.A_AttackBackupA || AnimSequence == Weapon.A_AttackStrafeRight
            || AnimSequence == Weapon.A_AttackStrafeLeft)
        {
            Weapon.WeaponFire(0);
        }
        else if(AnimSequence == Weapon.A_AttackB || AnimSequence == Weapon.A_AttackStandB || AnimSequence == Weapon.A_AttackBackupB)
            Weapon.WeaponFire(1);
        else if(AnimSequence == Weapon.A_AttackC)
            Weapon.WeaponFire(2);
        else if(AnimSequence == Weapon.A_AttackD)
            Weapon.WeaponFire(3);
    }
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.VikingShortSword'
    CrucifiedAnim=CrucifiedAidle
    FightOrFlight=1.000000
    FightOrDefend=1.000000
    HighOrLow=0.500000
    HighOrLowBlock=0.500000
    BlockChance=1.000000
    LungeRange=100.000000
    PaceRange=100.000000
    TimeBetweenAttacks=0.100000
    StartShield=Class'RuneI.DarkShield'
    ShadowScale=1.500000
    A_PullUp=intropullupA
    A_StepUp=pullupTest
    CarcassType=Class'RuneI.CarcassDarkViking'
    bCanStrafe=True
    bCanGrabEdges=True
    MeleeRange=50.000000
    CombatRange=200.000000
    GroundSpeed=315.000000
    WaterSpeed=300.000000
    AirSpeed=400.000000
    AccelRate=2048.000000
    JumpZ=425.000000
    MaxStepHeight=30.000000
    AirControl=0.250000
    WalkingSpeed=200.000000
    ClassID=8
    BodyPartHealth(1)=100
    BodyPartHealth(3)=100
    BodyPartHealth(5)=100
    FootStepMetal(0)=Sound'FootstepsSnd.Metal.footmetal10'
    FootStepMetal(1)=Sound'FootstepsSnd.Metal.footmetal11'
    FootStepMetal(2)=Sound'FootstepsSnd.Metal.footmetal12'
    FootStepStone(0)=Sound'FootstepsSnd.Earth.footgravel13'
    FootStepStone(1)=Sound'FootstepsSnd.Earth.footgravel12'
    FootStepStone(2)=Sound'FootstepsSnd.Earth.footgravel13'
    FootStepIce(0)=Sound'FootstepsSnd.Ice.footice04'
    FootStepIce(1)=Sound'FootstepsSnd.Ice.footice05'
    FootStepIce(2)=Sound'FootstepsSnd.Ice.footice06'
    FootStepEarth(0)=Sound'FootstepsSnd.Earth.footgravel03'
    FootStepEarth(1)=Sound'FootstepsSnd.Earth.footgravel05'
    FootStepEarth(2)=Sound'FootstepsSnd.Earth.footgravel06'
    FootStepSnow(0)=Sound'FootstepsSnd.Snow.footsnow10'
    FootStepSnow(1)=Sound'FootstepsSnd.Snow.footsnow11'
    FootStepSnow(2)=Sound'FootstepsSnd.Snow.footsnow12'
    WeaponJoint=attach_hand
    ShieldJoint=attach_shielda
    StabJoint=spineb
    bCanLook=True
    bHeadLookUpDouble=True
    LFootJoint=5
    RFootJoint=9
    bLeadEnemy=True
    CollisionRadius=24.000000
    CollisionHeight=46.000000
    Buoyancy=400.000000
    RotationRate=(Pitch=0)
    Skeletal=SkelModel'Players.Ragnar'
}
