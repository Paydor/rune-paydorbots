class PaydorHeadBallAI extends Info;

const VisibleHeadRange = 900;
const MaximumThrowSpeed = 1230;

struct ShotApproach
{
    var Bots Carrier;
    var HeadBallZone Goal;
    var LimbWeapon Ball;
    var vector Position, Origin, FailedPositions[3];
    var float ReplanAt, ProgressUntil, FailedUntil[3];
    var int NextFailure;
};

var ShotApproach Approaches[32];
var PaydorBotRoaming Navigator;
var float NextDecision;
var float ReadySince[4];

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
    local PaydorBotRoaming Roaming;
    Roaming = GetNavigator();
    if (Roaming == None)
        return false;
    if (Head(Objective) != None)
        Roaming.ContinueTraversal(Bot, true);
    Bot.Enemy = None;
    return Roaming.FollowObjective(Bot, Objective.Location, Objective);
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
            if (!Bot.LineOfSightTo(Candidate))
                Distance += 380;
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
    if (!Bot.LineOfSightTo(Opponent))
        return MoveTowardObjective(Bot, Opponent);
    Bot.Enemy = Opponent;
    if (!Bot.IsInState('Fighting') && !Bot.IsInState('Charging'))
    {
        if (Bot.InMeleeRange(Opponent))
            Bot.GotoState('Fighting');
        else
            Bot.GotoState('Charging');
    }
    return true;
}

function bool ClearArc(Bots Bot, vector Start, vector Target, float Duration, out vector LaunchVelocity)
{
    local vector Gravity, LastPoint, Point, Hit, NormalToWall;
    local int Segment;
    local float Time;

    // Rune's thrown heads fall at half the zone gravity.
    Gravity = Bot.Region.Zone.ZoneGravity * 0.5;
    LaunchVelocity = (Target - Start) / Duration - Gravity * (0.5 * Duration);
    if ((LaunchVelocity Dot LaunchVelocity) > MaximumThrowSpeed * MaximumThrowSpeed)
        return false;
    LastPoint = Start;
    for (Segment = 1; Segment <= 12; Segment++)
    {
        Time = Duration * Segment / 12;
        Point = Start + LaunchVelocity * Time + Gravity * (0.5 * Time * Time);
        if (Bot.Trace(Hit, NormalToWall, Point, LastPoint, false, vect(6,6,6)) != None)
            return false;
        LastPoint = Point;
    }
    return true;
}

function bool PlanThrow(Bots Bot, vector Start, vector Target, out vector LaunchVelocity)
{
    local float Distance, Duration, Time;
    local int ArcIndex;

    Distance = VSize(Target - Start);
    if (Distance > 1230 || Distance < 25)
        return false;
    Duration = FClamp(Distance / 840, 0.22, 1.15);
    for (ArcIndex = 0; ArcIndex < 5; ArcIndex++)
    {
        switch (ArcIndex)
        {
            case 0: Time = Duration; break;
            case 1: Time = Duration * 0.77; break;
            case 2: Time = Duration * 1.27; break;
            case 3: Time = Duration * 1.58; break;
            case 4: Time = Duration * 1.95; break;
        }
        if (ClearArc(Bot, Start, Target, FClamp(Time, 0.17, 1.5), LaunchVelocity))
            return true;
    }
    return false;
}

function vector ThrowStart(Bots Bot, vector Position, vector Target)
{
    local rotator Facing;
    local vector Origin, Start, Hit, NormalToWall;

    Facing = rotator(Target - Position);
    Facing.Pitch = 0;
    Origin = Position + vect(0,0,23);
    Start = Origin + vector(Facing) * (Bot.CollisionRadius + 10);
    if (Bot.Trace(Hit, NormalToWall, Start, Origin, false, vect(6,6,6)) != None)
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
    Ball.GotoState('Throw');
    Ball.SetPhysics(PHYS_Falling);
    Ball.bCollideWorld = true;
    Ball.Acceleration = vect(0,0,0);
    Ball.Velocity = LaunchVelocity;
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

function ConsiderShotPosition(Bots Bot, HeadBallZone Goal, PaydorBotRoaming Roaming,
    vector Position, ShotApproach Approach, out float BestCost, out vector BestPosition, out int PathChecks)
{
    local vector Velocity, RouteStep;
    local float Cost, Range;
    local Actor Step;
    local int Index;

    if (VSize(Bot.Location - Position) < 46)
        return;
    for (Index = 0; Index < ArrayCount(Approach.FailedPositions); Index++)
        if (Level.TimeSeconds < Approach.FailedUntil[Index] && VSize(Position - Approach.FailedPositions[Index]) < 115)
            return;
    Range = VSize2D(Goal.Location - Position);
    Cost = VSize(Bot.Location - Position) + Abs(Range - 385) * 0.19;
    if (Cost >= BestCost || !Roaming.SafeLanding(Bot, Position)
        || !PlanThrow(Bot, ThrowStart(Bot, Position, Goal.Location), Goal.Location, Velocity))
        return;
    if (!Bot.PointReachable(Position))
    {
        if (PathChecks >= 8)
            return;
        PathChecks++;
        if (Roaming.bHasPaths)
            Step = Bot.FindPathTo(Position,, true);
        if (Step == None && (Roaming.Navigation == None
            || !Roaming.Navigation.FindRoute(Roaming, Bot, Position, RouteStep,,, true)))
            return;
        Cost += 205;
    }
    if (Cost < BestCost)
    {
        BestCost = Cost;
        BestPosition = Position;
    }
}

function bool FindShotPosition(Bots Bot, HeadBallZone Goal, PaydorBotRoaming Roaming,
    ShotApproach Approach, out vector BestPosition, out float BestCost)
{
    local vector Probe, Surface, SurfaceNormal;
    local rotator Bearing;
    local NavigationPoint Point;
    local int Ring, Angle, LevelIndex, PathChecks;
    local float Radius;

    BestCost = 10000000;
    Bearing = rotator(Bot.Location - Goal.Location);
    Bearing.Pitch = 0;
    for (Ring = 0; Ring < 4; Ring++)
    {
        Radius = 120 + Ring * 205;
        for (Angle = 0; Angle < 8; Angle++)
        {
            Probe = Goal.Location + vector(Bearing) * Radius;
            Bearing.Yaw += 8192;
            for (LevelIndex = 0; LevelIndex < 2; LevelIndex++)
            {
                if (LevelIndex == 0)
                    Probe.Z = Bot.Location.Z + 110;
                else
                    Probe.Z = Goal.Location.Z + 70;
                if (Bot.Trace(Surface, SurfaceNormal, Probe - vect(0,0,640), Probe, false) == None
                    || SurfaceNormal.Z < 0.7)
                    continue;
                Surface.Z += Bot.CollisionHeight + 3;
                ConsiderShotPosition(Bot, Goal, Roaming, Surface, Approach, BestCost, BestPosition, PathChecks);
            }
        }
        Bearing.Yaw += 2249;
    }
    for (Point = Level.NavigationPointList; Point != None && PathChecks < 8; Point = Point.NextNavigationPoint)
        if (PathNode(Point) != None && VSize(Point.Location - Goal.Location) < 1000)
            ConsiderShotPosition(Bot, Goal, Roaming, Point.Location, Approach, BestCost, BestPosition, PathChecks);
    return BestCost < 10000000;
}

function FollowShotPlan(Bots Bot, LimbWeapon Ball, PaydorBotRoaming Roaming, out ShotApproach Approach)
{
    local HeadBallZone Goal, BestGoal;
    local vector Position, BestPosition;
    local float Cost, BestCost, Now;
    local int Index;

    Now = Level.TimeSeconds;
    if (Approach.Ball != Ball)
    {
        Approach.Ball = Ball;
        Approach.Goal = None;
        Approach.ReplanAt = 0;
        Approach.NextFailure = 0;
        for (Index = 0; Index < ArrayCount(Approach.FailedUntil); Index++)
            Approach.FailedUntil[Index] = 0;
    }
    if (Approach.Goal != None)
    {
        if (VSize(Bot.Location - Approach.Position) <= 55
            || (Now >= Approach.ProgressUntil && VSize(Bot.Location - Approach.Origin) < 50))
        {
            Index = Approach.NextFailure;
            Approach.FailedPositions[Index] = Approach.Position;
            Approach.FailedUntil[Index] = Now + 9;
            Approach.NextFailure = (Index + 1) % ArrayCount(Approach.FailedUntil);
            Approach.ReplanAt = 0;
            Approach.Goal = None;
        }
        else if (Now < Approach.ReplanAt)
        {
            if (Now >= Approach.ProgressUntil)
            {
                Approach.Origin = Bot.Location;
                Approach.ProgressUntil = Now + 2.5;
            }
            Roaming.FollowObjective(Bot, Approach.Position);
            return;
        }
    }
    if (Now >= Approach.ReplanAt)
    {
        BestCost = 10000000;
        foreach AllActors(class'HeadBallZone', Goal)
            if (CanScore(Bot, Goal) && VSize(Bot.Location - Goal.Location) < 2400
                && FindShotPosition(Bot, Goal, Roaming, Approach, Position, Cost) && Cost < BestCost)
            {
                BestGoal = Goal;
                BestCost = Cost;
                BestPosition = Position;
            }
        Approach.Goal = BestGoal;
        Approach.ReplanAt = Now + 1.4 + FRand() * 0.65;
        if (BestGoal != None)
        {
            Approach.Position = BestPosition;
            Approach.Origin = Bot.Location;
            Approach.ProgressUntil = Now + 2.5;
            Approach.ReplanAt = Now + 6;
            Roaming.ContinueTraversal(Bot, true);
            Roaming.FollowObjective(Bot, BestPosition);
            return;
        }
    }
    Roaming.ExploreObjective(Bot);
}

function bool CanScore(Bots Bot, HeadBallZone Goal)
{
    if (Goal.bTeamBonus && Goal.TeamNumber == Bot.PlayerReplicationInfo.Team)
        return Goal.TeamBonusScore > 0;
    return Goal.ScoreAmount > 0 && (!Goal.bTeamOnly || Goal.TeamNumber == Bot.PlayerReplicationInfo.Team);
}

function CarryToGoal(Bots Bot, LimbWeapon Ball)
{
    local HeadBallZone Goal;
    local PaydorBotRoaming Roaming;
    local int Slot;

    foreach AllActors(class'HeadBallZone', Goal)
        if (CanScore(Bot, Goal) && ThrowAtGoal(Bot, Ball, Goal))
            return;
    Roaming = GetNavigator();
    Slot = ApproachSlot(Bot);
    if (Roaming != None && Slot >= 0)
        FollowShotPlan(Bot, Ball, Roaming, Approaches[Slot]);
}

function ReadyTeam(PaydorHeadBall Game, Bots Bot)
{
    local HBGamePump Switch, Closest;
    local Pawn Participant;
    local rotator Facing;
    local vector SwitchFloor;
    local float Distance, BestDistance;
    local int Team;
    local PaydorBotRoaming Roaming;

    Team = Bot.PlayerReplicationInfo.Team;
    Bot.bHeadBallObjective = false;
    if (Game.bCountingDown || Team >= Game.MaxTeams || Game.TeamRequired[Team] == 0 || Game.TeamReady[Team] != 0)
        return;
    if (Game.HasHumanOnTeam(Team))
    {
        ReadySince[Team] = 0;
        return;
    }
    if (ReadySince[Team] == 0)
        ReadySince[Team] = Level.TimeSeconds;
    if (Level.TimeSeconds - ReadySince[Team] > 55)
    {
        Game.LoginTeam(Bot);
        return;
    }
    BestDistance = 10000000;
    foreach AllActors(class'HBGamePump', Switch)
        if (Switch.TeamNumber == Team && !Switch.bAdminOverride && Switch.bInitiallyActive
            && !Switch.IsInState('Dormant'))
        {
            Distance = VSize(Switch.Location - Bot.Location);
            if (Distance < BestDistance)
            {
                BestDistance = Distance;
                Closest = Switch;
            }
        }
    if (Closest == None)
        return;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (Participant != Bot && Bots(Participant) != None && Participant.Health > 0 && !Participant.bHidden
            && Participant.PlayerReplicationInfo != None && Participant.PlayerReplicationInfo.Team == Team
            && VSize(Closest.Location - Participant.Location) + 35 < BestDistance
            && (Participant.FastTrace(Closest.Location) || !Bot.FastTrace(Closest.Location)))
            return;
    Bot.bHeadBallObjective = true;
    if (BestDistance <= Bot.CollisionRadius + 65 && Bot.LineOfSightTo(Closest))
    {
        Facing = rotator(Closest.Location - Bot.Location);
        Facing.Pitch = 0;
        Bot.SetRotation(Facing);
        Bot.DesiredRotation = Facing;
        // The stock switch validates PlayerPawn in CanBeUsed. Fire its ordinary pump action for this bot.
        if (!Closest.UseTrigger(Bot) && Game.TeamReady[Team] == 0)
            Closest.Fired(Bot);
        return;
    }
    Roaming = GetNavigator();
    if (Roaming != None && Roaming.FloorAt(Bot, Closest.Location, SwitchFloor))
        Roaming.FollowObjective(Bot, SwitchFloor, Closest);
    else
        MoveTowardObjective(Bot, Closest);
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
    if (Bot.IsInState('WeaponToss'))
        return;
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
    if (Game == None || Game.bGameEnded || Level.NextURL != "")
        return;
    bDecide = Level.TimeSeconds >= NextDecision;
    if (bDecide)
        NextDecision = Level.TimeSeconds + 0.25;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
    {
        Bot = Bots(Participant);
        if (Bot == None || Bot.Health <= 0 || Bot.bHidden || Bot.PlayerReplicationInfo == None)
            continue;
        if (!Game.bGameStarted)
        {
            if (bDecide && Bot.Physics == PHYS_Walking && !Bot.bPauseForPassing)
                ReadyTeam(Game, Bot);
            continue;
        }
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
