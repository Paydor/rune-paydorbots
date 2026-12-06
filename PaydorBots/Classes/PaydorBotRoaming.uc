class PaydorBotRoaming extends Info;

struct BotTrail
{
    var Bots Pawn;
    var vector Visit[8];
    var int LastVisit, VisitCount, Stalled;
    var vector Heading;
    var Mover Door, Lift;
    var Lever DoorLever;
    var vector BeyondDoor;
    var float WaitUntil, NextInteraction;
    var float LiftHeight;
    var vector LastObjective;
    var float NextObjectiveRoute;
};

var BotTrail Trails[32];
var bool bHasPaths;

event PostBeginPlay()
{
    local PathNode Waypoint;

    Super.PostBeginPlay();
    foreach AllActors(class'PathNode', Waypoint)
    {
        bHasPaths = true;
        break;
    }
    SetTimer(0.5, true);
}

function int GetTrail(Bots Bot)
{
    local int Slot, EmptySlot;
    EmptySlot = -1;
    for (Slot = 0; Slot < ArrayCount(Trails); Slot++)
    {
        if (Trails[Slot].Pawn == Bot)
            return Slot;
        if (EmptySlot < 0 && (Trails[Slot].Pawn == None || Trails[Slot].Pawn.bDeleteMe))
            EmptySlot = Slot;
    }
    if (EmptySlot >= 0)
    {
        Trails[EmptySlot].Pawn = Bot;
        Trails[EmptySlot].VisitCount = 0;
        Trails[EmptySlot].LastVisit = 0;
        Trails[EmptySlot].Stalled = 0;
        Trails[EmptySlot].Heading = vect(0,0,0);
        Trails[EmptySlot].Door = None;
        Trails[EmptySlot].DoorLever = None;
        Trails[EmptySlot].Lift = None;
        Trails[EmptySlot].NextInteraction = 0;
        Trails[EmptySlot].NextObjectiveRoute = 0;
    }
    return EmptySlot;
}

function RecordVisit(Bots Bot, out BotTrail Trail)
{
    local vector Previous, Direction;
    if (Trail.VisitCount > 0)
    {
        Previous = Trail.Visit[Trail.LastVisit];
        if (VSize(Bot.Location - Previous) < 140)
            return;
        Direction = Bot.Location - Previous;
        Direction.Z = 0;
        Trail.Heading = Normal(Direction);
        Trail.LastVisit = (Trail.LastVisit + 1) % ArrayCount(Trail.Visit);
    }
    Trail.Visit[Trail.LastVisit] = Bot.Location;
    Trail.VisitCount = Min(Trail.VisitCount + 1, ArrayCount(Trail.Visit));
}

function float MovementScore(Bots Bot, BotTrail Trail, vector Goal, vector Direction)
{
    local float Score, Distance;
    local int VisitIndex;

    Score = VSize(Goal - Bot.Location) + 115 * (Direction Dot Trail.Heading);
    for (VisitIndex = 0; VisitIndex < Trail.VisitCount; VisitIndex++)
    {
        Distance = VSize(Goal - Trail.Visit[VisitIndex]);
        if (VisitIndex != Trail.LastVisit && Distance < 190)
            Score -= (190 - Distance) * 2.4;
    }
    return Score + 55 * FRand();
}

function bool FloorAt(Bots Bot, vector Point, out vector Goal)
{
    local vector Floor, SurfaceNormal;
    Point.Z += Bot.CollisionHeight;
    if (Bot.Trace(Floor, SurfaceNormal, Point - vect(0,0,155), Point, false) == None || SurfaceNormal.Z < 0.7)
        return false;
    Goal = Floor + vect(0,0,1) * (Bot.CollisionHeight + 2);
    return true;
}

function MoveAlong(Bots Bot, vector Goal)
{
    Bot.Destination = Goal;
    Bot.PlayMoving();
    Bot.GotoState('Wandering', 'Moving');
}

function HoldPosition(Bots Bot)
{
    Bot.GotoState('');
    Bot.Acceleration = vect(0,0,0);
    Bot.Velocity = vect(0,0,0);
    Bot.PlayWaiting();
}

function bool IsLift(Mover MovingBrush)
{
    return LiftCenter(MovingBrush.myMarker) != None
        || ((MovingBrush.InitialState == 'StandOpenTimed' || InStr(Caps(string(MovingBrush.Tag)), "LIFT") >= 0)
            && MovingBrush.NumKeys > 1
            && Abs(MovingBrush.KeyPos[1].Z) > 60 && VSize2D(MovingBrush.KeyPos[1]) < 45);
}

function bool HandlePendingTravel(Bots Bot, out BotTrail Trail)
{
    local vector Goal;
    if (Trail.Lift != None)
    {
        if (Bot.Base == Trail.Lift && Level.TimeSeconds < Trail.WaitUntil
            && (Trail.Lift.bInterpolating || Abs(Trail.Lift.Location.Z - Trail.LiftHeight) < 35))
            return true;
        Trail.Lift = None;
        if (Bot.GetStateName() == Bot.Class.Name)
        {
            Bot.GotoState('Roaming');
            FindLocalRoute(Bot, Trail);
            return true;
        }
    }
    if (Trail.Door == None)
        return false;
    if (Trail.DoorLever != None)
    {
        if (TryUseLever(Bot, Trail.DoorLever))
        {
            WaitForDoor(Bot, Trail.Door, Trail.BeyondDoor, Trail);
            return true;
        }
        if (Level.TimeSeconds < Trail.WaitUntil)
        {
            if (VSize(Bot.Velocity) < 15)
                WalkToLever(Bot, Trail.DoorLever);
            return true;
        }
        Trail.DoorLever = None;
        Trail.Door = None;
        return false;
    }
    if (FloorAt(Bot, Trail.BeyondDoor, Goal) && Bot.PointReachable(Goal))
    {
        Trail.Door = None;
        MoveAlong(Bot, Goal);
        return true;
    }
    if (Level.TimeSeconds < Trail.WaitUntil)
        return true;
    Trail.Door = None;
    if (Bot.GetStateName() == Bot.Class.Name)
        Bot.GotoState('Roaming');
    return false;
}

function bool TryUseLever(Bots Bot, Lever LeverActor)
{
    local rotator Facing;
    if (!Bot.LineOfSightTo(LeverActor) || VSize(Bot.Location - LeverActor.Location) > Bot.CollisionRadius + 64)
        return false;
    Facing = rotator(LeverActor.Location - Bot.Location);
    Facing.Pitch = 0;
    Bot.SetRotation(Facing);
    Bot.DesiredRotation = Facing;
    return LeverActor.CanBeUsed(Bot) && LeverActor.UseTrigger(Bot);
}

function bool WalkToLever(Bots Bot, Lever LeverActor)
{
    local vector Goal;
    if (!FloorAt(Bot, LeverActor.Location, Goal) || !Bot.PointReachable(Goal))
        return false;
    MoveAlong(Bot, Goal);
    return true;
}

function bool StartLeverApproach(Bots Bot, Mover Door, Lever LeverActor, vector Beyond, out BotTrail Trail)
{
    if (!WalkToLever(Bot, LeverActor))
        return false;
    Trail.Door = Door;
    Trail.DoorLever = LeverActor;
    Trail.BeyondDoor = Beyond;
    Trail.WaitUntil = Level.TimeSeconds + 6;
    return true;
}

function WaitForDoor(Bots Bot, Mover Door, vector Beyond, out BotTrail Trail)
{
    Trail.Door = Door;
    Trail.DoorLever = None;
    Trail.BeyondDoor = Beyond;
    Trail.WaitUntil = Level.TimeSeconds + FClamp(Door.DelayTime + Door.MoveTime[1] + 1, 1.5, 6);
    HoldPosition(Bot);
}

function bool TryDoor(Bots Bot, Mover Door, vector Beyond, out BotTrail Trail)
{
    local Lever LeverActor;

    if (IsLift(Door) || Level.TimeSeconds < Trail.NextInteraction)
        return false;
    Trail.NextInteraction = Level.TimeSeconds + 4;
    Bot.SpecialGoal = None;
    if (Door.bOpening || Door.HandleDoor(Bot))
    {
        LeverActor = Lever(Bot.SpecialGoal);
        if (LeverActor != None && LeverActor.Event == Door.Tag)
        {
            if (!TryUseLever(Bot, LeverActor))
                return StartLeverApproach(Bot, Door, LeverActor, Beyond, Trail);
        }
        else if (Bot.SpecialGoal != None && Bot.ActorReachable(Bot.SpecialGoal))
        {
            Bot.MoveTarget = Bot.SpecialGoal;
            Bot.GotoState('Roaming', 'Moving');
            return true;
        }
        WaitForDoor(Bot, Door, Beyond, Trail);
        return true;
    }
    if (Door.Tag == '')
        return false;
    foreach RadiusActors(class'Lever', LeverActor, 450, Bot.Location)
    {
        if (LeverActor.Event != Door.Tag || !Bot.LineOfSightTo(LeverActor))
            continue;
        if (TryUseLever(Bot, LeverActor))
        {
            WaitForDoor(Bot, Door, Beyond, Trail);
            return true;
        }
        if (StartLeverApproach(Bot, Door, LeverActor, Beyond, Trail))
            return true;
    }
    return false;
}

function bool TryBoardLift(Bots Bot, out BotTrail Trail)
{
    local Mover Lift;
    local vector Platform, Goal, Floor, SurfaceNormal;
    if (Level.TimeSeconds < Trail.NextInteraction)
        return false;
    foreach RadiusActors(class'Mover', Lift, 380, Bot.Location)
    {
        if (!IsLift(Lift) || Lift.bInterpolating)
            continue;
        Platform = Lift.Location;
        if (LiftCenter(Lift.myMarker) != None)
            Platform = Lift.myMarker.Location;
        if (VSize2D(Platform - Bot.Location) < 45 || Abs(Platform.Z - Bot.Location.Z) > 100)
            continue;
        Platform.Z += Bot.CollisionHeight + 30;
        if (Bot.Trace(Floor, SurfaceNormal, Platform - vect(0,0,155), Platform, false) != Lift
            || SurfaceNormal.Z < 0.7)
            continue;
        Goal = Floor + vect(0,0,1) * (Bot.CollisionHeight + 2);
        if (Abs(Goal.Z - Bot.Location.Z) > Bot.MaxStepHeight + 12 || !Bot.PointReachable(Goal))
            continue;
        MoveAlong(Bot, Goal);
        Trail.NextInteraction = Level.TimeSeconds + 1;
        return true;
    }
    Trail.NextInteraction = Level.TimeSeconds + 0.75;
    return false;
}

function bool FindLocalRoute(Bots Bot, out BotTrail Trail, optional bool bObjective, optional vector Target)
{
    local vector Direction, Desired, Goal, BestGoal, Hit, HitNormal, Beyond;
    local rotator Facing;
    local Actor Obstacle;
    local Mover Door;
    local int Probe;
    local float Score, BestScore, Offset, Range, MinimumStep;

    BestScore = -10000;
    Offset = FRand() * 65536;
    for (Probe = 0; Probe < 24; Probe++)
    {
        if (Probe < 14)
        {
            Facing.Yaw = int(Offset) + Probe * 4681;
            Range = 260 + 260 * FRand();
            MinimumStep = 85;
        }
        else
        {
            if (!bObjective || BestScore > 160)
                break;
            Facing.Yaw = int(Offset) + Probe * 6553;
            Range = 80 + 60 * FRand();
            MinimumStep = 38;
        }
        Direction = vector(Facing);
        Desired = Bot.Location + Direction * Range;
        Obstacle = Bot.Trace(Hit, HitNormal, Desired, Bot.Location, false);
        if (Obstacle != None)
        {
            if (Door == None && Mover(Obstacle) != None && VSize(Hit - Bot.Location) < 170)
            {
                Door = Mover(Obstacle);
                Beyond = Hit + Direction * 180;
            }
            Desired = Hit - Direction * (Bot.CollisionRadius + 12);
            if (VSize(Desired - Bot.Location) < MinimumStep)
                continue;
        }
        if (!FloorAt(Bot, Desired, Goal) || !Bot.PointReachable(Goal))
            continue;
        Score = MovementScore(Bot, Trail, Goal, Direction);
        if (bObjective)
            Score += 1.6 * (VSize(Target - Bot.Location) - VSize(Target - Goal));
        if (Score > BestScore)
        {
            BestGoal = Goal;
            BestScore = Score;
        }
    }
    if (Door != None && (BestScore < 200 || FRand() < 0.22) && TryDoor(Bot, Door, Beyond, Trail))
        return true;
    if (TryBoardLift(Bot, Trail))
        return true;
    if (BestScore == -10000)
        return false;
    MoveAlong(Bot, BestGoal);
    return true;
}

function bool ContinueTraversal(Bots Bot)
{
    local int Slot;
    Slot = GetTrail(Bot);
    return Slot >= 0 && HandlePendingTravel(Bot, Trails[Slot]);
}

function bool FollowObjective(Bots Bot, vector Target)
{
    local int Slot;
    Slot = GetTrail(Bot);
    if (Slot < 0)
        return false;
    if (Level.TimeSeconds < Trails[Slot].NextObjectiveRoute && Bot.IsInState('Wandering')
        && VSize(Target - Trails[Slot].LastObjective) < 120 && VSize(Bot.Velocity) > 15)
        return true;
    RecordVisit(Bot, Trails[Slot]);
    if (!FindLocalRoute(Bot, Trails[Slot], true, Target))
        return false;
    Trails[Slot].LastObjective = Target;
    Trails[Slot].NextObjectiveRoute = Level.TimeSeconds + 1.1;
    return true;
}

function GuideBot(Bots Bot, out BotTrail Trail)
{
    local Mover Lift;
    if (Bot.Enemy != None)
    {
        if ((Trail.Door != None || Trail.Lift != None) && Bot.GetStateName() == Bot.Class.Name)
            Bot.GotoState('Hunting');
        Trail.Door = None;
        Trail.DoorLever = None;
        Trail.Lift = None;
        Trail.Stalled = 0;
        return;
    }
    if (HandlePendingTravel(Bot, Trail))
        return;
    Lift = Mover(Bot.Base);
    if (Lift != None && IsLift(Lift) && (Lift.bInterpolating || Level.TimeSeconds >= Trail.NextInteraction))
    {
        if (!Lift.bInterpolating)
            Lift.HandleDoor(Bot);
        Trail.Lift = Lift;
        Trail.LiftHeight = Lift.Location.Z;
        Trail.WaitUntil = Level.TimeSeconds + 6;
        Trail.NextInteraction = Level.TimeSeconds + 10;
        HoldPosition(Bot);
        return;
    }
    if (Bot.Physics != PHYS_Walking || !(Bot.IsInState('Roaming') || Bot.IsInState('Wandering')))
        return;
    RecordVisit(Bot, Trail);
    if (VSize(Bot.Velocity) > 15)
    {
        Trail.Stalled = 0;
        return;
    }
    Trail.Stalled++;
    if (Trail.Stalled >= 3 || (!bHasPaths && Trail.Stalled >= 1))
        FindLocalRoute(Bot, Trail);
}

function Timer()
{
    local Pawn Participant;
    local Bots Bot;
    local int Slot;

    if (Level.Game.bGameEnded || Level.NextURL != "")
        return;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
    {
        Bot = Bots(Participant);
        if (Bot == None || Bot.bDeleteMe || Bot.Health <= 0 || Bot.bHidden || QueueZone(Bot.Region.Zone) != None
            || (Level.Game.IsA('PaydorHeadBall') && LimbWeapon(Bot.Weapon) != None))
            continue;
        Slot = GetTrail(Bot);
        if (Slot >= 0)
            GuideBot(Bot, Trails[Slot]);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
