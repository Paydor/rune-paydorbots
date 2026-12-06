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
    bNoTeamChanges = false;
    bEvenTeams = false;
    RemainingBots = 0;
    class'PaydorBotControl'.static.Start(Self);
    for (Team = 2; Team < 4; Team++)
        if (TeamSupported[Team] != 0)
            MaxTeams = Team + 1;
    Spawn(class'PaydorHeadBallAI');
}

function bool SupportsTeam(int Slot)
{
    return Slot >= 0 && Slot < MaxTeams && Slot < ArrayCount(Teams)
        && TeamSupported[Slot] != 0 && Teams[Slot] != None;
}

function bool ChangeTeam(Pawn Participant, int NewTeam)
{
    local int OldTeam;

    if (Participant == None || Participant.PlayerReplicationInfo == None)
        return false;
    OldTeam = Participant.PlayerReplicationInfo.Team;
    if (NewTeam == 255 || (!SupportsTeam(NewTeam) && !SupportsTeam(OldTeam)))
        NewTeam = FindSmallestTeam();
    if (!SupportsTeam(NewTeam) || NewTeam == OldTeam
        || (!Participant.PlayerReplicationInfo.bIsSpectator && Teams[NewTeam].Size >= MaxTeamSize))
        return false;
    if (!Super.ChangeTeam(Participant, NewTeam))
        return false;
    class'PaydorBotControl'.static.ClearFriendlyTargets(Participant, OldTeam);
    return true;
}

function bool HasHumanOnTeam(int Team)
{
    local Pawn Participant;

    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (PlayerPawn(Participant) != None && Participant.PlayerReplicationInfo != None
            && !Participant.PlayerReplicationInfo.bIsSpectator && Participant.PlayerReplicationInfo.Team == Team)
            return true;
    return false;
}

function bool HasReadySwitch(int Team)
{
    local HBGamePump Switch;
    foreach AllActors(class'HBGamePump', Switch)
        if (Switch.TeamNumber == Team && !Switch.bAdminOverride)
            return true;
    return false;
}

function bool CheckTeamsReady()
{
    local int Team, ActiveTeams;

    for (Team = 0; Team < MaxTeams; Team++)
        if (TeamRequired[Team] == 1 && Teams[Team].Size > 0)
        {
            ActiveTeams++;
            if (TeamReady[Team] == 0 && (HasHumanOnTeam(Team) || HasReadySwitch(Team)))
                return false;
        }
    return ActiveTeams >= 2;
}

function LoginTeam(Pawn Participant)
{
    local int Team;
    local HeadBallGameReplicationInfo Match;

    if (Bots(Participant) == None)
    {
        Super.LoginTeam(Participant);
        return;
    }
    if (bGameStarted || bCountingDown || Participant.PlayerReplicationInfo == None)
        return;
    Team = Participant.PlayerReplicationInfo.Team;
    if (Team >= MaxTeams || TeamReady[Team] != 0 || HasHumanOnTeam(Team))
        return;
    TeamReady[Team] = 1;
    Match = HeadBallGameReplicationInfo(GameReplicationInfo);
    if (Match != None)
        Match.TeamsReady[Team] = 1;
    BroadcastMessage(Participant.PlayerReplicationInfo.TeamName $ TeamLoginMessage, true);
    if (CheckTeamsReady())
        StartTheCountdown();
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
    local PaydorHeadBallAI Controller;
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
    foreach AllActors(class'PaydorHeadBallAI', Controller)
    {
        Controller.ConfirmGoal(Bots(Scorer));
        break;
    }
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
