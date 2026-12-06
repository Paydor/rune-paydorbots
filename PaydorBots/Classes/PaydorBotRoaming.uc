class PaydorBotRoaming extends Info;

const AreaRadius = 225;
const LongExplorationDistance = 520;
const ShortExplorationDistance = 260;

enum ETerrainMove
{
    TM_None,
    TM_Drop,
    TM_Jump,
    TM_Climb,
    TM_JumpPad
};

enum EArenaPreparation
{
    AP_Weapon,
    AP_Shield,
    AP_Queue
};

struct RouteFailure
{
    var vector From, Toward;
    var float Until;
    var int Attempts;
};

struct BotTrail
{
    var Bots Pawn;
    var vector Visit[8];
    var int LastVisit, VisitCount, Stalled;
    var vector Heading, ProgressOrigin, BlockedDirection, Landing;
    var float LastProgress, AvoidUntil, TerrainUntil, NextTerrain;
    var ETerrainMove Terrain;
    var Actor Pad;
    var vector PadExit, PadVelocity;
    var float PadStart, NextPad;
    var bool bPadLaunched;
    var bool bAvoidLedges, bStopAtLedges, bCanGrabEdges;
    var Mover Door, Lift, FailedDoor;
    var Lever DoorLever;
    var vector BeyondDoor;
    var float WaitUntil, NextInteraction, RetryDoorAt;
    var float LiftHeight;
    var vector LastObjective;
    var float NextObjectiveRoute;
    var vector RouteStep, RouteOrigin, CrossingStart, LiftStart;
    var float RouteStartedAt, NextSample;
    var RouteFailure FailedRoutes[6];
    var int NextRouteFailure;
    var Mover CrossingDoor;
    var vector CrossingExit;
    var float CrossingUntil;
    var name DebugReason;
    var vector DebugGoal;
    var float NextDebug;
    var vector AreaPositions[8];
    var int NextAreaPosition, AreaPositionCount;
    var float NextAreaSample, ExploreAfter, ExploreUntil, RepathAfter;
    var vector ExplorationGoal, ExplorationOrigin, ExplorationCenter;
    var Actor ExplorationStep;
    var Bots PassingPeer;
    var float PassingUntil, RetryPassingAt;
    var EArenaPreparation ArenaPhase;
    var int ArenaRestarts;
    var Actor ArenaTarget, MissedArenaTarget;
    var float ArenaPhaseUntil, ArenaTargetUntil, NextArenaRoute;
    var Pawn TeamContact, UnreachableContact;
    var bool bFlankContact;
    var vector ContactOrigin, FlankGoal;
    var float ContactProgressAt, ContactRecheckAt;
};

var BotTrail Trails[32];
var bool bHasPaths;
var PaydorFloorProbe FloorProbe;
var PaydorNavigation Navigation;
var bool bDebugRoutes;

event PostBeginPlay()
{
    local NavigationPoint Waypoint;

    Super.PostBeginPlay();
    Navigation = Spawn(class'PaydorNavigation');
    for (Waypoint = Level.NavigationPointList; Waypoint != None; Waypoint = Waypoint.NextNavigationPoint)
        if (Waypoint.NumPaths() > 0)
        {
            bHasPaths = true;
            break;
        }
    SetTimer(0.25, true);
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
        Trails[EmptySlot].FailedDoor = None;
        Trails[EmptySlot].DoorLever = None;
        Trails[EmptySlot].Lift = None;
        Trails[EmptySlot].NextInteraction = 0;
        Trails[EmptySlot].NextObjectiveRoute = 0;
        Trails[EmptySlot].RouteStartedAt = 0;
        Trails[EmptySlot].CrossingDoor = None;
        Trails[EmptySlot].DebugReason = '';
        Trails[EmptySlot].NextDebug = 0;
        Trails[EmptySlot].NextRouteFailure = 0;
        for (Slot = 0; Slot < ArrayCount(Trails[EmptySlot].FailedRoutes); Slot++)
            Trails[EmptySlot].FailedRoutes[Slot].Until = 0;
        Trails[EmptySlot].NextSample = Level.TimeSeconds + FRand();
        Trails[EmptySlot].TeamContact = None;
        Trails[EmptySlot].UnreachableContact = None;
        Trails[EmptySlot].ContactRecheckAt = 0;
        Trails[EmptySlot].ProgressOrigin = Bot.Location;
        Trails[EmptySlot].LastProgress = Level.TimeSeconds;
        Trails[EmptySlot].AvoidUntil = 0;
        Trails[EmptySlot].NextTerrain = 0;
        Trails[EmptySlot].NextPad = 0;
        Trails[EmptySlot].Pad = None;
        Trails[EmptySlot].Terrain = TM_None;
        Trails[EmptySlot].NextAreaPosition = 0;
        Trails[EmptySlot].AreaPositionCount = 0;
        Trails[EmptySlot].NextAreaSample = Level.TimeSeconds + FRand();
        Trails[EmptySlot].ExploreAfter = 0;
        Trails[EmptySlot].ExploreUntil = 0;
        Trails[EmptySlot].ExplorationStep = None;
        Trails[EmptySlot].PassingPeer = None;
        Trails[EmptySlot].PassingUntil = 0;
        Trails[EmptySlot].RetryPassingAt = 0;
        Trails[EmptySlot].ArenaRestarts = Bot.ArenaRestarts;
        ResetArenaPreparation(Trails[EmptySlot]);
    }
    return EmptySlot;
}

function DebugRoute(Bots Bot, out BotTrail Trail, name Reason, vector Goal)
{
    if (!bDebugRoutes || Level.TimeSeconds < Trail.NextDebug
        || (Trail.DebugReason == Reason && VSize(Trail.DebugGoal - Goal) < 120))
        return;
    Trail.NextDebug = Level.TimeSeconds + 1.5;
    Trail.DebugReason = Reason;
    Trail.DebugGoal = Goal;
    Log(Bot.PlayerReplicationInfo.PlayerName $ " " $ Reason $ " from=" $ Bot.Location
        $ " step=" $ Goal $ " objective=" $ Trail.LastObjective, 'PaydorNavigation');
}

function DebugDecision(Bots Bot, name Reason, vector Goal)
{
    local int Slot;
    if (!bDebugRoutes)
        return;
    Slot = GetTrail(Bot);
    if (Slot >= 0)
        DebugRoute(Bot, Trails[Slot], Reason, Goal);
}

function RememberBlocked(Bots Bot, out BotTrail Trail, vector From, vector Toward)
{
    local int Index, Slot, Attempts;
    Slot = Trail.NextRouteFailure;
    Attempts = 1;
    for (Index = 0; Index < ArrayCount(Trail.FailedRoutes); Index++)
        if (Level.TimeSeconds < Trail.FailedRoutes[Index].Until
            && VSize(Trail.FailedRoutes[Index].From - From) < 125
            && VSize(Trail.FailedRoutes[Index].Toward - Toward) < 135)
        {
            Slot = Index;
            Attempts = Min(3, Trail.FailedRoutes[Index].Attempts + 1);
            break;
        }
    if (Slot == Trail.NextRouteFailure)
        Trail.NextRouteFailure = (Slot + 1) % ArrayCount(Trail.FailedRoutes);
    Trail.FailedRoutes[Slot].From = From;
    Trail.FailedRoutes[Slot].Toward = Toward;
    Trail.FailedRoutes[Slot].Attempts = Attempts;
    Trail.FailedRoutes[Slot].Until = Level.TimeSeconds + 6 + 6 * Attempts;
    DebugRoute(Bot, Trail, 'Blocked', Toward);
}

function float RoutePenalty(int Slot, vector From, vector Toward)
{
    local int Index;
    local vector Gap, FailedDirection;
    local float Penalty;

    if (Slot < 0)
        return 0;
    Gap = Normal(Toward - From);
    for (Index = 0; Index < ArrayCount(Trails[Slot].FailedRoutes); Index++)
        if (Level.TimeSeconds < Trails[Slot].FailedRoutes[Index].Until
            && VSize(Trails[Slot].FailedRoutes[Index].From - From) < 125)
        {
            FailedDirection = Normal(Trails[Slot].FailedRoutes[Index].Toward - Trails[Slot].FailedRoutes[Index].From);
            if (VSize(Trails[Slot].FailedRoutes[Index].Toward - Toward) < 100 || (Gap Dot FailedDirection) > 0.87)
                Penalty = FMax(Penalty, 300 + 150 * Trails[Slot].FailedRoutes[Index].Attempts);
        }
    return Penalty;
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
    Score -= RoutePenalty(GetTrail(Bot), Bot.Location, Goal);
    if (Level.TimeSeconds < Trail.AvoidUntil)
        Score -= 600 * FMax(0, Direction Dot Trail.BlockedDirection);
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

function bool ClearBody(Bots Bot, vector Start, vector End)
{
    local vector Hit, HitNormal, Extent;
    Extent.X = Bot.CollisionRadius * 0.8;
    Extent.Y = Extent.X;
    Extent.Z = Bot.CollisionHeight - 3;
    return Bot.Trace(Hit, HitNormal, End, Start, false, Extent) == None;
}

function bool SafeLanding(Bots Bot, vector Point)
{
    if (FloorProbe == None || FloorProbe.bDeleteMe)
        FloorProbe = Spawn(class'PaydorFloorProbe',,, Bot.Location);
    return FloorProbe != None && FloorProbe.SetLocation(Point)
        && !FloorProbe.Region.Zone.bWaterZone && !FloorProbe.Region.Zone.bPainZone
        && HeadBallZone(FloorProbe.Region.Zone) == None;
}

function float DropImpactSpeed(Bots Bot, float Height)
{
    local float Gravity, DownwardSpeed;
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    DownwardSpeed = FMin(0, Bot.Velocity.Z);
    return Sqrt(DownwardSpeed * DownwardSpeed + 2 * Gravity * FMax(0, Height));
}

function float DropDamage(float ImpactSpeed)
{
    local RB_DeathMatch Deathmatch;
    local RuneMultiPlayer Multiplayer;
    local float Scale;

    if (ImpactSpeed >= 2000)
        return 1000;
    if (ImpactSpeed < 1100)
        return 0;

    Deathmatch = RB_DeathMatch(Level.Game);
    Multiplayer = RuneMultiPlayer(Level.Game);
    Scale = 1.0;
    if ((Deathmatch != None && Deathmatch.bHardCoreMode)
        || (Multiplayer != None && Multiplayer.bHardCoreMode))
        Scale = 1.5;
    else if (Deathmatch == None && Multiplayer == None)
        Scale = FClamp(0.5 + 0.5 * Level.Game.Difficulty, 0.5, 2.0);
    return Scale * 0.15 * (ImpactSpeed - 1050);
}

function bool SafeObjectiveDrop(Bots Bot, vector Landing, vector Target)
{
    local float Speed, Progress;
    Progress = VSize(Target - Bot.Location) - VSize(Target - Landing);
    if (Progress < 70)
        return false;
    if (!Bot.FastTrace(Target, Landing + vect(0,0,20))
        && (Progress < 130 || Abs(Target.Z - Landing.Z) + 145 > Abs(Target.Z - Bot.Location.Z)))
        return false;
    Speed = DropImpactSpeed(Bot, Bot.Location.Z - Landing.Z);
    return Speed < 1925 && DropDamage(Speed + 45) + 4 < Bot.Health;
}

function ETerrainMove CheckTerrain(Bots Bot, vector Direction, float Distance, out vector Goal,
    optional bool bObjective, optional vector Target)
{
    local vector Top, Floor, HitNormal, NearEdge, Apex, Middle;
    local float Rise, TraceDepth;

    TraceDepth = 320;
    if (bObjective)
        TraceDepth = 1800;
    Top = Bot.Location + Direction * Distance;
    Top.Z += 104;
    if (Bot.Trace(Floor, HitNormal, Top - vect(0,0,1) * TraceDepth, Top, false) == None || HitNormal.Z < 0.72)
        return TM_None;
    Goal = Floor + vect(0,0,1) * (Bot.CollisionHeight + 3);
    Rise = Goal.Z - Bot.Location.Z;
    if (Rise > 108 || (Rise < -168 && (!bObjective || !SafeObjectiveDrop(Bot, Goal, Target))))
        return TM_None;
    if (!ClearBody(Bot, Goal, Goal + vect(0,0,12)))
        return TM_None;
    if (Rise < -Bot.MaxStepHeight - 5)
    {
        NearEdge = Goal;
        NearEdge.Z = Bot.Location.Z + 4;
        if (ClearBody(Bot, Bot.Location, NearEdge) && ClearBody(Bot, NearEdge, Goal))
            return TM_Drop;
        return TM_None;
    }
    // PointReachable can include a native jump. Only reject terrain that is actually walkable.
    Middle = Bot.Location + (Goal - Bot.Location) * 0.55;
    if (Rise <= Bot.MaxStepHeight && ClearBody(Bot, Bot.Location, Goal)
        && FloorAt(Bot, Middle, Floor) && Middle.Z - Floor.Z <= Bot.MaxStepHeight + 8)
        return TM_None;

    // Check headroom over the lip and enough clear landing surface for the whole pawn.
    Apex = Bot.Location;
    Apex.Z += FMax(36, Rise + 12);
    Top = Goal;
    Top.Z = Apex.Z;
    if (!ClearBody(Bot, Bot.Location, Apex) || !ClearBody(Bot, Apex, Top)
        || !ClearBody(Bot, Top, Goal))
        return TM_None;
    if (Rise > 38)
    {
        if (Distance > 112)
            return TM_None;
        return TM_Climb;
    }
    return TM_Jump;
}

function StartTerrain(Bots Bot, out BotTrail Trail, ETerrainMove Kind, vector Goal)
{
    local vector Forward, Launch;
    local float Gravity, Height, Duration;
    local rotator Facing;

    Trail.Terrain = Kind;
    Trail.Landing = Goal;
    Trail.TerrainUntil = Level.TimeSeconds + 1.65;
    Trail.NextTerrain = Level.TimeSeconds + 2.5;
    Trail.bAvoidLedges = Bot.bAvoidLedges;
    Trail.bStopAtLedges = Bot.bStopAtLedges;
    Trail.bCanGrabEdges = Bot.bCanGrabEdges;
    Bot.bCanGrabEdges = false;
    if (Kind == TM_Drop)
    {
        Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
        Duration = Sqrt(2 * FMax(0, Bot.Location.Z - Goal.Z) / Gravity);
        Trail.TerrainUntil = Level.TimeSeconds + FMax(1.65, Duration + 1.15);
        MoveAlong(Bot, Goal);
        Bot.bAvoidLedges = false;
        Bot.bStopAtLedges = false;
        return;
    }

    Forward = Goal - Bot.Location;
    Height = Forward.Z;
    Forward.Z = 0;
    Facing = rotator(Forward);
    Bot.GotoState('');
    Bot.SetRotation(Facing);
    Bot.DesiredRotation = Facing;
    Bot.Acceleration = vect(0,0,0);
    Bot.SetPhysics(PHYS_Falling);
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    if (Kind == TM_Climb)
    {
        // Rise against the lip first. Moving forward at takeoff would hit the wall below it.
        Launch.Z = Sqrt(2 * Gravity * (Height + 46));
    }
    else
    {
        Duration = Sqrt(2 * FMax(34, Height + 28) / Gravity) + Sqrt(56 / Gravity);
        Launch = Forward / Duration;
        Launch.Z = Height / Duration + Gravity * Duration * 0.5;
    }
    Bot.Velocity = Launch;
    Bot.PlayJumping(0.05);
}

function SteerDrop(Bots Bot, vector Goal)
{
    local vector Delta, Horizontal;
    local float Gravity, TimeLeft, Speed;

    Delta = Goal - Bot.Location;
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    TimeLeft = (DropImpactSpeed(Bot, -Delta.Z) + FMin(0, Bot.Velocity.Z)) / Gravity;
    Delta.Z = 0;
    Horizontal = Delta / FMax(0.18, TimeLeft);
    Speed = VSize(Horizontal);
    if (Speed > Bot.GroundSpeed)
        Horizontal = Normal(Horizontal) * Bot.GroundSpeed;
    Bot.Velocity.X = Horizontal.X;
    Bot.Velocity.Y = Horizontal.Y;
}

function bool HandleTerrain(Bots Bot, out BotTrail Trail)
{
    local vector Step;
    if (Trail.Terrain == TM_None)
        return false;
    if (Level.TimeSeconds < Trail.TerrainUntil)
    {
        if (Trail.Terrain == TM_Drop && Bot.Physics == PHYS_Falling && Bot.Location.Z >= Trail.Landing.Z)
            SteerDrop(Bot, Trail.Landing);
        if (Trail.Terrain == TM_JumpPad)
            HandlePadFlight(Bot, Trail);
        if (Trail.Terrain == TM_Climb && Bot.Physics == PHYS_Falling && Bot.Velocity.Z > 0
            && Bot.Location.Z > Trail.Landing.Z + 3)
        {
            Step = Trail.Landing;
            Step.Z = Bot.Location.Z;
            if (ClearBody(Bot, Bot.Location, Step) && Bot.Move(Step - Bot.Location))
            {
                Bot.Velocity = vect(0,0,0);
                Bot.PlayStepUp(0.08);
                Trail.Terrain = TM_Jump;
            }
        }
        if (Bot.Physics == PHYS_Falling || (Trail.Terrain == TM_Drop
            && VSize(Bot.Location - Trail.Landing) > Bot.CollisionRadius * 1.5))
            return true;
    }
    if (Trail.Terrain == TM_JumpPad && Trail.bPadLaunched && Bot.Physics == PHYS_Walking && Navigation != None
        && (Bot.Location.Z - Trail.Landing.Z > 65 || VSize(Bot.Location - Trail.PadExit) < 110))
        Navigation.RememberCrossing(Self, Bot, Trail.Pad, Trail.Landing, Bot.Location);
    Bot.bAvoidLedges = Trail.bAvoidLedges;
    Bot.bStopAtLedges = Trail.bStopAtLedges;
    Bot.bCanGrabEdges = Trail.bCanGrabEdges;
    Trail.Terrain = TM_None;
    Trail.Pad = None;
    if (Bot.Physics == PHYS_Walking && Bot.GetStateName() == Bot.Class.Name)
        Bot.GotoState('Roaming');
    return false;
}

function bool PadExit(Bots Bot, Actor Pad, vector Entry, vector Launch, bool bObjective, vector Target,
    bool bAllowSideExit,
    out vector Exit, out float Score)
{
    local rotator Bearing;
    local vector Apex, Probe, Floor, HitNormal, Candidate, Above;
    local Actor Surface;
    local float Gravity, TimeToApex, Cost, Reach, Clearance, Progress;
    local int Direction, Ring;

    Score = -100000;
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    TimeToApex = Launch.Z / Gravity;
    Apex = Entry + Launch * TimeToApex;
    Apex.Z -= 0.5 * Gravity * TimeToApex * TimeToApex + 22;
    Reach = FClamp(Bot.AirSpeed * TimeToApex * 0.8, 160, 650);
    if (Apex.Z - Entry.Z < 75 || !ClearBody(Bot, Entry, Apex))
        return false;
    Clearance = FMax(95, Pad.CollisionRadius + Bot.CollisionRadius + 26);
    Bearing = rotator(Target - Apex);
    Bearing.Pitch = 0;
    for (Ring = 1; Ring <= 3; Ring++)
        for (Direction = 0; Direction < 8; Direction++)
        {
            Probe = Apex + vector(Bearing) * (Ring * Reach / 3);
            Bearing.Yaw += 8192;
            Above = Probe;
            Probe.Z = Entry.Z + 45;
            if (Tarp(Pad) != None)
                Probe.Z = Entry.Z - 125;
            Surface = Bot.Trace(Floor, HitNormal, Probe, Above, false);
            if (Surface == None || Tarp(Surface) != None || HitNormal.Z < 0.7
                || VSize2D(Floor - Pad.Location) < Clearance)
                continue;
            Candidate = Floor + vect(0,0,1) * (Bot.CollisionHeight + 3);
            Cost = (Candidate.Z - Entry.Z) * 0.15 - VSize(Candidate - Above) * 0.10;
            if (bObjective)
            {
                Progress = VSize(Entry - Target) - VSize(Candidate - Target);
                if (!bAllowSideExit && Progress < 60)
                    continue;
                Cost += 1.35 * Progress;
            }
            if (Cost > Score && ClearBody(Bot, Apex, Above) && ClearBody(Bot, Above, Candidate)
                && SafeLanding(Bot, Candidate) && !FloorProbe.Region.Zone.bBounceVelocity)
            {
                Exit = Candidate;
                Score = Cost;
            }
        }
    return Score > -100000;
}

function ConsiderPad(Bots Bot, Actor Pad, vector Entry, vector Launch, bool bObjective, vector Target,
    bool bAllowSideExit,
    out Actor BestPad, out vector BestEntry, out vector BestLaunch, out vector BestExit, out float BestScore)
{
    local float Distance, Score;
    local vector Exit;
    Distance = VSize2D(Entry - Bot.Location);
    if (Distance > 420 || Abs(Entry.Z - Bot.Location.Z) > 160 || Launch.Z < 350
        || !PadExit(Bot, Pad, Entry, Launch, bObjective, Target, bAllowSideExit, Exit, Score))
        return;
    Score -= Distance * 0.45;
    if (Score > BestScore)
    {
        BestPad = Pad;
        BestEntry = Entry;
        BestLaunch = Launch;
        BestExit = Exit;
        BestScore = Score;
    }
}

function bool TryJumpPad(Bots Bot, out BotTrail Trail, bool bObjective, vector Target, optional Actor KnownPad,
    optional bool bAllowSideExit)
{
    local ZoneInfo Zone;
    local Tarp Mat;
    local Actor Pad;
    local vector Entry, Velocity, Exit, Approach, Setup, X, Y, Z, Apex, OverPad;
    local float Score, Distance;

    if (Bot.Physics != PHYS_Walking || Level.TimeSeconds < Trail.NextTerrain
        || Level.TimeSeconds < Trail.NextPad)
        return false;
    Trail.NextPad = Level.TimeSeconds + 1.2;
    Score = -100000;
    foreach RadiusActors(class'Tarp', Mat, 480, Bot.Location)
        if ((KnownPad == None || Mat == KnownPad) && Mat.bCollideActors && Mat.bBlockPlayers && Mat.TossVelocity >= 350)
        {
            GetAxes(Mat.Rotation, X, Y, Z);
            Setup = Mat.Location + vect(0,0,1) * (Mat.CollisionHeight + Bot.CollisionHeight + 3);
            ConsiderPad(Bot, Mat, Setup, Z * Mat.TossVelocity, bObjective, Target, bAllowSideExit,
                Pad, Entry, Velocity, Exit, Score);
        }
    foreach RadiusActors(class'ZoneInfo', Zone, 450, Bot.Location)
        if ((KnownPad == None || Zone == KnownPad) && Zone.bBounceVelocity && Zone.ZoneVelocity.Z >= 350
            && !Zone.bPainZone && !Zone.bWaterZone
            && FloorAt(Bot, Zone.Location, Setup) && SafeLanding(Bot, Setup) && FloorProbe.Region.Zone == Zone)
            ConsiderPad(Bot, Zone, Setup, Zone.ZoneVelocity, bObjective, Target, bAllowSideExit,
                Pad, Entry, Velocity, Exit, Score);
    if (Pad == None)
        return false;

    Distance = VSize2D(Entry - Bot.Location);
    if (Distance > 175)
    {
        Approach = Bot.Location - Entry;
        Approach.Z = 0;
        Setup = Entry + Normal(Approach) * 135;
        if (FloorAt(Bot, Setup, Approach) && Bot.PointReachable(Approach) && SafeLanding(Bot, Approach))
        {
            MoveAlong(Bot, Approach);
            return true;
        }
        return false;
    }
    Apex = Bot.Location;
    Apex.Z = FMax(Apex.Z, Entry.Z) + 48;
    OverPad = Entry;
    OverPad.Z = Apex.Z;
    if (!ClearBody(Bot, Bot.Location, Apex) || !ClearBody(Bot, Apex, OverPad)
        || !ClearBody(Bot, OverPad, Entry))
        return false;

    StartTerrain(Bot, Trail, TM_Jump, Entry);
    Trail.Terrain = TM_JumpPad;
    Trail.Pad = Pad;
    Trail.PadVelocity = Velocity;
    Trail.PadExit = Exit;
    Trail.PadStart = Level.TimeSeconds;
    Trail.bPadLaunched = false;
    Trail.TerrainUntil = Level.TimeSeconds + 2;
    Trail.NextPad = Level.TimeSeconds + 5;
    return true;
}

function bool ApproachShotPad(Bots Bot, Tarp Pad, vector Goal)
{
    local int Slot;
    Slot = GetTrail(Bot);
    return Slot >= 0 && TryJumpPad(Bot, Trails[Slot], true, Goal, Pad, true);
}

function bool IsPadFlight(Bots Bot)
{
    local int Slot;
    Slot = GetTrail(Bot);
    return Slot >= 0 && Trails[Slot].Terrain == TM_JumpPad && Trails[Slot].bPadLaunched
        && Bot.Physics == PHYS_Falling;
}

function WatchTarpBounce(Bots Bot, out BotTrail Trail)
{
    local Tarp Mat;
    local HeadBallZone Goal, Basket;
    local vector X, Y, Z, Entry, Target, Exit;
    local float Distance, BestDistance, Score;

    if (Bot.Physics != PHYS_Falling || Bot.Velocity.Z < 260
        || (Trail.Terrain != TM_None && Trail.Terrain != TM_Jump))
        return;
    foreach RadiusActors(class'Tarp', Mat, 330, Bot.Location)
    {
        if (!Mat.bCollideActors || !Mat.bBlockPlayers || Mat.TossVelocity < 350
            || Bot.Velocity.Z < Mat.TossVelocity * 0.50
            || Abs(Bot.Location.Z - Mat.Location.Z) > 240
            || VSize2D(Bot.Location - Mat.Location) > Mat.CollisionRadius + Bot.CollisionRadius + 22)
            continue;
        Entry = Mat.Location + vect(0,0,1) * (Mat.CollisionHeight + Bot.CollisionHeight + 3);
        Target = Mat.Location + vector(Bot.Rotation) * 360;
        if (Level.TimeSeconds < Trail.NextObjectiveRoute + 0.8 && Trail.NextObjectiveRoute > 0)
            Target = Trail.LastObjective;
        if (Bot.HeadBallItem != None)
        {
            Basket = None;
            BestDistance = 650;
            foreach RadiusActors(class'HeadBallZone', Goal, 680, Mat.Location)
            {
                Distance = VSize(Goal.Location - Mat.Location);
                if (Distance < BestDistance && class'PaydorHeadBallAI'.static.GoalAllowsTeam(
                    Goal, Bot.PlayerReplicationInfo.Team))
                {
                    BestDistance = Distance;
                    Basket = Goal;
                }
            }
            if (Basket != None)
                Target = Basket.Location;
        }
        GetAxes(Mat.Rotation, X, Y, Z);
        if (!PadExit(Bot, Mat, Entry, Z * Mat.TossVelocity, true, Target, true, Exit, Score))
            continue;
        if (Trail.Terrain == TM_None)
        {
            Trail.bAvoidLedges = Bot.bAvoidLedges;
            Trail.bStopAtLedges = Bot.bStopAtLedges;
            Trail.bCanGrabEdges = Bot.bCanGrabEdges;
        }
        Bot.bCanGrabEdges = false;
        Trail.Terrain = TM_JumpPad;
        Trail.Pad = Mat;
        Trail.Landing = Entry;
        Trail.PadExit = Exit;
        Trail.bPadLaunched = true;
        Trail.TerrainUntil = Level.TimeSeconds + 3.8;
        Trail.NextPad = Level.TimeSeconds + 3.8;
        DebugRoute(Bot, Trail, 'LeaveJumpPad', Exit);
        return;
    }
}

function HandlePadFlight(Bots Bot, out BotTrail Trail)
{
    local vector Delta, Forward;
    local float Gravity, Discriminant, Duration;

    if (Bot.Physics != PHYS_Falling || Trail.Pad == None)
        return;
    if (!Trail.bPadLaunched)
    {
        if (Level.TimeSeconds < Trail.PadStart + 0.25 || VSize2D(Bot.Location - Trail.Landing) > 110
            || Bot.Velocity.Z < FMax(230, Trail.PadVelocity.Z * 0.68))
            return;
        Trail.bPadLaunched = true;
        Trail.TerrainUntil = Level.TimeSeconds + 3.8;
        DebugRoute(Bot, Trail, 'LeaveJumpPad', Trail.PadExit);
    }
    Gravity = FMax(300, -Bot.Region.Zone.ZoneGravity.Z);
    Delta = Trail.PadExit - Bot.Location;
    Discriminant = Bot.Velocity.Z * Bot.Velocity.Z - 2 * Gravity * Delta.Z;
    if (Discriminant < 0)
        return;
    Duration = FMax(0.20, (Bot.Velocity.Z + Sqrt(Discriminant)) / Gravity);
    Delta.Z = 0;
    Forward = Normal(Delta) * FMin(Bot.AirSpeed, VSize(Delta) / Duration);
    Bot.Velocity.X = Forward.X;
    Bot.Velocity.Y = Forward.Y;
}

function bool FindTerrainRoute(Bots Bot, out BotTrail Trail, bool bObjective, vector Target, float WalkingScore)
{
    local int Index;
    local rotator Facing;
    local vector Goal, Direction, BestGoal;
    local float Score, BestScore, Distance;
    local ETerrainMove Kind, BestKind;

    if (Level.TimeSeconds < Trail.NextTerrain || Bot.Region.Zone.bWaterZone)
        return false;
    if (TryJumpPad(Bot, Trail, bObjective, Target))
        return true;
    if (bObjective)
        Facing = rotator(Target - Bot.Location);
    else
        Facing = Bot.Rotation;
    Facing.Pitch = 0;
    BestScore = FMax(WalkingScore + 35, -250);
    for (Index = 0; Index < 12; Index++)
    {
        Direction = vector(Facing);
        Facing.Yaw += 8192;
        Distance = 98;
        if (Index >= 8)
            Distance = 174;
        if (Index == 7)
            Facing.Yaw += 4096;
        Kind = CheckTerrain(Bot, Direction, Distance, Goal, bObjective, Target);
        if (Kind == TM_None)
            continue;
        Score = MovementScore(Bot, Trail, Goal, Direction) - 25;
        if (Kind == TM_Drop)
            Score -= 4 * DropDamage(DropImpactSpeed(Bot, Bot.Location.Z - Goal.Z));
        if (bObjective)
            Score += 2.0 * (VSize(Target - Bot.Location) - VSize(Target - Goal));
        if (Score > BestScore && SafeLanding(Bot, Goal))
        {
            BestScore = Score;
            BestGoal = Goal;
            BestKind = Kind;
        }
    }
    if (BestKind == TM_None)
        return false;
    StartTerrain(Bot, Trail, BestKind, BestGoal);
    return true;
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
    if (HandleTerrain(Bot, Trail))
        return true;
    if (Trail.CrossingDoor != None)
    {
        if (VSize(Bot.Location - Trail.CrossingExit) < 65)
        {
            if (Navigation != None)
                Navigation.RememberCrossing(Self, Bot, Trail.CrossingDoor, Trail.CrossingStart, Bot.Location);
            Trail.CrossingDoor = None;
        }
        else if (Level.TimeSeconds >= Trail.CrossingUntil)
        {
            RememberBlocked(Bot, Trail, Trail.CrossingStart, Trail.CrossingExit);
            Trail.CrossingDoor = None;
        }
        else if (Bot.IsInState('Wandering'))
            return true;
    }
    if (Trail.Lift != None)
    {
        if (Bot.Base == Trail.Lift && Level.TimeSeconds < Trail.WaitUntil
            && (Trail.Lift.bInterpolating || Abs(Trail.Lift.Location.Z - Trail.LiftHeight) < 35))
            return true;
        if (Navigation != None && Abs(Bot.Location.Z - Trail.LiftStart.Z) > 75
            && Bot.Physics == PHYS_Walking)
            Navigation.RememberCrossing(Self, Bot, Trail.Lift, Trail.LiftStart, Bot.Location);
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
        MarkDoorBlocked(Bot, Trail);
        return false;
    }
    if (FloorAt(Bot, Trail.BeyondDoor, Goal) && Bot.PointReachable(Goal))
    {
        Trail.CrossingDoor = Trail.Door;
        Trail.CrossingExit = Goal;
        Trail.CrossingUntil = Level.TimeSeconds + 2.5;
        Trail.Door = None;
        MoveAlong(Bot, Goal);
        return true;
    }
    if (Level.TimeSeconds < Trail.WaitUntil)
        return true;
    MarkDoorBlocked(Bot, Trail);
    if (Bot.GetStateName() == Bot.Class.Name)
        Bot.GotoState('Roaming');
    return false;
}

function MarkDoorBlocked(Bots Bot, out BotTrail Trail)
{
    RememberBlocked(Bot, Trail, Trail.CrossingStart, Trail.BeyondDoor);
    Trail.FailedDoor = Trail.Door;
    Trail.RetryDoorAt = Level.TimeSeconds + 12;
    Trail.Door = None;
    Trail.DoorLever = None;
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
    Trail.CrossingStart = Bot.Location;
    Trail.DoorLever = LeverActor;
    Trail.BeyondDoor = Beyond;
    Trail.WaitUntil = Level.TimeSeconds + 6;
    return true;
}

function WaitForDoor(Bots Bot, Mover Door, vector Beyond, out BotTrail Trail)
{
    if (Trail.Door != Door)
        Trail.CrossingStart = Bot.Location;
    Trail.Door = Door;
    Trail.DoorLever = None;
    Trail.BeyondDoor = Beyond;
    Trail.WaitUntil = Level.TimeSeconds + FClamp(Door.DelayTime + Door.MoveTime[1] + 1, 1.5, 6);
    HoldPosition(Bot);
}

function bool TryDoor(Bots Bot, Mover Door, vector Beyond, out BotTrail Trail)
{
    local Lever LeverActor;

    if (IsLift(Door) || Level.TimeSeconds < Trail.NextInteraction
        || (Trail.FailedDoor == Door && Level.TimeSeconds < Trail.RetryDoorAt))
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

function bool TryBoardLift(Bots Bot, out BotTrail Trail, optional Mover KnownLift)
{
    local Mover Lift;
    local vector Platform, Goal, Floor, SurfaceNormal;
    if (Level.TimeSeconds < Trail.NextInteraction)
        return false;
    foreach RadiusActors(class'Mover', Lift, 380, Bot.Location)
    {
        if ((KnownLift != None && Lift != KnownLift) || !IsLift(Lift) || Lift.bInterpolating)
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
    local int Probe, Samples;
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
            if (BestScore > 160)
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
            if (Door == None && Mover(Obstacle) != None && VSize(Hit - Bot.Location) < 170
                && !(Trail.FailedDoor == Obstacle && Level.TimeSeconds < Trail.RetryDoorAt))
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
        if (bObjective && Navigation != None && Samples < 3)
        {
            Navigation.Observe(Self, Bot, Goal);
            Samples++;
        }
        Score = MovementScore(Bot, Trail, Goal, Direction);
        if (bObjective)
            Score += 1.6 * (VSize(Target - Bot.Location) - VSize(Target - Goal));
        if (Score > BestScore)
        {
            BestGoal = Goal;
            BestScore = Score;
        }
    }
    if (Door != None && (BestScore < 200 || Trail.Stalled >= 4 || FRand() < 0.22)
        && TryDoor(Bot, Door, Beyond, Trail))
        return true;
    if (TryBoardLift(Bot, Trail))
        return true;
    if ((BestScore < 145 || (bObjective && Abs(Target.Z - Bot.Location.Z) > 45))
        && FindTerrainRoute(Bot, Trail, bObjective, Target, BestScore))
        return true;
    if (BestScore == -10000)
        return false;
    MoveAlong(Bot, BestGoal);
    DebugRoute(Bot, Trail, 'LocalDetour', BestGoal);
    return true;
}

function bool ContinueTraversal(Bots Bot, optional bool bPrioritizeTarget)
{
    local int Slot;
    Slot = GetTrail(Bot);
    if (Slot < 0)
        return false;
    if (bPrioritizeTarget && Trails[Slot].ExploreUntil > 0)
    {
        Trails[Slot].ExploreUntil = 0;
        Trails[Slot].AreaPositionCount = 0;
    }
    return HandlePendingTravel(Bot, Trails[Slot]) || Level.TimeSeconds < Trails[Slot].ExploreUntil;
}

function bool StayedInArea(Bots Bot, out BotTrail Trail, out vector Center)
{
    local int Index;

    if (Level.TimeSeconds < Trail.NextAreaSample)
        return false;
    Trail.NextAreaSample = Level.TimeSeconds + 1.5;
    Trail.AreaPositions[Trail.NextAreaPosition] = Bot.Location;
    Trail.NextAreaPosition = (Trail.NextAreaPosition + 1) % ArrayCount(Trail.AreaPositions);
    Trail.AreaPositionCount = Min(Trail.AreaPositionCount + 1, ArrayCount(Trail.AreaPositions));
    if (Trail.AreaPositionCount < ArrayCount(Trail.AreaPositions) || Level.TimeSeconds < Trail.ExploreAfter)
        return false;

    Center = vect(0,0,0);
    for (Index = 0; Index < Trail.AreaPositionCount; Index++)
        Center += Trail.AreaPositions[Index];
    Center /= Trail.AreaPositionCount;
    for (Index = 0; Index < Trail.AreaPositionCount; Index++)
        if (VSize(Trail.AreaPositions[Index] - Center) > AreaRadius)
            return false;
    return true;
}

function bool FindExplorationGoal(Bots Bot, BotTrail Trail, vector Center, float Range, out vector Goal)
{
    local rotator Bearing;
    local vector Direction, Candidate;
    local NavigationPoint Point;
    local int Index, PathChecks;
    local float Score, BestScore, Distance;

    BestScore = -10000;
    Bearing.Yaw = int(FRand() * 65536);
    for (Index = 0; Index < 12; Index++)
    {
        Direction = vector(Bearing);
        Bearing.Yaw += 5461;
        if (!FloorAt(Bot, Bot.Location + Direction * Range, Candidate)
            || VSize(Candidate - Center) <= AreaRadius || !Bot.PointReachable(Candidate))
            continue;
        Score = MovementScore(Bot, Trail, Candidate, Direction);
        if (Score > BestScore && SafeLanding(Bot, Candidate))
        {
            BestScore = Score;
            Goal = Candidate;
        }
    }
    if (BestScore > -10000 || !bHasPaths)
        return BestScore > -10000;

    for (Point = Level.NavigationPointList; Point != None && PathChecks < 8; Point = Point.NextNavigationPoint)
    {
        if (PathNode(Point) == None || VSize(Point.Location - Center) <= AreaRadius)
            continue;
        Direction = Point.Location - Bot.Location;
        Distance = VSize(Direction);
        if (Abs(Distance - Range) > Range * 0.28)
            continue;
        Score = MovementScore(Bot, Trail, Point.Location, Normal(Direction)) - 2 * Abs(Distance - Range);
        if (Score <= BestScore || !SafeLanding(Bot, Point.Location))
            continue;
        PathChecks++;
        if (Bot.FindPathTo(Point.Location,, true) != None)
        {
            BestScore = Score;
            Goal = Point.Location;
        }
    }
    return BestScore > -10000;
}

function StartExploring(Bots Bot, out BotTrail Trail, vector Center)
{
    local vector Away;

    if (!FindExplorationGoal(Bot, Trail, Center, LongExplorationDistance, Trail.ExplorationGoal)
        && !FindExplorationGoal(Bot, Trail, Center, ShortExplorationDistance, Trail.ExplorationGoal))
    {
        Away = Bot.Location - Center;
        Away.Z = 0;
        if (VSize(Away) < 30)
            Away = vector(Bot.Rotation);
        Trail.ExplorationGoal = Bot.Location + Normal(Away) * ShortExplorationDistance;
    }
    Trail.ExplorationOrigin = Bot.Location;
    Trail.ExplorationCenter = Center;
    Trail.ExplorationStep = None;
    Trail.ExploreUntil = Level.TimeSeconds + 14;
    Trail.RepathAfter = 0;
    DebugRoute(Bot, Trail, 'Explore', Trail.ExplorationGoal);
}

function bool ContinueExploring(Bots Bot, out BotTrail Trail)
{
    local Actor Step;
    local bool bStalled, bFollowingStep, bWalkingToGoal;
    local float StopDistance;

    if (Trail.ExploreUntil == 0)
        return false;
    StopDistance = Bot.CollisionRadius + 40;
    if (Level.TimeSeconds >= Trail.ExploreUntil || (VSize(Bot.Location - Trail.ExplorationGoal) < StopDistance
        && VSize(Bot.Location - Trail.ExplorationCenter) > AreaRadius))
    {
        Trail.ExploreUntil = 0;
        Trail.ExploreAfter = Level.TimeSeconds + 3;
        Trail.AreaPositionCount = 0;
        return false;
    }
    if (Level.TimeSeconds < Trail.RepathAfter)
        return true;
    Trail.RepathAfter = Level.TimeSeconds + 0.75;
    bStalled = VSize(Bot.Location - Trail.ExplorationOrigin) < 25;
    Trail.ExplorationOrigin = Bot.Location;
    bWalkingToGoal = Bot.IsInState('Wandering') && VSize(Bot.Destination - Trail.ExplorationGoal) < 12;
    if (!(bStalled && bWalkingToGoal) && Bot.PointReachable(Trail.ExplorationGoal)
        && SafeLanding(Bot, Trail.ExplorationGoal))
    {
        if (!bWalkingToGoal)
            MoveAlong(Bot, Trail.ExplorationGoal);
        return true;
    }
    bFollowingStep = Trail.ExplorationStep != None && Bot.MoveTarget == Trail.ExplorationStep
        && Bot.IsInState('Roaming') && VSize(Bot.Location - Trail.ExplorationStep.Location) > StopDistance;
    if (bFollowingStep && !bStalled)
        return true;
    if (bHasPaths)
        Step = Bot.FindPathTo(Trail.ExplorationGoal,, true);
    if (Step != None && VSize(Step.Location - Bot.Location) > StopDistance
        && !(bStalled && bFollowingStep && Step == Trail.ExplorationStep))
    {
        Trail.ExplorationStep = Step;
        Bot.MoveTarget = Step;
        Bot.PlayMoving();
        Bot.GotoState('Roaming', 'Moving');
    }
    else if (bStalled || !Bot.IsInState('Wandering') || VSize(Bot.Destination - Bot.Location) < StopDistance)
        FindLocalRoute(Bot, Trail, true, Trail.ExplorationGoal);
    return true;
}

function bool FollowObjective(Bots Bot, vector Target, optional Actor TargetActor)
{
    local int Slot;
    Slot = GetTrail(Bot);
    if (Slot < 0)
        return false;
    if (Bot.bPauseForPassing || HandlePendingTravel(Bot, Trails[Slot]))
        return true;
    return FollowRoute(Bot, Trails[Slot], Target, TargetActor);
}

function bool FollowRoute(Bots Bot, out BotTrail Trail, vector Target, Actor TargetActor)
{
    local vector Step;
    local Actor NativeStep, Crossing;
    local bool bSameTarget, bHaveStep;
    local float Now;
    local int Slot;

    Now = Level.TimeSeconds;
    bSameTarget = VSize(Trail.LastObjective - Target) < 110;
    if (bSameTarget && Now < Trail.NextObjectiveRoute)
        return true;
    if (bSameTarget && Trail.RouteStartedAt > 0 && Now - Trail.RouteStartedAt >= 0.9
        && VSize(Bot.Location - Trail.RouteOrigin) < 32 && VSize(Trail.RouteStep - Bot.Location) > 42)
    {
        RememberBlocked(Bot, Trail, Trail.RouteOrigin, Trail.RouteStep);
        Trail.RouteStartedAt = 0;
    }

    Trail.LastObjective = Target;
    Trail.NextObjectiveRoute = Now + 0.55;
    if (VSize(Bot.Location - Target) < 29)
        return true;
    if ((TargetActor != None && Bot.ActorReachable(TargetActor)) || Bot.PointReachable(Target))
    {
        Step = Target;
        bHaveStep = Abs(Step.Z - Bot.Location.Z) < Bot.MaxStepHeight + 20;
    }
    if (!bHaveStep && bHasPaths)
    {
        if (TargetActor != None)
            NativeStep = Bot.FindPathToward(TargetActor,, true);
        else
            NativeStep = Bot.FindPathTo(Target,, true);
        if (NativeStep != None)
        {
            Step = NativeStep.Location;
            bHaveStep = true;
        }
    }
    Slot = GetTrail(Bot);
    if (bHaveStep && (VSize(Step - Bot.Location) < 32 || RoutePenalty(Slot, Bot.Location, Step) > 0))
        bHaveStep = false;
    if (!bHaveStep && Navigation != None)
    {
        NativeStep = None;
        Crossing = Navigation.FindCrossing(Self, Bot, Target, Step, Trail.CrossingDoor, Trail.FailedDoor,
            Trail.RetryDoorAt, Slot);
        if (Crossing != None && UseKnownCrossing(Bot, Trail, Crossing, Step))
            return true;
        bHaveStep = Navigation.FindRoute(Self, Bot, Target, Step,, Slot);
    }
    if (bHaveStep)
    {
        if (!Bot.IsInState('PaydorTravel') || VSize(Trail.RouteStep - Step) > 28
            || VSize(Bot.Velocity) < 10)
        {
            Trail.RouteStep = Step;
            if (Trail.RouteStartedAt <= 0 || VSize(Bot.Location - Trail.RouteOrigin) >= 32
                || !bSameTarget)
            {
                Trail.RouteOrigin = Bot.Location;
                Trail.RouteStartedAt = Now;
            }
            if (NativeStep != None && NativeStep.Location == Step)
            {
                DebugRoute(Bot, Trail, 'MapPath', Step);
                Bot.MoveTarget = NativeStep;
                Bot.GotoState('PaydorTravel', 'FollowActor');
            }
            else
            {
                DebugRoute(Bot, Trail, 'Walk', Step);
                Bot.Destination = Step;
                Bot.GotoState('PaydorTravel', 'Moving');
            }
        }
        return true;
    }
    Trail.RouteStartedAt = 0;
    return FindLocalRoute(Bot, Trail, true, Target);
}

function bool UseKnownCrossing(Bots Bot, out BotTrail Trail, Actor Crossing, vector Exit)
{
    local Mover Door;
    local bool bUsingCrossing;

    Door = Mover(Crossing);
    if (Door == None)
        bUsingCrossing = TryJumpPad(Bot, Trail, true, Exit, Crossing);
    else if (IsLift(Door))
        bUsingCrossing = TryBoardLift(Bot, Trail, Door);
    else
        bUsingCrossing = TryDoor(Bot, Door, Exit, Trail);
    if (bUsingCrossing)
        DebugRoute(Bot, Trail, 'KnownCrossing', Exit);
    return bUsingCrossing;
}

function bool ExploreObjective(Bots Bot)
{
    local int Slot;
    Slot = GetTrail(Bot);
    if (Slot < 0)
        return false;
    if (HandlePendingTravel(Bot, Trails[Slot]) || ContinueExploring(Bot, Trails[Slot]))
        return true;
    StartExploring(Bot, Trails[Slot], Bot.Location);
    if (ContinueExploring(Bot, Trails[Slot]))
        return true;
    return FindLocalRoute(Bot, Trails[Slot]);
}

function vector WalkingDirection(Bots Bot)
{
    local vector Direction;
    Direction = Bot.Acceleration;
    Direction.Z = 0;
    if (VSize(Direction) < 10)
    {
        Direction = Bot.Velocity;
        Direction.Z = 0;
        if (VSize(Direction) < 10 && Bot.MoveTimer > 0)
        {
            Direction = Bot.Destination - Bot.Location;
            Direction.Z = 0;
            if (VSize(Direction) < Bot.CollisionRadius)
                return vect(0,0,0);
        }
    }
    return Normal(Direction);
}

function bool WalkablePassPoint(Bots Bot, vector Point, out vector Goal)
{
    return FloorAt(Bot, Point, Goal) && Abs(Goal.Z - Bot.Location.Z) <= Bot.MaxStepHeight
        && ClearBody(Bot, Bot.Location, Goal) && Bot.PointReachable(Goal) && SafeLanding(Bot, Goal);
}

function bool PassStep(Bots Bot, Bots Peer, vector Across, bool bCanJump,
    out vector Goal, out ETerrainMove Terrain)
{
    local vector Direction, Away, Point;
    local int Try;
    local float Distance;

    Away = Bot.Location - Peer.Location;
    Away.Z = 0;
    Away = Normal(Away);
    Distance = FMax(95, (Bot.CollisionRadius + Peer.CollisionRadius) * 2.5);
    for (Try = 0; Try < 2; Try++)
    {
        Direction = Normal(Across + Away * (0.25 + 0.95 * Try));
        if (WalkablePassPoint(Bot, Bot.Location + Direction * Distance, Point))
        {
            Goal = Point;
            Terrain = TM_None;
            return true;
        }
    }
    if (bCanJump)
    {
        Terrain = CheckTerrain(Bot, Normal(Across + Away * 0.4), FMin(108, Distance), Point);
        if ((Terrain == TM_Jump || Terrain == TM_Climb) && SafeLanding(Bot, Point))
        {
            Goal = Point;
            return true;
        }
    }
    Terrain = TM_None;
    return false;
}

function bool RetreatFromPeer(Bots Bot, vector Away, out vector Goal)
{
    return WalkablePassPoint(Bot, Bot.Location + Away * 215, Goal)
        || WalkablePassPoint(Bot, Bot.Location + Away * 105, Goal);
}

function BeginPassing(Bots Bot, Bots Peer, out BotTrail Trail, vector Goal, bool bMove, ETerrainMove Terrain)
{
    Trail.PassingPeer = Peer;
    Trail.PassingUntil = Level.TimeSeconds + 1.15;
    Trail.RetryPassingAt = Level.TimeSeconds + 1.8;
    Bot.bPauseForPassing = true;
    if (Terrain != TM_None)
        StartTerrain(Bot, Trail, Terrain, Goal);
    else if (bMove)
    {
        Bot.Destination = Goal;
        Bot.GotoState('PaydorTravel', 'Passing');
    }
    else
    {
        Bot.Velocity = vect(0,0,0);
        Bot.GotoState('PaydorTravel', 'Hold');
    }
}

function bool ResolvePassing(Bots Bot, out BotTrail Trail)
{
    local Bots Peer;
    local int PeerSlot;
    local vector Gap, Across, Goal, PeerGoal;
    local ETerrainMove Terrain, PeerTerrain;
    local bool bStep, bPeerStep;
    local float Width, Range;

    if (Bot.bPauseForPassing)
    {
        if (Level.TimeSeconds < Trail.PassingUntil && Trail.PassingPeer != None
            && Trail.PassingPeer.Health > 0)
            return true;
        Bot.bPauseForPassing = false;
        if (Bot.ValidEnemy() && !Bot.bHeadBallObjective && !Bot.bArenaPreparing)
            Bot.GotoState('Charging');
        else
            Bot.GotoState('Roaming');
    }

    foreach RadiusActors(class'Bots', Peer, Bot.CollisionRadius + 115, Bot.Location)
    {
        if (Peer == Bot || Peer.Health <= 0 || Peer.bHidden || Peer.Physics != PHYS_Walking
            || Peer.PlayerReplicationInfo == None
            || Peer.bPauseForPassing || (Trail.PassingPeer == Peer && Level.TimeSeconds < Trail.RetryPassingAt)
            || QueueZone(Bot.Region.Zone) != QueueZone(Peer.Region.Zone))
            continue;
        Gap = Peer.Location - Bot.Location;
        if (Abs(Gap.Z) > 0.65 * (Bot.CollisionHeight + Peer.CollisionHeight))
            continue;
        Gap.Z = 0;
        Range = VSize(Gap);
        Width = Bot.CollisionRadius + Peer.CollisionRadius;
        if (Range < 1 || Range > Width + 53 || !Bot.FastTrace(Peer.Location, Bot.Location))
            continue;
        Gap /= Range;
        if (((WalkingDirection(Bot) - WalkingDirection(Peer)) Dot Gap) < 0.55)
            continue;
        if (Range > Width + 16 && (Bot.Enemy == Peer || Peer.Enemy == Bot)
            && (Bot.InMeleeRange(Peer) || Peer.InMeleeRange(Bot)))
            continue;
        if ((Bot.Weapon != None && Bot.Weapon.IsInState('Swinging'))
            || (Peer.Weapon != None && Peer.Weapon.IsInState('Swinging')))
            continue;
        PeerSlot = GetTrail(Peer);
        if (PeerSlot < 0 || Trails[PeerSlot].Terrain != TM_None
            || Trails[PeerSlot].Lift != None || Trails[PeerSlot].Door != None)
            continue;

        Across = Gap Cross vect(0,0,1);
        // Each bot sees the same passing side in its own direction of travel.
        bStep = PassStep(Bot, Peer, Across, false, Goal, Terrain);
        bPeerStep = PassStep(Peer, Bot, -Across, false, PeerGoal, PeerTerrain);
        if (!bStep && !bPeerStep)
        {
            bStep = PassStep(Bot, Peer, -Across, true, Goal, Terrain);
            bPeerStep = PassStep(Peer, Bot, Across, !bStep, PeerGoal, PeerTerrain);
        }
        if (!bStep && !bPeerStep)
        {
            // In a one-bot-wide passage, give one bot time to back out before traffic resumes.
            if (Bot.PlayerReplicationInfo.PlayerID < Peer.PlayerReplicationInfo.PlayerID)
                bStep = RetreatFromPeer(Bot, -Gap, Goal);
            bPeerStep = !bStep && RetreatFromPeer(Peer, Gap, PeerGoal);
            if (!bStep && !bPeerStep)
                bStep = RetreatFromPeer(Bot, -Gap, Goal);
        }
        if (bStep || bPeerStep)
        {
            BeginPassing(Bot, Peer, Trail, Goal, bStep, Terrain);
            BeginPassing(Peer, Bot, Trails[PeerSlot], PeerGoal, bPeerStep, PeerTerrain);
            return true;
        }
    }
    return false;
}

function ResetArenaPreparation(out BotTrail Trail)
{
    Trail.ArenaPhase = AP_Weapon;
    Trail.ArenaTarget = None;
    Trail.MissedArenaTarget = None;
    Trail.ArenaPhaseUntil = Level.TimeSeconds + 20;
    Trail.NextArenaRoute = 0;
}

function Inventory FindArenaGear(Bots Bot, BotTrail Trail)
{
    local Inventory Item, Best;
    local float Score, BestScore;

    BestScore = 100000;
    foreach AllActors(class'Inventory', Item)
    {
        if (Item == Trail.MissedArenaTarget || Item.Owner != None || Item.bHidden || !Item.IsInState('Pickup')
            || ArenaZone(Item.Region.Zone) != None || !Bot.CanPickup(Item)
            || (Trail.ArenaPhase == AP_Weapon && Weapon(Item) == None)
            || (Trail.ArenaPhase == AP_Shield && Shield(Item) == None))
            continue;
        Score = VSize(Item.Location - Bot.Location);
        if (!Bot.FastTrace(Item.Location, Bot.Location))
            Score += 100;
        if (Weapon(Item) != None && Weapon(Item).A_Defend == 'None')
            Score += 450;
        if (Score < BestScore)
        {
            Best = Item;
            BestScore = Score;
        }
    }
    return Best;
}

function Actor FindArenaQueue(Bots Bot)
{
    local NavigationPoint Point, BestPoint;
    local QueueZone Zone, BestZone;
    local float Distance, BestDistance;

    BestDistance = 100000;
    for (Point = Level.NavigationPointList; Point != None; Point = Point.NextNavigationPoint)
        if (QueueZone(Point.Region.Zone) != None)
        {
            Distance = VSize(Point.Location - Bot.Location);
            if (Distance < BestDistance)
            {
                BestPoint = Point;
                BestDistance = Distance;
            }
        }
    if (BestPoint != None)
        return BestPoint;
    foreach AllActors(class'QueueZone', Zone)
        if (Zone.Region.Zone == Zone)
        {
            Distance = VSize(Zone.Location - Bot.Location);
            if (Distance < BestDistance)
            {
                BestZone = Zone;
                BestDistance = Distance;
            }
        }
    return BestZone;
}

function WalkToArenaTarget(Bots Bot, Actor Target)
{
    FollowObjective(Bot, Target.Location, Target);
}

function HoldArenaBot(Bots Bot)
{
    if (!Bot.IsInState('PaydorTravel') || Bot.Destination != Bot.Location)
    {
        Bot.Destination = Bot.Location;
        Bot.Velocity = vect(0,0,0);
        Bot.GotoState('PaydorTravel', 'Hold');
    }
}

function bool PrepareArenaBot(PaydorArena Arena, Bots Bot, out BotTrail Trail)
{
    local Inventory Item;

    if (Arena.FightIsLive() && Arena.IsPlaying(Bot, 255)
        && ArenaZone(Bot.Region.Zone) != None)
    {
        if (Bot.bArenaPreparing)
        {
            Bot.bArenaPreparing = false;
            Bot.bArenaReadyToQueue = false;
            Bot.GotoState('Roaming');
        }
        return false;
    }
    if (!Bot.bArenaPreparing || Trail.ArenaRestarts != Bot.ArenaRestarts)
    {
        ResetArenaPreparation(Trail);
        Trail.ArenaRestarts = Bot.ArenaRestarts;
        Bot.bArenaPreparing = true;
        Bot.bArenaReadyToQueue = false;
    }
    Bot.Enemy = None;
    if (Arena.IsPlaying(Bot, 255) || Arena.BotQueued(Bot))
    {
        HoldArenaBot(Bot);
        return true;
    }

    if (Trail.ArenaPhase == AP_Weapon && (Bot.Weapon != None || Bot.BodyPartMissing(BODYPART_RARM1)
        || Level.TimeSeconds >= Trail.ArenaPhaseUntil))
    {
        Trail.ArenaPhase = AP_Shield;
        Trail.ArenaTarget = None;
        Trail.MissedArenaTarget = None;
        Trail.ArenaPhaseUntil = Level.TimeSeconds + 12;
        Trail.NextArenaRoute = 0;
    }
    if (Trail.ArenaPhase == AP_Shield && (Bot.Shield != None || Bot.Weapon == None
        || Bot.Weapon.A_Defend == 'None' || Bot.BodyPartMissing(BODYPART_LARM1)
        || Level.TimeSeconds >= Trail.ArenaPhaseUntil))
    {
        Trail.ArenaPhase = AP_Queue;
        Trail.ArenaTarget = FindArenaQueue(Bot);
        Trail.ArenaPhaseUntil = Level.TimeSeconds + 8;
        Trail.NextArenaRoute = 0;
        Bot.bArenaReadyToQueue = true;
    }
    if (Trail.ArenaPhase == AP_Queue && (QueueZone(Bot.Region.Zone) != None
        || Trail.ArenaTarget == None || Level.TimeSeconds >= Trail.ArenaPhaseUntil))
    {
        Arena.EnteredQueueZone(Bot);
        HoldArenaBot(Bot);
        return true;
    }
    if (Level.TimeSeconds < Trail.NextArenaRoute)
        return true;
    Trail.NextArenaRoute = Level.TimeSeconds + 0.65;

    if (Trail.ArenaPhase != AP_Queue)
    {
        Item = Inventory(Trail.ArenaTarget);
        if (Item == None || Item.Owner != None || Item.bHidden || !Item.IsInState('Pickup')
            || Level.TimeSeconds >= Trail.ArenaTargetUntil)
        {
            Trail.MissedArenaTarget = Item;
            Trail.ArenaTarget = FindArenaGear(Bot, Trail);
            Trail.ArenaTargetUntil = Level.TimeSeconds + 6;
        }
        if (Trail.ArenaTarget == None)
        {
            // Maps may omit shields, or briefly hide a pickup while it respawns.
            Trail.ArenaPhaseUntil = FMin(Trail.ArenaPhaseUntil, Level.TimeSeconds + 2.5);
            HoldArenaBot(Bot);
            return true;
        }
    }
    WalkToArenaTarget(Bot, Trail.ArenaTarget);
    return true;
}

function int TeamPursuers(Bots Bot, Pawn Candidate, optional bool bFlankOnly)
{
    local Bots Teammate;
    local int Index, Count;

    for (Index = 0; Index < ArrayCount(Trails); Index++)
    {
        Teammate = Trails[Index].Pawn;
        if (Teammate != None && Teammate != Bot && Teammate.Health > 0 && !Teammate.bHidden
            && Teammate.PlayerReplicationInfo != None
            && Teammate.PlayerReplicationInfo.Team == Bot.PlayerReplicationInfo.Team)
        {
            if (Trails[Index].TeamContact == Candidate && (!bFlankOnly || Trails[Index].bFlankContact))
                Count++;
            else if (!bFlankOnly && Teammate.Enemy == Candidate)
                Count++;
        }
    }
    return Count;
}

function bool FindFlank(Bots Bot, Pawn Contact, out vector Goal)
{
    local vector Side, Behind, Candidate, Step;
    local int Attempt;

    Behind = Bot.Location - Contact.Location;
    Behind.Z = 0;
    Behind = Normal(Behind);
    Side = vect(0,0,1) Cross Behind;
    if (Bot.PlayerReplicationInfo.PlayerID % 2 == 0)
        Side *= -1;
    for (Attempt = 0; Attempt < 2; Attempt++)
    {
        Candidate = Contact.Location + Side * 210 - Behind * 55;
        if (FloorAt(Bot, Candidate, Goal) && Abs(Goal.Z - Contact.Location.Z) < 110
            && SafeLanding(Bot, Goal) && Bot.FastTrace(Contact.Location, Goal)
            && (Bot.PointReachable(Goal) || (bHasPaths && Bot.FindPathTo(Goal,, true) != None)
                || (Navigation != None && Navigation.FindRoute(Self, Bot, Goal, Step, true, GetTrail(Bot)))))
            return true;
        Side *= -1;
    }
    return false;
}

function Pawn FindTeamContact(Bots Bot, Pawn Unreachable)
{
    local Pawn Candidate, Nearest, Reachable;
    local float Distance, NearestDistance, ReachableDistance;
    local int Searches;

    NearestDistance = 10000000;
    ReachableDistance = NearestDistance;
    for (Candidate = Level.PawnList; Candidate != None; Candidate = Candidate.NextPawn)
        if (Candidate != Unreachable && Bot.IsMatchOpponent(Candidate))
        {
            Distance = VSize(Candidate.Location - Bot.Location) + 175 * Min(3, TeamPursuers(Bot, Candidate));
            if (Distance < NearestDistance)
            {
                Nearest = Candidate;
                NearestDistance = Distance;
            }
            if (bHasPaths && Distance < ReachableDistance && Searches < 8)
            {
                Searches++;
                if (Bot.FindPathToward(Candidate,, true) != None)
                {
                    Reachable = Candidate;
                    ReachableDistance = Distance;
                }
            }
        }
    if (Reachable != None)
        return Reachable;
    return Nearest;
}

function bool SeekTeamContact(Bots Bot, out BotTrail Trail)
{
    local float Now;

    if (Bot.IsMatchOpponent(Bot.Enemy) && Bot.LineOfSightTo(Bot.Enemy))
    {
        Trail.UnreachableContact = None;
        Trail.TeamContact = None;
        Trail.bFlankContact = false;
        return false;
    }
    if (ContinueExploring(Bot, Trail))
        return true;
    Now = Level.TimeSeconds;
    if (!Bot.IsMatchOpponent(Trail.TeamContact) || Now >= Trail.ContactRecheckAt)
    {
        Trail.TeamContact = FindTeamContact(Bot, Trail.UnreachableContact);
        Trail.ContactOrigin = Bot.Location;
        Trail.ContactProgressAt = Now + 3.2;
        Trail.ContactRecheckAt = Now + 12;
        Trail.bFlankContact = Trail.TeamContact != None && TeamPursuers(Bot, Trail.TeamContact) > 0
            && TeamPursuers(Bot, Trail.TeamContact, true) == 0 && FindFlank(Bot, Trail.TeamContact, Trail.FlankGoal);
        if (Trail.TeamContact == None)
        {
            Trail.UnreachableContact = None;
            return false;
        }
    }
    if (Now >= Trail.ContactProgressAt)
    {
        if (VSize(Bot.Location - Trail.ContactOrigin) < 110)
        {
            Trail.UnreachableContact = Trail.TeamContact;
            Trail.TeamContact = None;
            Trail.bFlankContact = false;
            Trail.NextObjectiveRoute = 0;
            return ExploreObjective(Bot);
        }
        Trail.ContactOrigin = Bot.Location;
        Trail.ContactProgressAt = Now + 3.2;
    }
    Bot.Enemy = None;
    if (Trail.bFlankContact)
    {
        if (VSize(Bot.Location - Trail.FlankGoal) > 95 && VSize(Trail.TeamContact.Location - Trail.FlankGoal) < 540)
        {
            DebugRoute(Bot, Trail, 'Flank', Trail.FlankGoal);
            return FollowRoute(Bot, Trail, Trail.FlankGoal, None);
        }
        Trail.bFlankContact = false;
    }
    return FollowRoute(Bot, Trail, Trail.TeamContact.Location, Trail.TeamContact);
}

function GuideBot(Bots Bot, out BotTrail Trail)
{
    local Mover Lift;
    local Actor Step;
    local Pawn Enemy;
    local vector Heading, Hit, HitNormal, Velocity, AreaCenter;
    local bool bWallAhead;

    if (Bot.IsInState('ArenaCountdown') || Bot.IsInState('WeaponToss'))
    {
        Trail.LastProgress = Level.TimeSeconds;
        return;
    }
    WatchTarpBounce(Bot, Trail);
    if (HandlePendingTravel(Bot, Trail))
    {
        Trail.LastProgress = Level.TimeSeconds;
        return;
    }
    Lift = Mover(Bot.Base);
    if (Lift != None && IsLift(Lift) && (Lift.bInterpolating || Level.TimeSeconds >= Trail.NextInteraction))
    {
        if (!Lift.bInterpolating)
            Lift.HandleDoor(Bot);
        Trail.Lift = Lift;
        Trail.LiftHeight = Lift.Location.Z;
        Trail.LiftStart = Bot.Location;
        Trail.WaitUntil = Level.TimeSeconds + 6;
        Trail.NextInteraction = Level.TimeSeconds + 10;
        HoldPosition(Bot);
        return;
    }
    if (Bot.Physics == PHYS_None || Bot.Physics == PHYS_Flying)
    {
        // The inherited edge-grab and waiting states can leave the pawn suspended indefinitely.
        if (Level.TimeSeconds - Trail.LastProgress > 2.5 && VSize(Bot.Velocity) < 12)
        {
            Bot.GotoState('Roaming');
            Bot.SetPhysics(PHYS_Falling);
            Trail.LastProgress = Level.TimeSeconds;
        }
        return;
    }
    if (Bot.Physics != PHYS_Walking)
        return;
    if (Navigation != None && Level.TimeSeconds >= Trail.NextSample)
    {
        Trail.NextSample = Level.TimeSeconds + 1.7;
        Navigation.Observe(Self, Bot, Bot.Location);
    }
    RecordVisit(Bot, Trail);
    if (ResolvePassing(Bot, Trail))
    {
        Trail.ProgressOrigin = Bot.Location;
        Trail.LastProgress = Level.TimeSeconds;
        return;
    }
    if (PaydorArena(Level.Game) != None && PrepareArenaBot(PaydorArena(Level.Game), Bot, Trail))
        return;
    if (Bot.bHeadBallObjective)
        return;
    if (Bot.UsesMatchTargeting()
        && (Bot.IsInState('Roaming') || Bot.IsInState('Wandering') || Bot.IsInState('PaydorTravel')
            || Bot.IsInState('Charging') || Bot.IsInState('Hunting'))
        && Bot.FindMatchOpponent())
    {
        Trail.ExploreUntil = 0;
        return;
    }
    if (PaydorTeamGame(Level.Game) != None
        && (Bot.IsInState('Roaming') || Bot.IsInState('Wandering') || Bot.IsInState('PaydorTravel')
            || Bot.IsInState('Hunting') || Bot.IsInState('Charging'))
        && SeekTeamContact(Bot, Trail))
        return;
    Enemy = Bot.Enemy;
    if (Enemy != None && Enemy.Health > 0 && Bot.InMeleeRange(Enemy) && Bot.LineOfSightTo(Enemy))
    {
        if (Bot.Weapon != None && Bot.Weapon.IsInState('Swinging'))
        {
            Trail.LastProgress = Level.TimeSeconds;
            Trail.AreaPositionCount = 0;
            Trail.ExploreUntil = 0;
            return;
        }
        if (Level.TimeSeconds - Trail.LastProgress < 2.4)
            return;
    }
    else if (Enemy != None && Enemy.Location.Z > Bot.Location.Z + 105 && TryJumpPad(Bot, Trail, true, Enemy.Location))
        return;
    else if (Enemy == None && TryJumpPad(Bot, Trail, false, Bot.Location))
        return;

    if (ContinueExploring(Bot, Trail))
        return;
    if (StayedInArea(Bot, Trail, AreaCenter))
    {
        StartExploring(Bot, Trail, AreaCenter);
        ContinueExploring(Bot, Trail);
        return;
    }

    Heading = Bot.Destination - Bot.Location;
    if (Bot.IsInState('Roaming') && Bot.MoveTarget != None)
        Heading = Bot.MoveTarget.Location - Bot.Location;
    Heading.Z = 0;
    if (VSize(Heading) < Bot.CollisionRadius)
        Heading = vector(Bot.Rotation);
    Heading.Z = 0;
    Heading = Normal(Heading);
    if (Level.TimeSeconds >= Trail.AvoidUntil)
    {
        Velocity = Bot.Velocity;
        Velocity.Z = 0;
        bWallAhead = Bot.Trace(Hit, HitNormal, Bot.Location + Heading * (Bot.CollisionRadius + 36),
            Bot.Location, false) != None && (Heading Dot HitNormal) < -0.65
            && (Velocity Dot Heading) < FMax(25, VSize(Velocity) * 0.55);
    }
    if (!bWallAhead && VSize(Bot.Location - Trail.ProgressOrigin) > 33)
    {
        Trail.ProgressOrigin = Bot.Location;
        Trail.LastProgress = Level.TimeSeconds;
        Trail.Stalled = 0;
        return;
    }
    if (!bWallAhead && Level.TimeSeconds - Trail.LastProgress < 1.2)
        return;
    Trail.Stalled++;
    if (bWallAhead || Trail.Stalled == 1 || Level.TimeSeconds >= Trail.AvoidUntil)
    {
        if (Bot.Trace(Hit, HitNormal, Bot.Location + Heading * (Bot.CollisionRadius + 65), Bot.Location, false) != None)
            Heading = -HitNormal;
        Heading.Z = 0;
        Trail.BlockedDirection = Normal(Heading);
        Trail.AvoidUntil = Level.TimeSeconds + 3;
        if (bWallAhead)
            RememberBlocked(Bot, Trail, Bot.Location, Bot.Location + Heading * 110);
    }
    if (Enemy != None && Enemy.Health > 0)
    {
        if (FollowRoute(Bot, Trail, Enemy.Location, Enemy))
            Trail.LastProgress = Level.TimeSeconds - 0.55;
    }
    else if (FindLocalRoute(Bot, Trail, Level.TimeSeconds < Trail.NextObjectiveRoute + 0.8, Trail.LastObjective))
        Trail.LastProgress = Level.TimeSeconds - 0.55;
    else if (bHasPaths && Trail.Stalled >= 3)
    {
        Step = Bot.FindRandomDest(true);
        if (Step != None)
        {
            Bot.MoveTarget = Step;
            Bot.PlayMoving();
            Bot.GotoState('Roaming', 'Moving');
            Trail.LastProgress = Level.TimeSeconds - 0.55;
        }
    }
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
        if (Bot == None || Bot.bDeleteMe || Bot.Health <= 0 || Bot.bHidden
            || Bot.PlayerReplicationInfo == None)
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
