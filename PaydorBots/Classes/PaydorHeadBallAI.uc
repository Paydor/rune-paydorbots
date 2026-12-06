class PaydorHeadBallAI extends Info;

const MinimumShotRange = 260;
const MaximumShotRange = 780;
const VisibleHeadRange = 900;

struct ShotApproach
{
    var Bots Carrier;
    var HeadBallZone Goal;
    var LimbWeapon Ball;
    var vector Position;
    var float ReplanAt;
};

var ShotApproach Approaches[32];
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
    if (Roaming != None && Roaming.ContinueTraversal(Bot, Head(Objective) != None))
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
    local bool bSeverableHead;

    Closest = 10000000;
    for (Candidate = Level.PawnList; Candidate != None; Candidate = Candidate.NextPawn)
        if (IsOpponent(Bot, Candidate))
        {
            Distance = VSize(Candidate.Location - Bot.Location);
            if (Candidate.BodyPartMissing(BODYPART_HEAD) || !Candidate.BodyPartSeverable(BODYPART_HEAD))
                Distance += 2000;
            if (Distance < Closest)
            {
                Opponent = Candidate;
                Closest = Distance;
            }
        }
    Bot.bHeadBallHunt = false;
    if (Opponent == None)
        return false;
    bSeverableHead = !Opponent.BodyPartMissing(BODYPART_HEAD) && Opponent.BodyPartSeverable(BODYPART_HEAD);
    Bot.bHeadBallHunt = bSeverableHead;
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
    if (Distance > 1050 || !Bot.FastTrace(Target, Start))
        return false;
    Duration = FClamp(Distance / 855, 0.20, 0.92);
    return ClearArc(Bot, Start, Target, Duration, LaunchVelocity)
        || ClearArc(Bot, Start, Target, Duration * 0.78, LaunchVelocity);
}

function bool InShotRange(vector Position, vector Target)
{
    local float Distance;
    Distance = VSize2D(Target - Position);
    return Distance >= MinimumShotRange && Distance <= MaximumShotRange;
}

function vector ThrowStart(Bots Bot, vector Position, vector Target)
{
    local rotator Facing;
    local vector Origin, Start, Hit, NormalToWall;

    Facing = rotator(Target - Position);
    Facing.Pitch = 0;
    Origin = Position + vect(0,0,23);
    Start = Origin + vector(Facing) * (Bot.CollisionRadius + 10);
    if (Bot.Trace(Hit, NormalToWall, Start, Origin, false, vect(3,3,3)) != None)
        return Origin;
    return Start;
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
    local vector Start, LaunchVelocity;

    if (!InShotRange(Bot.Location, Goal.Location))
        return false;
    Start = ThrowStart(Bot, Bot.Location, Goal.Location);
    if (!PlanThrow(Bot, Start, Goal.Location, LaunchVelocity))
        return false;

    Hand = Bot.JointNamed(Bot.WeaponJoint);
    Bot.DetachActorFromJoint(Hand);
    if (!Ball.SetLocation(Start))
    {
        Bot.AttachActorToJoint(Ball, Hand);
        return false;
    }
    Facing = rotator(Goal.Location - Bot.Location);
    Facing.Pitch = 0;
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

function int ApproachSlot(Bots Bot)
{
    local int Index, Empty;

    Empty = -1;
    for (Index = 0; Index < ArrayCount(Approaches); Index++)
    {
        if (Approaches[Index].Carrier == Bot)
            return Index;
        if (Empty < 0 && (Approaches[Index].Carrier == None || Approaches[Index].Carrier.bDeleteMe))
            Empty = Index;
    }
    if (Empty >= 0)
    {
        Approaches[Empty].Carrier = Bot;
        Approaches[Empty].Goal = None;
    }
    return Empty;
}

function vector FindShotPosition(Bots Bot, HeadBallZone Goal, PaydorBotRoaming Roaming)
{
    local vector Probe, Surface, SurfaceNormal, BestPosition, LaunchVelocity;
    local rotator Bearing;
    local int Ring, Angle, LevelIndex;
    local float Radius, BestCost, Cost;
    local bool bReachable;

    Bearing = rotator(Bot.Location - Goal.Location);
    Bearing.Pitch = 0;
    BestPosition = Goal.Location + vector(Bearing) * 405;
    BestPosition.Z = Bot.Location.Z;
    BestCost = 10000000;
    for (Ring = 0; Ring < 3; Ring++)
    {
        Radius = 330 + Ring * 185;
        for (Angle = 0; Angle < 12; Angle++)
        {
            Probe = Goal.Location + vector(Bearing) * Radius;
            Bearing.Yaw += 5461;
            for (LevelIndex = 0; LevelIndex < 2; LevelIndex++)
            {
                if (LevelIndex == 0)
                    Probe.Z = Bot.Location.Z + 100;
                else
                    Probe.Z = Goal.Location.Z + 40;
                if (Bot.Trace(Surface, SurfaceNormal, Probe - vect(0,0,490), Probe, false) == None
                    || SurfaceNormal.Z < 0.7)
                    continue;
                Surface.Z += Bot.CollisionHeight + 3;
                Cost = VSize(Surface - Bot.Location);
                if (Cost >= BestCost)
                    continue;
                bReachable = Bot.PointReachable(Surface);
                if (!bReachable)
                    Cost += 360;
                if (Cost < BestCost && (Roaming == None || Roaming.SafeLanding(Bot, Surface))
                    && PlanThrow(Bot, ThrowStart(Bot, Surface, Goal.Location), Goal.Location, LaunchVelocity))
                {
                    BestCost = Cost;
                    BestPosition = Surface;
                }
            }
        }
        Bearing.Yaw += 2730;
    }
    return BestPosition;
}

function ApproachGoal(Bots Bot, HeadBallZone Goal, LimbWeapon Ball, PaydorBotRoaming Roaming)
{
    local int Slot;
    local vector Position;
    local Actor Step;

    Slot = ApproachSlot(Bot);
    if (Slot < 0)
        return;
    if (Approaches[Slot].Goal != Goal || Approaches[Slot].Ball != Ball
        || Level.TimeSeconds >= Approaches[Slot].ReplanAt)
    {
        Approaches[Slot].Goal = Goal;
        Approaches[Slot].Ball = Ball;
        Approaches[Slot].Position = FindShotPosition(Bot, Goal, Roaming);
        Approaches[Slot].ReplanAt = Level.TimeSeconds + 3;
    }
    Position = Approaches[Slot].Position;
    if (Bot.PointReachable(Position))
    {
        if (!Bot.IsInState('Wandering') || VSize(Bot.Destination - Position) > 30 || VSize(Bot.Velocity) < 10)
        {
            Bot.Destination = Position;
            Bot.PlayMoving();
            Bot.GotoState('Wandering', 'Moving');
        }
        return;
    }
    Step = Bot.FindPathTo(Position,, true);
    if (Step != None && MoveTowardObjective(Bot, Step))
        return;
    FollowPosition(Bot, Position);
}

function bool CanScore(Bots Bot, HeadBallZone Goal)
{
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
        if (!CanScore(Bot, Goal))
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
        ApproachGoal(Bot, BestGoal, Ball, Roaming);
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
    Bot.bHeadBallHunt = false;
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

function PickUpNearby(Bots Bot)
{
    local Head LooseHead;

    foreach RadiusActors(class'Head', LooseHead, Bot.CollisionRadius + 65, Bot.Location)
        if (PickUpBall(Bot, LooseHead))
            return;
}

function Head FindVisibleHead(Bots Bot)
{
    local Head LooseHead, BestHead;
    local float Distance, BestDistance;

    BestDistance = VisibleHeadRange;
    foreach RadiusActors(class'Head', LooseHead, VisibleHeadRange, Bot.Location)
    {
        Distance = VSize(LooseHead.Location - Bot.Location);
        if (Distance < BestDistance && LooseBall(LooseHead)
            && Bot.FastTrace(LooseHead.Location, Bot.Location + vect(0,0,20)))
        {
            BestHead = LooseHead;
            BestDistance = Distance;
        }
    }
    return BestHead;
}

function Think(Bots Bot)
{
    local LimbWeapon Ball;
    local PaydorBotRoaming Roaming;

    if (Bot.HeadBallItem != None && !Bot.BodyPartMissing(BODYPART_RARM1))
    {
        CarryToGoal(Bot, Bot.HeadBallItem);
        return;
    }
    if (!Bot.BodyPartMissing(BODYPART_RARM1))
    {
        Ball = FindVisibleHead(Bot);
        if (Ball != None)
        {
            Bot.bHeadBallObjective = true;
            Bot.bHeadBallHunt = false;
            if (MoveTowardObjective(Bot, Ball))
                return;
        }
    }
    Bot.bHeadBallObjective = false;
    Roaming = GetNavigator();
    if (Roaming != None && Roaming.ContinueTraversal(Bot))
        return;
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
            PickUpNearby(Bot);
        }
        if (bDecide && Bot.Physics == PHYS_Walking && !Bot.bPauseForPassing)
            Think(Bot);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
