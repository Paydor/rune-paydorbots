class PaydorHeadBallAI extends Info;

var PaydorBotRoaming Navigator;
var float NextDecision;

event PostBeginPlay()
{
    local PaydorHeadBallCombat Combat;
    Super.PostBeginPlay();
    Combat = Spawn(class'PaydorHeadBallCombat');
    if (Combat != None)
    {
        Combat.Controller = self;
        Level.Game.RegisterDamageMutator(Combat);
    }
}

function PaydorBotRoaming GetNavigator()
{
    if (Navigator == None)
        foreach AllActors(class'PaydorBotRoaming', Navigator)
            break;
    return Navigator;
}

function bool IsOpponent(Bots Bot, Pawn Other)
{
    return Other != None && Other != Bot && Other.bIsPlayer && Other.Health > 0 && !Other.bHidden
        && Other.PlayerReplicationInfo != None && !Other.PlayerReplicationInfo.bIsSpectator
        && Other.PlayerReplicationInfo.Team < 4
        && Other.PlayerReplicationInfo.Team != Bot.PlayerReplicationInfo.Team;
}

function bool MoveTowardObjective(Bots Bot, Actor Objective)
{
    local Actor Step;
    local PaydorBotRoaming Roaming;
    Roaming = GetNavigator();
    if (Roaming != None && Roaming.ContinueTraversal(Bot))
        return true;
    if (Bot.ActorReachable(Objective))
        Step = Objective;
    else
        Step = Bot.FindPathToward(Objective,, true);
    if (Step == None)
        return FollowPosition(Bot, Objective.Location);
    Bot.Enemy = None;
    if (Bot.MoveTarget != Step || !Bot.IsInState('Roaming') || VSize(Bot.Velocity) < 10)
    {
        Bot.MoveTarget = Step;
        Bot.PlayMoving();
        Bot.GotoState('Roaming', 'Moving');
    }
    return true;
}

function bool FollowPosition(Bots Bot, vector Target)
{
    local PaydorBotRoaming Roaming;
    Bot.Enemy = None;
    Roaming = GetNavigator();
    return Roaming != None && Roaming.FollowObjective(Bot, Target);
}

function bool SeekOpponent(Bots Bot)
{
    local Pawn Candidate, Opponent;
    local float Distance, Closest;

    Closest = 10000000;
    for (Candidate = Level.PawnList; Candidate != None; Candidate = Candidate.NextPawn)
        if (IsOpponent(Bot, Candidate))
        {
            Distance = VSize(Candidate.Location - Bot.Location);
            if (Distance < Closest)
            {
                Opponent = Candidate;
                Closest = Distance;
            }
        }
    if (Opponent == None)
        return false;
    if (!Bot.LineOfSightTo(Opponent) || !Bot.InMeleeRange(Opponent))
        return MoveTowardObjective(Bot, Opponent);
    Bot.Enemy = Opponent;
    if (!Bot.IsInState('Fighting') && !Bot.IsInState('Charging'))
        Bot.GotoState('Fighting');
    return true;
}

function bool ClearArc(Bots Bot, vector Start, vector Target, float Duration, out vector LaunchVelocity)
{
    local vector Gravity, LastPoint, Point, Hit, NormalToWall;
    local int Segment;
    local float Time;

    Gravity = Bot.Region.Zone.ZoneGravity;
    LaunchVelocity = (Target - Start) / Duration - Gravity * (0.5 * Duration);
    LastPoint = Start;
    for (Segment = 1; Segment <= 8; Segment++)
    {
        Time = Duration * Segment / 8;
        Point = Start + LaunchVelocity * Time + Gravity * (0.5 * Time * Time);
        if (Bot.Trace(Hit, NormalToWall, Point, LastPoint, false, vect(3,3,3)) != None)
            return false;
        LastPoint = Point;
    }
    return true;
}

function bool PlanThrow(Bots Bot, vector Start, vector Target, out vector LaunchVelocity)
{
    local float Distance, Duration;

    Distance = VSize(Target - Start);
    if (Distance > 575)
        return false;
    Duration = FClamp(Distance / 715, 0.18, 0.75);
    return ClearArc(Bot, Start, Target, Duration, LaunchVelocity)
        || ClearArc(Bot, Start, Target, Duration * 0.78, LaunchVelocity);
}

function RestoreWeapon(Bots Bot, int Hand)
{
    local Weapon Stored;

    Stored = Bot.HeadBallStowedWeapon;
    Bot.HeadBallStowedWeapon = None;
    if (Stored == None || Stored.bDeleteMe || Bot.Health <= 0 || Bot.BodyPartMissing(BODYPART_RARM1))
        return;
    Bot.AttachActorToJoint(Stored, Hand);
    Bot.Weapon = Stored;
    Stored.bHidden = false;
    Stored.GotoState('Active');
}

function ReleaseBall(Bots Bot, LimbWeapon Ball, int Hand)
{
    if (Bot.ActorAttachedTo(Hand) == Ball)
        Bot.DetachActorFromJoint(Hand);
    Ball.bCarriedItem = false;
    Ball.bOnlyOwnerSee = false;
    Ball.bHidden = false;
    Bot.HeadBallItem = None;
    Bot.bHeadBallObjective = false;
    RestoreWeapon(Bot, Hand);
}

function DropCarriedBall(Bots Bot)
{
    local LimbWeapon Ball;

    Ball = Bot.HeadBallItem;
    if (Ball == None)
        return;
    ReleaseBall(Bot, Ball, Bot.JointNamed(Bot.WeaponJoint));
    Ball.SetOwner(None);
    Ball.LastThrower = None;
    Ball.SetLocation(Bot.Location);
    Ball.BecomePickup();
    Ball.GotoState('Drop');
    Ball.SetPhysics(PHYS_Falling);
    Ball.Velocity = vect(0,0,45);
}

function bool ThrowAtGoal(Bots Bot, LimbWeapon Ball, HeadBallZone Goal)
{
    local int Hand;
    local rotator Facing;
    local vector Origin, Start, LaunchVelocity, Hit, NormalToWall;

    Facing = rotator(Goal.Location - Bot.Location);
    Facing.Pitch = 0;
    Origin = Bot.Location + vect(0,0,23);
    Start = Origin + vector(Facing) * (Bot.CollisionRadius + 10);
    if (Bot.Trace(Hit, NormalToWall, Start, Origin, false, vect(3,3,3)) != None)
        Start = Origin;
    if (!PlanThrow(Bot, Start, Goal.Location, LaunchVelocity))
        return false;

    Hand = Bot.JointNamed(Bot.WeaponJoint);
    Bot.DetachActorFromJoint(Hand);
    if (!Ball.SetLocation(Start))
    {
        Bot.AttachActorToJoint(Ball, Hand);
        return false;
    }
    Bot.SetRotation(Facing);
    Bot.DesiredRotation = Facing;
    ReleaseBall(Bot, Ball, Hand);
    Ball.SetOwner(Bot);
    Ball.Instigator = Bot;
    Ball.LastThrower = Bot;
    Ball.Acceleration = vect(0,0,0);
    Ball.Velocity = LaunchVelocity;
    Ball.GotoState('Throw');
    Bot.HeadBallThrowUntil = Level.TimeSeconds + 0.7;
    Bot.PlayThrowing(0.08);
    return true;
}

function ApproachGoal(Bots Bot, HeadBallZone Goal)
{
    local vector Probe, Surface, SurfaceNormal, BestPosition, Approach, LaunchVelocity;
    local rotator Bearing;
    local Actor Step;
    local int Direction;
    local float BestDistance, Distance;

    BestDistance = 4000;
    Bearing = rotator(Bot.Location - Goal.Location);
    Bearing.Pitch = 0;
    Approach = Goal.Location + vector(Bearing) * 280;
    for (Direction = 0; Direction < 12; Direction++)
    {
        Probe = Goal.Location + vector(Bearing) * (180 + 125 * (Direction % 2));
        Bearing.Yaw += 5461;
        if (Bot.Trace(Surface, SurfaceNormal, Probe - vect(0,0,520), Probe + vect(0,0,100), false) == None
            || SurfaceNormal.Z < 0.7)
            continue;
        Probe = Surface + vect(0,0,1) * (Bot.CollisionHeight + 2);
        Distance = VSize(Probe - Bot.Location);
        if (!Bot.PointReachable(Probe))
            Distance += 400;
        if (Distance >= BestDistance || !PlanThrow(Bot, Probe + vect(0,0,23), Goal.Location, LaunchVelocity))
            continue;
        BestDistance = Distance;
        BestPosition = Probe;
    }
    if (BestDistance < 4000)
    {
        if (Bot.PointReachable(BestPosition))
        {
            Bot.Enemy = None;
            if (!Bot.IsInState('Wandering') || VSize(Bot.Destination - BestPosition) > 30 || VSize(Bot.Velocity) < 10)
            {
                Bot.Destination = BestPosition;
                Bot.PlayMoving();
                Bot.GotoState('Wandering', 'Moving');
            }
            return;
        }
        Step = Bot.FindPathTo(BestPosition,, true);
        if (Step != None && MoveTowardObjective(Bot, Step))
            return;
    }
    if (BestDistance < 4000)
        Approach = BestPosition;
    FollowPosition(Bot, Approach);
}

function bool CanScore(Bots Bot, HeadBallZone Goal, LimbWeapon Ball)
{
    if (Head(Ball) == None)
        return true;
    if (Goal.bTeamBonus && Goal.TeamNumber == Bot.PlayerReplicationInfo.Team)
        return Goal.TeamBonusScore > 0;
    return Goal.ScoreAmount > 0 && (!Goal.bTeamOnly || Goal.TeamNumber == Bot.PlayerReplicationInfo.Team);
}

function CarryToGoal(Bots Bot, LimbWeapon Ball)
{
    local HeadBallZone Goal, BestGoal;
    local PaydorBotRoaming Roaming;
    local float Distance, BestDistance;

    BestDistance = 10000000;
    foreach AllActors(class'HeadBallZone', Goal)
    {
        if (!CanScore(Bot, Goal, Ball))
            continue;
        Distance = VSize(Goal.Location - Bot.Location);
        if (Distance < BestDistance)
        {
            BestGoal = Goal;
            BestDistance = Distance;
        }
    }
    Roaming = GetNavigator();
    if (BestGoal != None && !ThrowAtGoal(Bot, Ball, BestGoal)
        && (Roaming == None || !Roaming.ContinueTraversal(Bot)))
        ApproachGoal(Bot, BestGoal);
}

function bool LooseBall(LimbWeapon Ball)
{
    return !Ball.bDeleteMe && Ball.Owner == None && !Ball.bHidden
        && (Ball.IsInState('Pickup') || Ball.IsInState('Drop') || Ball.IsInState('WaitingToRemove'));
}

function bool PickUpBall(Bots Bot, LimbWeapon Ball)
{
    local int Hand;
    local vector Hit, NormalToWall;

    if (!LooseBall(Ball) || VSize(Ball.Location - Bot.Location) > Bot.CollisionRadius + Ball.CollisionRadius + 24
        || Bot.Trace(Hit, NormalToWall, Ball.Location, Bot.Location, false) != None)
        return false;
    Hand = Bot.JointNamed(Bot.WeaponJoint);
    if (Hand <= 0)
        return false;
    if (Bot.HeadBallItem != None)
    {
        if (Head(Ball) == None || Head(Bot.HeadBallItem) != None)
            return false;
        DropCarriedBall(Bot);
    }
    Bot.bHeadBallObjective = true;
    Bot.Enemy = None;
    if (Bot.Weapon != None)
    {
        Bot.Weapon.FinishAttack();
        Bot.DetachActorFromJoint(Hand);
        Bot.HeadBallStowedWeapon = Bot.Weapon;
        Bot.Weapon.bHidden = true;
        Bot.Weapon = None;
    }
    Ball.GotoState('');
    Ball.BecomeItem();
    Ball.LifeSpan = 0;
    Ball.bHidden = false;
    Ball.bOnlyOwnerSee = false;
    Ball.SetOwner(Bot);
    Ball.Instigator = Bot;
    Ball.LastThrower = None;
    Ball.GotoState('Active');
    Bot.AttachActorToJoint(Ball, Hand);
    Bot.HeadBallItem = Ball;
    return true;
}

function PickUpNearby(Bots Bot, bool bLimbsScore)
{
    local Head LooseHead;
    local LimbWeapon Ball;

    foreach RadiusActors(class'Head', LooseHead, Bot.CollisionRadius + 65, Bot.Location)
        if (PickUpBall(Bot, LooseHead))
            return;
    if (bLimbsScore)
        foreach RadiusActors(class'LimbWeapon', Ball, Bot.CollisionRadius + 65, Bot.Location)
            if (PickUpBall(Bot, Ball))
                return;
}

function LimbWeapon FindBall(Bots Bot, bool bLimbsScore)
{
    local LimbWeapon Ball, BestBall;
    local Head LooseHead;
    local float Distance, BestDistance;

    BestDistance = 10000000;
    foreach AllActors(class'Head', LooseHead)
    {
        Distance = VSize(LooseHead.Location - Bot.Location);
        if (Distance < BestDistance && LooseBall(LooseHead))
        {
            BestBall = LooseHead;
            BestDistance = Distance;
        }
    }
    if (BestBall == None && bLimbsScore)
        foreach RadiusActors(class'LimbWeapon', Ball, 1400, Bot.Location)
        {
            Distance = VSize(Ball.Location - Bot.Location);
            if (Distance < BestDistance && LooseBall(Ball))
            {
                BestBall = Ball;
                BestDistance = Distance;
            }
        }
    return BestBall;
}

function Think(Bots Bot, bool bLimbsScore)
{
    local LimbWeapon Ball;
    local PaydorBotRoaming Roaming;

    if (Bot.HeadBallItem != None && !Bot.BodyPartMissing(BODYPART_RARM1))
    {
        CarryToGoal(Bot, Bot.HeadBallItem);
        return;
    }
    Roaming = GetNavigator();
    if (Roaming != None && Roaming.ContinueTraversal(Bot))
        return;
    if (!Bot.BodyPartMissing(BODYPART_RARM1))
    {
        Ball = FindBall(Bot, bLimbsScore);
        if (Ball != None)
        {
            Bot.bHeadBallObjective = true;
            if (MoveTowardObjective(Bot, Ball))
                return;
        }
    }
    Bot.bHeadBallObjective = false;
    SeekOpponent(Bot);
}

event Tick(float DeltaTime)
{
    local PaydorHeadBall Game;
    local Pawn Participant;
    local Bots Bot;
    local bool bDecide;

    Game = PaydorHeadBall(Level.Game);
    if (Game == None || !Game.bGameStarted || Game.bGameEnded || Level.NextURL != "")
        return;
    bDecide = Level.TimeSeconds >= NextDecision;
    if (bDecide)
        NextDecision = Level.TimeSeconds + 0.25;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
    {
        Bot = Bots(Participant);
        if (Bot == None || Bot.Health <= 0 || Bot.bHidden || Bot.PlayerReplicationInfo == None)
            continue;
        if (Bot.BodyPartMissing(BODYPART_RARM1))
            DropCarriedBall(Bot);
        else if (Head(Bot.HeadBallItem) == None)
        {
            if (Bot.HeadBallItem == None && Bot.HeadBallStowedWeapon != None)
                RestoreWeapon(Bot, Bot.JointNamed(Bot.WeaponJoint));
            PickUpNearby(Bot, Game.bLimbsScore && Bot.HeadBallItem == None);
        }
        if (bDecide && Bot.Physics == PHYS_Walking)
            Think(Bot, Game.bLimbsScore);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
