class PaydorHeadBallAI extends Info;

event PostBeginPlay()
{
    Super.PostBeginPlay();
    SetTimer(0.5, true);
}

function bool MoveTowardObjective(Bots Bot, Actor Objective)
{
    local Actor Step;
    if (Bot.ActorReachable(Objective))
        Step = Objective;
    else
        Step = Bot.FindPathToward(Objective);
    if (Step == None)
        return false;
    if (Bot.MoveTarget != Step || !Bot.IsInState('Roaming') || VSize(Bot.Velocity) < 10)
    {
        Bot.MoveTarget = Step;
        Bot.PlayMoving();
        Bot.GotoState('Roaming', 'Moving');
    }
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
    local vector Probe, Surface, SurfaceNormal, BestPosition;
    local rotator Bearing;
    local Actor Step;
    local int Direction;
    local float BestDistance, Distance;

    BestDistance = 4000;
    Bearing = rotator(Bot.Location - Goal.Location);
    Bearing.Pitch = 0;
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
            if (!Bot.IsInState('Wandering') || VSize(Bot.Destination - BestPosition) > 30 || VSize(Bot.Velocity) < 10)
            {
                Bot.Destination = BestPosition;
                Bot.PlayMoving();
                Bot.GotoState('Wandering', 'Moving');
            }
            return;
        }
        Step = Bot.FindPathTo(BestPosition);
        if (Step != None && MoveTowardObjective(Bot, Step))
            return;
    }
    MoveTowardObjective(Bot, Goal);
}

function CarryToGoal(Bots Bot, LimbWeapon Ball)
{
    local HeadBallZone Goal, BestGoal;
    local float Distance, BestDistance;
    BestDistance = 4000;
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

function FindBall(Bots Bot, bool bLimbsScore, bool bUnderPressure)
{
    local LimbWeapon Ball, BestBall;
    local float Distance, BestDistance;
    BestDistance = 1400;
    if (bUnderPressure)
        BestDistance = Bot.CollisionRadius + 40;
    foreach RadiusActors(class'LimbWeapon', Ball, 1400, Bot.Location)
    {
        if (!Ball.IsInState('Pickup') || Ball.Owner != None || (Head(Ball) == None && !bLimbsScore))
            continue;
        Distance = VSize(Ball.Location - Bot.Location);
        if (Distance < BestDistance && Bot.LineOfSightTo(Ball))
        {
            BestBall = Ball;
            BestDistance = Distance;
        }
    }
    if (BestBall == None)
        return;
    if (BestDistance < Bot.CollisionRadius + BestBall.CollisionRadius + 28)
    {
        BestBall.GotoState('');
        BestBall.BecomeItem();
        Bot.AddInventory(BestBall);
        BestBall.bHidden = true;
        CarryToGoal(Bot, BestBall);
    }
    else if (!bUnderPressure)
        MoveTowardObjective(Bot, BestBall);
}

function Timer()
{
    local PaydorHeadBall Game;
    local Pawn Participant;
    local Bots Bot;
    local LimbWeapon Ball;
    Game = PaydorHeadBall(Level.Game);
    if (Game == None || !Game.bGameStarted || Game.bGameEnded || Level.NextURL != "")
        return;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
    {
        Bot = Bots(Participant);
        if (Bot == None || Bot.Health <= 0 || Bot.bHidden || Bot.PlayerReplicationInfo == None
            || Bot.BodyPartMissing(BODYPART_RARM1) || Bot.Physics != PHYS_Walking)
            continue;
        Ball = CarriedBall(Bot);
        if (Ball != None)
            CarryToGoal(Bot, Ball);
        else if (Bot.Weapon == None || !Bot.Weapon.bPoweredUp)
            FindBall(Bot, Game.bLimbsScore,
                Bot.Enemy != None && Bot.Enemy.Health > 0 && VSize(Bot.Enemy.Location - Bot.Location) < 400);
    }
}

defaultproperties
{
    RemoteRole=ROLE_None
}
