class PaydorHeadBallAI extends Info;

struct CombatMemory
{
    var Bots Pawn;
    var float LastAction;
};

var CombatMemory Fighters[32];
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
    SetTimer(0.1, true);
}

function PaydorBotRoaming GetNavigator()
{
    if (Navigator == None)
        foreach AllActors(class'PaydorBotRoaming', Navigator)
            break;
    return Navigator;
}

function int FighterSlot(Bots Bot)
{
    local int Slot, EmptySlot;
    EmptySlot = -1;
    for (Slot = 0; Slot < ArrayCount(Fighters); Slot++)
    {
        if (Fighters[Slot].Pawn == Bot)
            return Slot;
        if (EmptySlot < 0 && (Fighters[Slot].Pawn == None || Fighters[Slot].Pawn.bDeleteMe))
            EmptySlot = Slot;
    }
    if (EmptySlot >= 0)
    {
        Fighters[EmptySlot].Pawn = Bot;
        Fighters[EmptySlot].LastAction = -10;
    }
    return EmptySlot;
}

function NoteCombatAction(Bots Bot)
{
    local int Slot;
    Slot = FighterSlot(Bot);
    if (Slot >= 0)
        Fighters[Slot].LastAction = Level.TimeSeconds;
}

function bool IsOpponent(Bots Bot, Pawn Other)
{
    return Other != None && Other != Bot && Other.bIsPlayer && Other.Health > 0 && !Other.bHidden
        && Other.PlayerReplicationInfo != None && !Other.PlayerReplicationInfo.bIsSpectator
        && Other.PlayerReplicationInfo.Team < 4
        && Other.PlayerReplicationInfo.Team != Bot.PlayerReplicationInfo.Team;
}

function bool InCombatAction(Bots Bot)
{
    return (Bot.Weapon != None && Bot.Weapon.IsInState('Swinging'))
        || Bot.AnimSequence == 'throwA'
        || (Bot.Shield != None && Bot.Shield.IsInState('Active') && IsOpponent(Bot, Bot.Enemy)
            && Bot.InMeleeRange(Bot.Enemy) && Bot.LineOfSightTo(Bot.Enemy));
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

function bool CanThrowAt(Bots Bot, HeadBallZone Goal)
{
    return ClearThrow(Bot, Bot.Location + vect(0,0,20), Goal.Location);
}

function bool ClearThrow(Bots Bot, vector Hand, vector Target)
{
    local vector Hit, NormalToWall;
    return VSize(Target - Hand) < 580
        && Bot.Trace(Hit, NormalToWall, Target, Hand, false) == None;
}

function LimbWeapon CarriedBall(Pawn Carrier)
{
    local Inventory Item;
    for (Item = Carrier.Inventory; Item != None; Item = Item.Inventory)
        if (LimbWeapon(Item) != None && Item.bHidden)
            return LimbWeapon(Item);
    return None;
}

function DropCarriedBall(Pawn Carrier)
{
    local LimbWeapon Ball;
    Ball = CarriedBall(Carrier);
    if (Ball == None)
        return;
    Carrier.DeleteInventory(Ball);
    Ball.LastThrower = None;
    if (Ball.SetLocation(Carrier.Location))
    {
        Ball.BecomePickup();
        Ball.GotoState('Pickup');
    }
    else
        Ball.Destroy();
}

function ThrowAtGoal(Bots Bot, LimbWeapon Ball, HeadBallZone Goal)
{
    local vector ReleasePoint, Center, Offset, Hit, NormalToWall;
    local rotator Facing;
    local float FlightTime;

    Facing = rotator(Goal.Location - Bot.Location);
    Facing.Pitch = 0;
    Bot.SetRotation(Facing);
    Bot.DesiredRotation = Facing;
    Center = Bot.Location + vect(0,0,20);
    Offset = vector(Facing) * (Bot.CollisionRadius + 10);
    ReleasePoint = Center + Offset;
    if (Bot.Trace(Hit, NormalToWall, ReleasePoint, Center, false) != None)
        ReleasePoint = Center;
    if (!Ball.SetLocation(ReleasePoint))
        return;
    Bot.DeleteInventory(Ball);
    Ball.SetOwner(Bot);
    Ball.bHidden = false;
    Ball.bOnlyOwnerSee = false;
    Ball.bCarriedItem = false;
    Ball.Instigator = Bot;
    Ball.LastThrower = Bot;
    FlightTime = FClamp(VSize(Goal.Location - Ball.Location) / 650, 0.18, 0.8);
    Ball.Velocity = (Goal.Location - Ball.Location) / FlightTime
        - Bot.Region.Zone.ZoneGravity * (0.5 * FlightTime);
    Ball.GotoState('Throw');
}

function ApproachGoal(Bots Bot, HeadBallZone Goal)
{
    local vector Probe, Surface, SurfaceNormal, BestPosition, Approach;
    local rotator Bearing;
    local Actor Step;
    local int Direction;
    local float BestDistance, Distance;

    BestDistance = 4000;
    Bearing = rotator(Bot.Location - Goal.Location);
    Bearing.Pitch = 0;
    Approach = Goal.Location + vector(Bearing) * 280;
    for (Direction = 0; Direction < 8; Direction++)
    {
        Probe = Goal.Location + vector(Bearing) * 280 + vect(0,0,500);
        Bearing.Yaw += 8192;
        if (Bot.Trace(Surface, SurfaceNormal, Probe - vect(0,0,740), Probe, false) == None
            || SurfaceNormal.Z < 0.7)
            continue;
        Probe = Surface + vect(0,0,1) * (Bot.CollisionHeight + 2);
        Distance = VSize(Probe - Bot.Location);
        if (Distance >= BestDistance || !ClearThrow(Bot, Probe, Goal.Location))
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
    FollowPosition(Bot, Approach);
}

function CarryToGoal(Bots Bot, LimbWeapon Ball)
{
    local HeadBallZone Goal, BestGoal;
    local float Distance, BestDistance;
    BestDistance = 10000000;
    foreach AllActors(class'HeadBallZone', Goal)
    {
        if (Goal.bTeamOnly && Goal.TeamNumber != Bot.PlayerReplicationInfo.Team)
            continue;
        Distance = VSize(Goal.Location - Bot.Location);
        if (Distance >= BestDistance)
            continue;
        if (Goal.ScoreAmount <= 0 && !(Goal.bTeamBonus && Goal.TeamNumber == Bot.PlayerReplicationInfo.Team))
            continue;
        BestGoal = Goal;
        BestDistance = Distance;
    }
    if (BestGoal == None)
        return;
    if (CanThrowAt(Bot, BestGoal))
        ThrowAtGoal(Bot, Ball, BestGoal);
    else
        ApproachGoal(Bot, BestGoal);
}

function bool FindBall(Bots Bot, bool bLimbsScore)
{
    local LimbWeapon Ball, BestBall;
    local Head HeadPickup;
    local vector Hit, NormalToWall;
    local float Distance, BestDistance;
    BestDistance = 10000000;
    foreach AllActors(class'Head', HeadPickup)
    {
        if (!HeadPickup.IsInState('Pickup') || HeadPickup.Owner != None)
            continue;
        Distance = VSize(HeadPickup.Location - Bot.Location);
        if (Distance < BestDistance)
        {
            BestBall = HeadPickup;
            BestDistance = Distance;
        }
    }
    if (BestBall == None && bLimbsScore)
        foreach RadiusActors(class'LimbWeapon', Ball, 1400, Bot.Location)
        {
            if (!Ball.IsInState('Pickup') || Ball.Owner != None)
                continue;
            Distance = VSize(Ball.Location - Bot.Location);
            if (Distance < BestDistance)
            {
                BestBall = Ball;
                BestDistance = Distance;
            }
        }
    if (BestBall == None)
        return false;
    if (BestDistance < Bot.CollisionRadius + BestBall.CollisionRadius + 28
        && Bot.Trace(Hit, NormalToWall, BestBall.Location, Bot.Location, false) == None)
    {
        BestBall.GotoState('');
        BestBall.BecomeItem();
        Bot.AddInventory(BestBall);
        BestBall.bHidden = true;
        CarryToGoal(Bot, BestBall);
        return true;
    }
    return MoveTowardObjective(Bot, BestBall);
}

function Think(Bots Bot, bool bLimbsScore, float LastCombatAction)
{
    local LimbWeapon Ball;
    local PaydorBotRoaming Roaming;
    Roaming = GetNavigator();
    if (Roaming != None && Roaming.ContinueTraversal(Bot))
        return;
    if (!Bot.BodyPartMissing(BODYPART_RARM1))
    {
        Ball = CarriedBall(Bot);
        if (Ball != None)
        {
            CarryToGoal(Bot, Ball);
            return;
        }
        if (Level.TimeSeconds - LastCombatAction >= 1.5 && FindBall(Bot, bLimbsScore))
            return;
    }
    SeekOpponent(Bot);
}

function Timer()
{
    local PaydorHeadBall Game;
    local Pawn Participant;
    local Bots Bot;
    local int Slot;
    local bool bDecide, bFighting;
    Game = PaydorHeadBall(Level.Game);
    if (Game == None || !Game.bGameStarted || Game.bGameEnded || Level.NextURL != "")
        return;
    bDecide = Level.TimeSeconds >= NextDecision;
    if (bDecide)
        NextDecision = Level.TimeSeconds + 0.3;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
    {
        Bot = Bots(Participant);
        if (Bot == None || Bot.Health <= 0 || Bot.bHidden || Bot.PlayerReplicationInfo == None)
            continue;
        Slot = FighterSlot(Bot);
        if (Slot < 0)
            continue;
        bFighting = InCombatAction(Bot);
        if (bFighting)
            Fighters[Slot].LastAction = Level.TimeSeconds;
        if (bDecide && Bot.Physics == PHYS_Walking && (!bFighting || CarriedBall(Bot) != None))
            Think(Bot, Game.bLimbsScore, Fighters[Slot].LastAction);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
