class PaydorTeamGame extends RB_TeamGame;

function PostBeginPlay()
{
    Super.PostBeginPlay();
    bNoTeamChanges = false;
    RemainingBots = 0;
    class'PaydorBotControl'.static.Start(Self);
}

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
    // The portal reconciles the bot quota independently of deaths.
    return false;
}

function bool ChangeTeam(Pawn Participant, int NewTeam)
{
    local int OldTeam, Slot;

    if (Participant == None || Participant.PlayerReplicationInfo == None)
        return false;
    OldTeam = Participant.PlayerReplicationInfo.Team;
    if (NewTeam == 255 || (Bots(Participant) != None && !SupportsTeam(NewTeam)))
    {
        NewTeam = -1;
        for (Slot = 0; Slot < MaxTeams; Slot++)
            if (SupportsTeam(Slot) && Teams[Slot].Size < MaxTeamSize
                && (NewTeam < 0 || Teams[Slot].Size < Teams[NewTeam].Size))
                NewTeam = Slot;
    }
    if (!SupportsTeam(NewTeam) || NewTeam == OldTeam || Teams[NewTeam].Size >= MaxTeamSize)
        return false;
    if (!Super.ChangeTeam(Participant, NewTeam))
        return false;
    ClearFriendlyTargets(Participant, OldTeam);
    return true;
}

function bool SupportsTeam(int Slot)
{
    return Slot >= 0 && Slot < MaxTeams && Slot < ArrayCount(Teams)
        && TeamSupported[Slot] != 0 && Teams[Slot] != None;
}

function ClearFriendlyTargets(Pawn Participant, int OldTeam)
{
    local Pawn Fighter;
    local Bots Bot;
    local int NewTeam;

    if (OldTeam == 255 || Participant.PlayerReplicationInfo.bIsSpectator)
        return;
    NewTeam = Participant.PlayerReplicationInfo.Team;
    for (Fighter = Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
    {
        Bot = Bots(Fighter);
        if (Bot == None || Bot.Health <= 0 || Bot.PlayerReplicationInfo == None
            || Bot.PlayerReplicationInfo.Team != NewTeam)
            continue;
        if (Bot == Participant || Bot.OldEnemy == Participant)
            Bot.OldEnemy = None;
        if (Bot == Participant || Bot.Enemy == Participant)
        {
            Bot.Enemy = None;
            if (Bot.Physics == PHYS_Walking)
                Bot.GotoState('Roaming');
        }
    }
}

function BalanceBots()
{
    local Pawn Fighter;
    local Bots Bot, Transfer[4];
    local int Size[4], Team, Destination, Source;

    for (Fighter = Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
    {
        if (!Fighter.bIsPlayer || Fighter.PlayerReplicationInfo == None || Fighter.PlayerReplicationInfo.bIsSpectator)
            continue;
        Team = Fighter.PlayerReplicationInfo.Team;
        if (!SupportsTeam(Team))
            continue;
        Size[Team]++;
        Bot = Bots(Fighter);
        if (Bot != None && Bot.Health > 0 && !Bot.bHidden && Bot.Physics == PHYS_Walking
            && !Bot.bPauseForPassing && !Bot.IsInState('WeaponToss')
            && (Bot.Weapon == None || !Bot.Weapon.IsInState('Swinging'))
            && (Transfer[Team] == None || (Transfer[Team].Enemy != None && Bot.Enemy == None)))
            Transfer[Team] = Bot;
    }
    Destination = -1;
    for (Team = 0; Team < MaxTeams; Team++)
        if (SupportsTeam(Team) && Teams[Team].Size < MaxTeamSize
            && (Destination < 0 || Size[Team] < Size[Destination]))
            Destination = Team;
    if (Destination < 0)
        return;
    Source = -1;
    for (Team = 0; Team < MaxTeams; Team++)
        if (Transfer[Team] != None && Size[Team] >= Size[Destination] + 2
            && (Source < 0 || Size[Team] > Size[Source]))
            Source = Team;
    if (Source >= 0)
        ChangeTeam(Transfer[Source], Destination);
}

defaultproperties
{
    BotConfigType=class'PaydorBotInfo'
    GameName="PaydorBots Team Deathmatch"
}
