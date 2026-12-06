class PaydorNavigation extends Info;

const LinkDistance = 345;
const SampleSpacing = 85;

struct Waypoint
{
    var vector Position;
    var int Neighbors[10];
    var int LinkCount;
};

var Waypoint MapPoints[224];
var int PointCount;
var float Costs[224];
var int FirstStep[224];
var byte Closed[224];

function bool Walkable(PaydorBotRoaming Roaming, Bots Bot, vector Start, vector End)
{
    local vector Sample, Floor;
    local int Segment, Segments;
    local float Distance;

    Distance = VSize(End - Start);
    if (Distance > LinkDistance || Abs(End.Z - Start.Z) > 85 || !Roaming.ClearBody(Bot, Start, End))
        return false;
    Segments = Max(1, int(Distance / 47));
    for (Segment = 1; Segment <= Segments; Segment++)
    {
        Sample = Start + (End - Start) * (float(Segment) / Segments);
        if (!Roaming.FloorAt(Bot, Sample, Floor) || Abs(Sample.Z - Floor.Z) > Bot.MaxStepHeight + 10
            || !Roaming.SafeLanding(Bot, Floor))
            return false;
    }
    return true;
}

function Observe(PaydorBotRoaming Roaming, Bots Bot, vector Ground)
{
    local int Index, NewPoint, Links;
    local float Distance;

    if (PointCount >= ArrayCount(MapPoints) || !Roaming.SafeLanding(Bot, Ground))
        return;
    for (Index = 0; Index < PointCount; Index++)
        if (Abs(Ground.Z - MapPoints[Index].Position.Z) < 38
            && VSize2D(Ground - MapPoints[Index].Position) < SampleSpacing)
            return;

    NewPoint = PointCount;
    MapPoints[NewPoint].Position = Ground;
    PointCount++;
    // Connect newly explored ground to nearby floor samples.
    for (Index = NewPoint - 1; Index >= 0 && Links < ArrayCount(MapPoints[NewPoint].Neighbors); Index--)
    {
        Distance = VSize(Ground - MapPoints[Index].Position);
        if (Distance > LinkDistance || MapPoints[Index].LinkCount >= ArrayCount(MapPoints[Index].Neighbors)
            || !Walkable(Roaming, Bot, Ground, MapPoints[Index].Position))
            continue;
        MapPoints[NewPoint].Neighbors[Links++] = Index;
        MapPoints[Index].Neighbors[MapPoints[Index].LinkCount++] = NewPoint;
    }
    MapPoints[NewPoint].LinkCount = Links;
}

function bool FindRoute(PaydorBotRoaming Roaming, Bots Bot, vector Target, out vector Step,
    optional float ExcludeUntil, optional vector ExcludedStep, optional bool bRequireComplete)
{
    local int Index, Neighbor, Current, Link, Visits, Best;
    local float Estimate, CurrentCost, Score, BestScore, StartDistance;
    local vector Feet, Position;

    Feet = Bot.Location;
    StartDistance = VSize(Feet - Target);
    Best = -1;
    BestScore = StartDistance - 26;
    for (Index = 0; Index < PointCount; Index++)
    {
        Closed[Index] = 0;
        FirstStep[Index] = Index;
        Costs[Index] = 10000000;
        Position = MapPoints[Index].Position;
        Score = VSize(Position - Feet);
        if (Score < 40 || Score > LinkDistance || (Level.TimeSeconds < ExcludeUntil
            && VSize(Position - ExcludedStep) < 65))
            continue;
        if (Walkable(Roaming, Bot, Feet, Position))
            Costs[Index] = Score;
    }

    for (Visits = 0; Visits < 56; Visits++)
    {
        Current = -1;
        CurrentCost = 10000000;
        for (Index = 0; Index < PointCount; Index++)
            if (Closed[Index] == 0 && Costs[Index] < 10000000)
            {
                Estimate = Costs[Index] + VSize(MapPoints[Index].Position - Target);
                if (Estimate < CurrentCost)
                {
                    Current = Index;
                    CurrentCost = Estimate;
                }
            }
        if (Current < 0)
            break;
        Closed[Current] = 1;
        Position = MapPoints[Current].Position;
        Estimate = VSize(Position - Target);
        if (Estimate < 50 || (Estimate < LinkDistance && Walkable(Roaming, Bot, Position, Target)))
        {
            Step = MapPoints[FirstStep[Current]].Position;
            return true;
        }
        Score = Estimate + Costs[Current] * 0.26;
        if (Score < BestScore)
        {
            Best = Current;
            BestScore = Score;
        }
        for (Link = 0; Link < MapPoints[Current].LinkCount; Link++)
        {
            Neighbor = MapPoints[Current].Neighbors[Link];
            if (Closed[Neighbor] != 0)
                continue;
            Score = Costs[Current] + VSize(Position - MapPoints[Neighbor].Position);
            if (Score < Costs[Neighbor])
            {
                Costs[Neighbor] = Score;
                FirstStep[Neighbor] = FirstStep[Current];
            }
        }
    }
    if (Best < 0 || bRequireComplete)
        return false;
    Step = MapPoints[FirstStep[Best]].Position;
    return true;
}

defaultproperties
{
    RemoteRole=ROLE_None
}
