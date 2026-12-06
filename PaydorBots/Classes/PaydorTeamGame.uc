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
    class'PaydorBotControl'.static.ClearFriendlyTargets(Participant, OldTeam);
    return true;
}

function bool SupportsTeam(int Slot)
{
    return Slot >= 0 && Slot < MaxTeams && Slot < ArrayCount(Teams)
        && TeamSupported[Slot] != 0 && Teams[Slot] != None;
}

defaultproperties
{
    BotConfigType=class'PaydorBotInfo'
    GameName="PaydorBots Team Deathmatch"
}
