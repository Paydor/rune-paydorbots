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
    var HeadBallZone ShotGoal;
    var vector ShotOrigin;
    var int ShotArc;
    var float ShotDeadline;
};

struct MissedShot
{
    var HeadBallZone Goal;
    var vector Origin;
    var int Arc;
    var float RetryAt;
};

struct TeamSupport
{
    var Pawn Carrier;
    var Bots Escort, Defender;
    var HeadBallZone GuardGoal;
    var vector Home, GuardPoint;
    var float NextGuardPlan;
    var bool bGuardGoalChecked, bGuardPoint;
};

var ShotApproach Approaches[32];
var MissedShot Misses[24];
var TeamSupport Support[4];
var int NextMiss;
var PaydorBotRoaming Navigator;
var float NextDecision, NextSupportPlan;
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
    Bot.bHeadBallHunt = !Opponent.BodyPartMissing(BODYPART_HEAD) && Opponent.BodyPartSeverable(BODYPART_HEAD);
    if (!Bot.LineOfSightTo(Opponent))
        return MoveTowardObjective(Bot, Opponent);
    Engage(Bot, Opponent);
    return true;
}

function Engage(Bots Bot, Pawn Opponent)
{
    Bot.Enemy = Opponent;
    if (!Bot.IsInState('Fighting') && !Bot.IsInState('Charging'))
    {
        if (Bot.InMeleeRange(Opponent))
            Bot.GotoState('Fighting');
        else
            Bot.GotoState('Charging');
    }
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

function bool PlanThrow(Bots Bot, vector Position, HeadBallZone Goal, out vector LaunchVelocity, out int Arc)
{
    local vector Start;
    local float Distance, Duration, Time;
    local int ArcIndex;

    Start = ThrowStart(Bot, Position, Goal.Location);
    Distance = VSize(Goal.Location - Start);
    if (Distance > 1230 || Distance < 25)
        return false;
    Duration = FClamp(Distance / 840, 0.22, 1.15);
    for (ArcIndex = 0; ArcIndex < 5; ArcIndex++)
    {
        if (MissedFrom(Goal, Position, ArcIndex))
            continue;
        switch (ArcIndex)
        {
            case 0: Time = Duration; break;
            case 1: Time = Duration * 0.77; break;
            case 2: Time = Duration * 1.27; break;
            case 3: Time = Duration * 1.58; break;
            case 4: Time = Duration * 1.95; break;
        }
        if (ClearArc(Bot, Start, Goal.Location, FClamp(Time, 0.17, 1.5), LaunchVelocity))
        {
            Arc = ArcIndex;
            return true;
        }
    }
    return false;
}

function bool MissedFrom(HeadBallZone Goal, vector Position, optional int Arc, optional bool bAnyArc)
{
    local int Index;
    for (Index = 0; Index < ArrayCount(Misses); Index++)
        if (Misses[Index].Goal == Goal && Misses[Index].RetryAt > Level.TimeSeconds
            && (bAnyArc || Misses[Index].Arc == Arc)
            && VSize2D(Misses[Index].Origin - Position) < 90
            && Abs(Misses[Index].Origin.Z - Position.Z) < 50)
            return true;
    return false;
}

function RememberMiss(out ShotApproach Approach)
{
    Misses[NextMiss].Goal = Approach.ShotGoal;
    Misses[NextMiss].Origin = Approach.ShotOrigin;
    Misses[NextMiss].Arc = Approach.ShotArc;
    Misses[NextMiss].RetryAt = Level.TimeSeconds + 26;
    NextMiss = (NextMiss + 1) % ArrayCount(Misses);
    if (GetNavigator() != None && Navigator.bDebugRoutes)
        Log(Approach.Carrier $ " miss goal=" $ Approach.ShotGoal $ " from=" $ Approach.ShotOrigin
            $ " arc=" $ Approach.ShotArc, 'PaydorHeadBall');
    Approach.ShotGoal = None;
}

function ConfirmGoal(Bots Bot)
{
    local int Slot;
    for (Slot = 0; Slot < ArrayCount(Approaches); Slot++)
        if (Approaches[Slot].Carrier == Bot && Approaches[Slot].ShotGoal != None)
        {
            if (GetNavigator() != None && Navigator.bDebugRoutes)
                Log(Bot $ " scored goal=" $ Approaches[Slot].ShotGoal $ " from=" $ Approaches[Slot].ShotOrigin
                    $ " arc=" $ Approaches[Slot].ShotArc, 'PaydorHeadBall');
            Approaches[Slot].ShotGoal = None;
            return;
        }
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

function bool ThrowAtGoal(Bots Bot, LimbWeapon Ball, HeadBallZone Goal, vector LaunchVelocity)
{
    local int Hand;
    local rotator Facing;
    local vector Start;

    Start = ThrowStart(Bot, Bot.Location, Goal.Location);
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
        if (Empty < 0 && (Approaches[Index].Carrier == None || Approaches[Index].Carrier.bDeleteMe)
            && Approaches[Index].ShotGoal == None)
            Empty = Index;
    }
    if (Empty >= 0)
    {
        Approaches[Empty].Carrier = Bot;
        Approaches[Empty].Goal = None;
        Approaches[Empty].Ball = None;
    }
    return Empty;
}

function ConsiderShotPosition(Bots Bot, HeadBallZone Goal, PaydorBotRoaming Roaming,
    vector Position, ShotApproach Approach, out float BestCost, out vector BestPosition, out int PathChecks)
{
    local vector Velocity, RouteStep;
    local float Cost, Range;
    local Actor Step;
    local int Index, Arc;

    if (VSize(Bot.Location - Position) < 46)
        return;
    for (Index = 0; Index < ArrayCount(Approach.FailedPositions); Index++)
        if (Level.TimeSeconds < Approach.FailedUntil[Index] && VSize(Position - Approach.FailedPositions[Index]) < 115)
            return;
    Range = VSize2D(Goal.Location - Position);
    Cost = VSize(Bot.Location - Position) + Abs(Range - 385) * 0.19;
    if (MissedFrom(Goal, Position,, true))
        Cost += 170;
    if (Cost >= BestCost || !Roaming.SafeLanding(Bot, Position)
        || !PlanThrow(Bot, Position, Goal, Velocity, Arc))
        return;
    if (!Bot.PointReachable(Position))
    {
        if (PathChecks >= 8)
            return;
        PathChecks++;
        if (Roaming.bHasPaths)
            Step = Bot.FindPathTo(Position,, true);
        if (Step == None && (Roaming.Navigation == None
            || !Roaming.Navigation.FindRoute(Roaming, Bot, Position, RouteStep, true, Roaming.GetTrail(Bot))))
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
    return GoalAllowsTeam(Goal, Bot.PlayerReplicationInfo.Team);
}

static function bool GoalAllowsTeam(HeadBallZone Goal, int Team)
{
    if (Goal.bTeamBonus && Goal.TeamNumber == Team)
        return Goal.TeamBonusScore > 0;
    return Goal.ScoreAmount > 0 && (!Goal.bTeamOnly || Goal.TeamNumber == Team);
}

function bool TryGoalShot(Bots Bot, LimbWeapon Ball)
{
    local HeadBallZone Goal, BestGoal;
    local vector Launch, BestLaunch;
    local int Slot, Arc, BestArc;
    local float Score, BestScore;

    Slot = ApproachSlot(Bot);
    if (Level.TimeSeconds < Bot.HeadBallThrowUntil || (Slot >= 0 && Approaches[Slot].ShotGoal != None))
        return false;
    BestScore = 10000000;
    foreach AllActors(class'HeadBallZone', Goal)
        if (CanScore(Bot, Goal) && PlanThrow(Bot, Bot.Location, Goal, Launch, Arc))
        {
            Score = VSize(Bot.Location - Goal.Location) + VSize(Launch) * 0.20;
            if (MissedFrom(Goal, Bot.Location,, true))
                Score += 140;
            if (Score < BestScore)
            {
                BestScore = Score;
                BestGoal = Goal;
                BestArc = Arc;
                BestLaunch = Launch;
            }
        }
    if (BestGoal != None && ThrowAtGoal(Bot, Ball, BestGoal, BestLaunch))
    {
        if (Slot >= 0)
        {
            Approaches[Slot].ShotGoal = BestGoal;
            Approaches[Slot].ShotOrigin = Bot.Location;
            Approaches[Slot].ShotArc = BestArc;
            Approaches[Slot].ShotDeadline = Level.TimeSeconds + 2.0;
        }
        if (Bot.Physics == PHYS_Falling && GetNavigator() != None && Navigator.bDebugRoutes)
            Log(Bot $ " JumpPadShot goal=" $ BestGoal $ " from=" $ Bot.Location, 'PaydorHeadBall');
        return true;
    }
    return false;
}

function bool ReachShotPad(Bots Bot, PaydorBotRoaming Roaming)
{
    local Tarp Pad, BestPad;
    local HeadBallZone Goal, BestGoal;
    local vector X, Y, Z, Position, Launch;
    local float Best, Gravity, FlightTime, Score;
    local int Arc;

    Best = 10000000;
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    foreach RadiusActors(class'Tarp', Pad, 450, Bot.Location)
    {
        if (!Pad.bBlockPlayers || !Pad.bCollideActors || Pad.TossVelocity < 350)
            continue;
        GetAxes(Pad.Rotation, X, Y, Z);
        FlightTime = Z.Z * Pad.TossVelocity / Gravity;
        Position = Pad.Location + Z * Pad.TossVelocity * FlightTime
            + vect(0,0,1) * (Pad.CollisionHeight + Bot.CollisionHeight - 0.5 * Gravity * FlightTime * FlightTime);
        foreach RadiusActors(class'HeadBallZone', Goal, 520, Pad.Location)
        {
            Score = VSize(Pad.Location - Bot.Location) + VSize(Goal.Location - Position);
            if (Score < Best && Goal.Location.Z > Bot.Location.Z + 85 && CanScore(Bot, Goal)
                && PlanThrow(Bot, Position, Goal, Launch, Arc))
            {
                Best = Score;
                BestGoal = Goal;
                BestPad = Pad;
            }
        }
    }
    return BestPad != None && Roaming.ApproachShotPad(Bot, BestPad, BestGoal.Location);
}

function CarryToGoal(Bots Bot, LimbWeapon Ball)
{
    local PaydorBotRoaming Roaming;
    local int Slot;

    if (TryGoalShot(Bot, Ball))
        return;
    Roaming = GetNavigator();
    Slot = ApproachSlot(Bot);
    if (Roaming != None && ReachShotPad(Bot, Roaming))
        return;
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

function bool ActiveParticipant(Pawn Participant)
{
    return Participant != None && Participant.bIsPlayer && Participant.Health > 0 && !Participant.bHidden
        && Participant.PlayerReplicationInfo != None && !Participant.PlayerReplicationInfo.bIsSpectator
        && Participant.PlayerReplicationInfo.Team < ArrayCount(Support);
}

function FindGuardGoal(int Team, out TeamSupport Roles)
{
    local HBGamePump Switch;
    local PlayerStart Start;
    local HeadBallZone Goal;
    local PaydorHeadBall Game;
    local float Score, Best;
    local int Rival;

    Roles.Home = Roles.Carrier.Location;
    foreach AllActors(class'PlayerStart', Start)
        if (Start.TeamNumber == Team && Start.bEnabled)
        {
            Roles.Home = Start.Location;
            break;
        }
    foreach AllActors(class'HBGamePump', Switch)
        if (Switch.TeamNumber == Team && !Switch.bAdminOverride)
        {
            Roles.Home = Switch.Location;
            break;
        }
    Roles.GuardGoal = None;
    Roles.bGuardGoalChecked = true;
    Game = PaydorHeadBall(Level.Game);
    Best = 10000000;
    foreach AllActors(class'HeadBallZone', Goal)
        for (Rival = 0; Rival < Game.MaxTeams; Rival++)
            if (Rival != Team && Game.TeamSupported[Rival] != 0 && GoalAllowsTeam(Goal, Rival))
            {
                Score = VSize(Roles.Home - Goal.Location);
                if (Score < Best)
                {
                    Best = Score;
                    Roles.GuardGoal = Goal;
                }
                break;
            }
}

function AssignSupport()
{
    local Pawn Participant;
    local Bots Bot;
    local Bots PreviousEscort[4], PreviousDefender[4];
    local int Team;
    local float Distance, EscortDistance[4], GuardDistance[4];

    for (Team = 0; Team < ArrayCount(Support); Team++)
    {
        Support[Team].Carrier = None;
        PreviousEscort[Team] = Support[Team].Escort;
        PreviousDefender[Team] = Support[Team].Defender;
        Support[Team].Escort = None;
        Support[Team].Defender = None;
        EscortDistance[Team] = 10000000;
        GuardDistance[Team] = 10000000;
    }
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (ActiveParticipant(Participant))
        {
            Bot = Bots(Participant);
            Team = Participant.PlayerReplicationInfo.Team;
            if (Head(Participant.Weapon) != None || (Bot != None && Bot.HeadBallItem != None))
                Support[Team].Carrier = Participant;
        }
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (ActiveParticipant(Participant) && Bots(Participant) != None)
        {
            Team = Participant.PlayerReplicationInfo.Team;
            if (Support[Team].Carrier == None || Participant == Support[Team].Carrier || Bots(Participant).HeadBallItem != None)
                continue;
            Distance = VSize(Participant.Location - Support[Team].Carrier.Location);
            if (Participant == PreviousEscort[Team])
                Distance -= 100;
            if (Distance < EscortDistance[Team])
            {
                Support[Team].Escort = Bots(Participant);
                EscortDistance[Team] = Distance;
            }
        }
    for (Team = 0; Team < ArrayCount(Support); Team++)
        if (Support[Team].Escort != None && !Support[Team].bGuardGoalChecked)
            FindGuardGoal(Team, Support[Team]);
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (ActiveParticipant(Participant) && Bots(Participant) != None)
        {
            Team = Participant.PlayerReplicationInfo.Team;
            if (Support[Team].Escort == None || Support[Team].GuardGoal == None || Participant == Support[Team].Carrier
                || Participant == Support[Team].Escort || Bots(Participant).HeadBallItem != None)
                continue;
            Distance = VSize(Participant.Location - Support[Team].GuardGoal.Location);
            if (Participant == PreviousDefender[Team])
                Distance -= 150;
            if (Distance < GuardDistance[Team])
            {
                Support[Team].Defender = Bots(Participant);
                GuardDistance[Team] = Distance;
            }
        }
}

function bool PlanGuardPoint(Bots Bot, out TeamSupport Roles, PaydorBotRoaming Roaming)
{
    local rotator Bearing;
    local vector Center, Probe, Floor, SurfaceNormal, Height;
    local int Ring, Angle;
    local float Radius, Score, Best;

    Center = Roles.GuardGoal.Location;
    Bearing = rotator(Roles.Home - Center);
    Bearing.Pitch = 0;
    Bearing.Yaw += (int(Level.TimeSeconds / 4) % 2) * 4096;
    Roles.bGuardPoint = false;
    Best = 10000000;
    Height.Z = Bot.CollisionHeight + 3;
    for (Ring = 0; Ring < 3; Ring++)
    {
        Radius = 195 + 195 * Ring;
        for (Angle = 0; Angle < 8; Angle++)
        {
            Probe = Center + Radius * vector(Bearing);
            Bearing.Yaw += 8192;
            if (Bot.Trace(Floor, SurfaceNormal, Probe - vect(0,0,1250), Probe + vect(0,0,65), false) == None
                || SurfaceNormal.Z < 0.7)
                continue;
            Floor += Height;
            Score = 0.48 * VSize(Bot.Location - Floor) + 0.40 * VSize(Center - Floor)
                + 0.13 * VSize(Roles.Home - Floor);
            if (!Bot.FastTrace(Center, Floor))
                Score += 145;
            if (Score < Best && Roaming.SafeLanding(Bot, Floor)
                && Roaming.ClearBody(Bot, Floor, Floor + vect(0,0,8)))
            {
                Best = Score;
                Roles.GuardPoint = Floor;
                Roles.bGuardPoint = true;
            }
        }
    }
    return Roles.bGuardPoint;
}

function bool SupportCarrier(Bots Bot, out TeamSupport Roles, PaydorBotRoaming Roaming)
{
    local vector Anchor, Forward, Side, Goal, Floor;
    local Pawn Opponent, Target;
    local float Distance, Best;
    local name Role;

    if (!ActiveParticipant(Roles.Carrier)
        || (Head(Roles.Carrier.Weapon) == None
            && (Bots(Roles.Carrier) == None || Bots(Roles.Carrier).HeadBallItem == None)))
        return false;
    if (Bot == Roles.Escort)
    {
        Anchor = Roles.Carrier.Location;
        Forward = Roles.Carrier.Velocity;
        Forward.Z = 0;
        if (VSize(Forward) < 40)
            Forward = vector(Roles.Carrier.Rotation);
        Forward.Z = 0;
        Forward = Normal(Forward);
        Side = vect(0,0,1) Cross Forward;
        Goal = Anchor + Side * 120 - Forward * 90;
        Role = 'Escort';
    }
    else if (Bot == Roles.Defender)
    {
        if (Level.TimeSeconds >= Roles.NextGuardPlan)
        {
            Roles.NextGuardPlan = Level.TimeSeconds + 3.8;
            PlanGuardPoint(Bot, Roles, Roaming);
        }
        if (!Roles.bGuardPoint)
            return false;
        Goal = Roles.GuardPoint;
        Anchor = Goal;
        Role = 'DefendGoal';
    }
    else
        return false;
    Best = 10000000;
    for (Opponent = Level.PawnList; Opponent != None; Opponent = Opponent.NextPawn)
        if (IsOpponent(Bot, Opponent) && VSize(Opponent.Location - Bot.Location) < 390
            && VSize(Opponent.Location - Anchor) < 470 && Bot.LineOfSightTo(Opponent))
        {
            Distance = VSize(Opponent.Location - Anchor);
            if (Distance < Best)
            {
                Best = Distance;
                Target = Opponent;
            }
        }
    Bot.bHeadBallHunt = false;
    if (Target != None)
    {
        Engage(Bot, Target);
        return true;
    }
    if (!Roaming.FloorAt(Bot, Goal, Floor) || !Roaming.SafeLanding(Bot, Floor))
    {
        if (Bot == Roles.Escort && VSize(Bot.Location - Anchor) > 180)
            return MoveTowardObjective(Bot, Roles.Carrier);
        return false;
    }
    Goal = Floor;
    Roaming.DebugDecision(Bot, Role, Goal);
    Bot.bHeadBallObjective = true;
    Bot.Enemy = None;
    if (VSize(Bot.Location - Goal) < 72)
    {
        if (VSize(Bot.Velocity) > 25)
            Roaming.HoldPosition(Bot);
        return true;
    }
    return Roaming.FollowObjective(Bot, Goal);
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
    Bot.bHeadBallObjective = false;
    if (Bot.IsInState('WeaponToss'))
        return;
    Roaming = GetNavigator();
    if (Roaming != None && Bot.PlayerReplicationInfo.Team < ArrayCount(Support)
        && SupportCarrier(Bot, Support[Bot.PlayerReplicationInfo.Team], Roaming))
        return;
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
    if (Roaming != None && Roaming.ContinueTraversal(Bot))
        return;
    SeekOpponent(Bot);
}

event Tick(float DeltaTime)
{
    local PaydorHeadBall Game;
    local Pawn Participant;
    local Bots Bot;
    local PaydorBotRoaming Roaming;
    local bool bDecide;
    local int Index;

    Game = PaydorHeadBall(Level.Game);
    if (Game == None || Game.bGameEnded || Level.NextURL != "")
        return;
    bDecide = Level.TimeSeconds >= NextDecision;
    if (bDecide)
    {
        NextDecision = Level.TimeSeconds + 0.25;
        if (Game.bGameStarted && Level.TimeSeconds >= NextSupportPlan)
        {
            NextSupportPlan = Level.TimeSeconds + 0.7;
            AssignSupport();
        }
        for (Index = 0; Index < ArrayCount(Approaches); Index++)
            if (Approaches[Index].ShotGoal != None && Level.TimeSeconds >= Approaches[Index].ShotDeadline)
                RememberMiss(Approaches[Index]);
    }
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
        if (bDecide && !Bot.bPauseForPassing)
        {
            if (Bot.Physics == PHYS_Walking)
                Think(Bot);
            else if (Bot.Physics == PHYS_Falling && Bot.HeadBallItem != None)
            {
                Roaming = GetNavigator();
                if (Roaming != None && Roaming.IsPadFlight(Bot))
                    TryGoalShot(Bot, Bot.HeadBallItem);
            }
        }
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
