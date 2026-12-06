class PaydorHeadBall extends RB_HeadBall;

function bool NeedPlayers()
{
    return false;
}

function bool ForceAddBot()
{
    return class'PaydorBotControl'.static.ForceAdd(Self);
}

function bool TooManyBots()
{
    return false;
}

function PostBeginPlay()
{
    local int Team;
    Super.PostBeginPlay();
    RemainingBots = 0;
    class'PaydorBotControl'.static.Start(Self);
    for (Team = 2; Team < 4; Team++)
        if (TeamSupported[Team] != 0)
            MaxTeams = Team + 1;
    Spawn(class'PaydorHeadBallAI');
}

function bool CheckTeamsReady()
{
    local Pawn Participant;
    local int Team, ActiveTeams;
    local int Humans[4];

    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (PlayerPawn(Participant) != None && Participant.PlayerReplicationInfo != None
            && !Participant.PlayerReplicationInfo.bIsSpectator && Participant.PlayerReplicationInfo.Team < 4)
            Humans[Participant.PlayerReplicationInfo.Team]++;
    for (Team = 0; Team < MaxTeams; Team++)
        if (TeamRequired[Team] == 1 && Teams[Team].Size > 0)
        {
            ActiveTeams++;
            if (Humans[Team] > 0 && TeamReady[Team] == 0)
                return false;
        }
    return ActiveTeams >= 2;
}

function Timer()
{
    Super.Timer();
    if (!bGameEnded && !bGameStarted && !bCountingDown && CheckTeamsReady())
        StartTheCountdown();
}

function Killed(Pawn Killer, Pawn Victim, name DamageType)
{
    local PaydorHeadBallAI Controller;
    if (Bots(Victim) != None)
        foreach AllActors(class'PaydorHeadBallAI', Controller)
        {
            Controller.DropCarriedBall(Bots(Victim));
            break;
        }
    if (Killer == None && DamageType == 'Decapitated')
        DamageType = 'Special';
    Super.Killed(Killer, Victim, DamageType);
}

function ScoreHead(Pawn Scorer, int ScoreAmount, bool bRestoreHealth)
{
    local int Part;
    if (Bots(Scorer) == None)
    {
        Super.ScoreHead(Scorer, ScoreAmount, bRestoreHealth);
        return;
    }
    if (!bGameStarted || bGameEnded || Scorer.PlayerReplicationInfo.Team >= MaxTeams)
        return;
    if (bRestoreHealth && Scorer.Health > 0)
    {
        Scorer.Health = Scorer.MaxHealth;
        if (Scorer.BodyPartMissing(BODYPART_LARM1))
            Scorer.RestoreBodyPart(BODYPART_LARM1);
        if (Scorer.BodyPartMissing(BODYPART_RARM1))
            Scorer.RestoreBodyPart(BODYPART_RARM1);
        for (Part = 0; Part < ArrayCount(Scorer.BodyPartHealth); Part++)
            Scorer.BodyPartHealth[Part] = Scorer.Default.BodyPartHealth[Part];
    }
    AddBotScore(Scorer, ScoreAmount);
}

function ScoreLimb(Pawn Scorer)
{
    if (Bots(Scorer) == None)
        Super.ScoreLimb(Scorer);
    else if (bLimbsScore && bGameStarted && !bGameEnded && Scorer.PlayerReplicationInfo.Team < MaxTeams)
        AddBotScore(Scorer, 1, true);
}

function AddBotScore(Pawn Scorer, int Points, optional bool bLimb)
{
    local TeamInfo Team;
    Team = Teams[Scorer.PlayerReplicationInfo.Team];
    Scorer.PlayerReplicationInfo.Score += Points;
    Team.Score += Points;
    if (bLimb)
        BroadcastLocalizedMessage(class'HBLimbScoreMessage',, Scorer.PlayerReplicationInfo);
    else
        BroadcastLocalizedMessage(class'HBScoredMessage', Points, Scorer.PlayerReplicationInfo);
    if (GoalTeamScore > 0 && Team.Score >= GoalTeamScore)
        EndGame("Team Score Limit");
}

defaultproperties
{
    BotConfigType=class'PaydorHOVBotInfo'
    GameName="PaydorBots Headball"
}
