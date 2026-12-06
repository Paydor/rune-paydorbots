class PaydorBotControl extends Info config(PaydorBots);

var config int Quota;
var config bool AutoFill;
var config bool DebugNavigation;
var config string BotNames[64];
var config string FemaleBotNames[64];
var int Target;

var string PendingCommand;

static function Start(GameInfo Game)
{
    local PaydorBotControl Control;
    local PaydorBotCommands Commands;

    Control = Game.Spawn(class'PaydorBotControl');
    if (Control == None || Game.BaseMutator == None)
        return;
    Commands = Game.Spawn(class'PaydorBotCommands');
    if (Commands != None)
    {
        Commands.Control = Control;
        Game.BaseMutator.AddMutator(Commands);
    }
}

static function bool ForceAdd(GameInfo Game)
{
    local PaydorBotControl Control;
    foreach Game.AllActors(class'PaydorBotControl', Control)
        return Control.Change("add", 0);
    return false;
}

function bool SpawnBot()
{
    local Pawn Participant;
    local bool bSpawned;
    local int FirstNewID;
    FirstNewID = Level.Game.CurrentID;
    if (RB_DeathMatch(Level.Game) != None)
        bSpawned = RB_DeathMatch(Level.Game).AddBot();
    else if (RB_ArenaGame(Level.Game) != None)
        bSpawned = RB_ArenaGame(Level.Game).AddBot();
    else if (RB_HeadBall(Level.Game) != None)
        bSpawned = RB_HeadBall(Level.Game).AddBot();
    if (!bSpawned)
        return false;
    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (IsBot(Participant) && (!Participant.PlayerReplicationInfo.bIsABot
            || Participant.PlayerReplicationInfo.PlayerID >= FirstNewID))
        {
            if (!Participant.PlayerReplicationInfo.bIsABot)
            {
                Participant.PlayerReplicationInfo.PlayerID = Level.Game.CurrentID++;
                Participant.PlayerReplicationInfo.bIsABot = true;
            }
            AssignRosterName(Participant);
        }
    return true;
}

function AssignRosterName(Pawn NewBot)
{
    local int Number;
    local string Name;

    if (NewBot.bIsFemale)
        Name = DrawUnusedName(NewBot, true);
    if (Name == "")
        Name = DrawUnusedName(NewBot, false);
    if (Name == "")
        Name = DrawUnusedName(NewBot, false, true);
    if (Name == "")
    {
        Number = NewBot.PlayerReplicationInfo.PlayerID;
        do
        {
            Name = "Bot " $ Number;
            Number++;
        } until (NameIsAvailable(NewBot, Name));
    }
    Level.Game.ChangeName(NewBot, Name, false);
}

function string DrawUnusedName(Pawn NewBot, bool bFemaleRoster, optional bool bDefaultRoster)
{
    local int Slot, Available;
    local string Candidate, Selected;
    for (Slot = 0; Slot < ArrayCount(BotNames); Slot++)
    {
        if (bDefaultRoster)
        {
            if (Slot >= ArrayCount(class'BotInfo'.default.BotNames))
                break;
            Candidate = class'BotInfo'.default.BotNames[Slot];
        }
        else if (bFemaleRoster)
            Candidate = FemaleBotNames[Slot];
        else
            Candidate = BotNames[Slot];
        if (Candidate != "" && NameIsAvailable(NewBot, Candidate))
        {
            Available++;
            if (Rand(Available) == 0)
                Selected = Candidate;
        }
    }
    return Selected;
}

function bool NameIsAvailable(Pawn NewBot, string Candidate)
{
    local Pawn Participant;

    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (Participant != NewBot && Participant.PlayerReplicationInfo != None
            && Participant.PlayerReplicationInfo.PlayerName ~= Candidate)
            return false;
    return true;
}

function bool IsBot(Pawn Participant)
{
    return Bots(Participant) != None && Participant.PlayerReplicationInfo != None;
}

event PostBeginPlay()
{
    local PaydorBotRoaming Roaming;
    Super.PostBeginPlay();
    Roaming = Spawn(class'PaydorBotRoaming');
    if (Roaming != None)
        Roaming.bDebugRoutes = DebugNavigation;
    if (AutoFill)
        Target = Quota;
    SetTimer(0.5, true);
}

function int Humans()
{
    return Level.Game.NumPlayers;
}

function int Capacity()
{
    return Max(0, Level.Game.MaxPlayers - 1);
}

function int DesiredBots()
{
    return Max(0, Min(Target, Capacity()) - Humans());
}

function int CountBots()
{
    local Pawn Participant;
    local int Count;

    for (Participant = Level.PawnList; Participant != None; Participant = Participant.NextPawn)
        if (IsBot(Participant))
            Count++;
    return Count;
}

function bool RemoveBot(optional Pawn Participant)
{
    local Pawn Candidate;

    if (Participant == None)
        for (Candidate = Level.PawnList; Candidate != None; Candidate = Candidate.NextPawn)
            if (IsBot(Candidate))
            {
                Participant = Candidate;
                break;
            }
    if (!IsBot(Participant))
        return false;
    return Participant.Destroy();
}

function bool KickBot(Pawn Participant)
{
    if (!RemoveBot(Participant))
        return false;
    Target = Min(Target, Humans() + CountBots());
    return true;
}

function Timer()
{
    local string Command;
    if (PendingCommand != "")
    {
        Command = PendingCommand;
        PendingCommand = "";
        Default.PendingCommand = "";
        Log(HandleCommand(Command), 'PaydorBots');
    }
    if (!Level.Game.bGameEnded && Level.NextURL == "")
        Reconcile();
}

function bool Reconcile()
{
    local int Desired, Count;
    Desired = DesiredBots();
    Count = CountBots();
    while (Count > Desired)
    {
        if (!RemoveBot())
            return false;
        Count--;
    }
    while (Count < Desired)
    {
        if (!SpawnBot())
            return false;
        Count++;
    }
    BalanceBots();
    return true;
}

static function ClearFriendlyTargets(Pawn Participant, int OldTeam)
{
    local Pawn Fighter;
    local Bots Bot;
    local int NewTeam;

    if (OldTeam == 255 || Participant.PlayerReplicationInfo.bIsSpectator)
        return;
    NewTeam = Participant.PlayerReplicationInfo.Team;
    for (Fighter = Participant.Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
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

function bool CanTransfer(Bots Bot)
{
    return Bot != None && Bot.Health > 0 && !Bot.bHidden && Bot.Physics == PHYS_Walking
        && Bot.HeadBallItem == None && Level.TimeSeconds >= Bot.HeadBallThrowUntil + 1.3
        && !Bot.bPauseForPassing && !Bot.IsInState('WeaponToss')
        && (Bot.Weapon == None || !Bot.Weapon.IsInState('Swinging'));
}

function BalanceBots()
{
    local PaydorTeamGame Deathmatch;
    local PaydorHeadBall Headball;
    local TeamInfo Teams[4];
    local Pawn Fighter;
    local Bots Bot, Transfer[4];
    local int Size[4], Team, Capacity, Destination, Source;

    Deathmatch = PaydorTeamGame(Level.Game);
    Headball = PaydorHeadBall(Level.Game);
    if ((Deathmatch == None && Headball == None) || (Headball != None && Headball.bCountingDown))
        return;
    for (Team = 0; Team < ArrayCount(Teams); Team++)
    {
        if (Deathmatch != None && Deathmatch.SupportsTeam(Team))
        {
            Teams[Team] = Deathmatch.Teams[Team];
            Capacity = Deathmatch.MaxTeamSize;
        }
        else if (Headball != None && Headball.SupportsTeam(Team))
        {
            Teams[Team] = Headball.Teams[Team];
            Capacity = Headball.MaxTeamSize;
        }
    }
    for (Fighter = Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
    {
        if (!Fighter.bIsPlayer || Fighter.PlayerReplicationInfo == None || Fighter.PlayerReplicationInfo.bIsSpectator)
            continue;
        Team = Fighter.PlayerReplicationInfo.Team;
        if (Team >= ArrayCount(Teams) || Teams[Team] == None)
            continue;
        Size[Team]++;
        Bot = Bots(Fighter);
        if (CanTransfer(Bot) && (Transfer[Team] == None || (Transfer[Team].Enemy != None && Bot.Enemy == None)))
            Transfer[Team] = Bot;
    }
    Destination = -1;
    for (Team = 0; Team < ArrayCount(Teams); Team++)
        if (Teams[Team] != None && Teams[Team].Size < Capacity
            && (Destination < 0 || Size[Team] < Size[Destination]))
            Destination = Team;
    if (Destination < 0)
        return;
    Source = -1;
    for (Team = 0; Team < ArrayCount(Teams); Team++)
        if (Transfer[Team] != None && Size[Team] >= Size[Destination] + 2
            && (Source < 0 || Size[Team] > Size[Source]))
            Source = Team;
    if (Source >= 0)
        Level.Game.ChangeTeam(Transfer[Source], Destination);
}

function bool Change(string Operation, int NewQuota)
{
    local int PreviousTarget;

    if (Level.Game.bGameEnded || Level.NextURL != "")
        return false;

    switch (Operation)
    {
        case "add":
            if (Humans() + CountBots() >= Capacity())
                return false;
            PreviousTarget = Target;
            Target = Humans() + CountBots() + 1;
            if (SpawnBot())
                return true;
            Target = PreviousTarget;
            return false;
        case "kick":
            Target = 0;
            AutoFill = false;
            break;
        case "quota":
            if (NewQuota < 0 || NewQuota > Capacity())
                return false;
            Quota = NewQuota;
        case "fill":
            Target = Quota;
            AutoFill = true;
            break;
        default:
            return false;
    }
    SaveConfig();
    Reconcile();
    return true;
}

function string HandleCommand(string Command)
{
    local string Number;
    local bool bChanged;
    local int QuotaValue;
    local PaydorBotRoaming Roaming;

    switch (Caps(Command))
    {
        case "DEBUG ON":
        case "DEBUG OFF":
            foreach AllActors(class'PaydorBotRoaming', Roaming)
            {
                Roaming.bDebugRoutes = Command ~= "debug on";
                if (Roaming.bDebugRoutes)
                    return "PaydorBots: navigation debug logging enabled for this map.";
                return "PaydorBots: navigation debug logging disabled for this map.";
            }
            return "PaydorBots: navigator unavailable.";
        case "STATUS":
            break;
        case "ADD":
            bChanged = Change("add", 0);
            break;
        case "REMOVE":
            bChanged = RemoveBot();
            if (bChanged)
                Target = Min(Target, Humans() + CountBots());
            break;
        case "REMOVEALL":
            bChanged = Change("kick", 0);
            break;
        case "FILL":
            bChanged = Change("fill", 0);
            break;
        default:
            if (Left(Command, 6) ~= "quota ")
            {
                Number = Mid(Command, 6);
                QuotaValue = int(Number);
                if (Number != string(QuotaValue) || QuotaValue < 0 || QuotaValue > Capacity())
                    return "PaydorBots: enter a quota between 0 and " $ Capacity() $ ".";
                bChanged = Change("quota", QuotaValue);
            }
            else
                return "PaydorBots commands: status, add, remove, removeall, fill, quota N, debug on, debug off";
    }
    if (!(Command ~= "status") && !bChanged)
        return "PaydorBots: command could not be completed.";
    return "PaydorBots: " $ CountBots() $ " bots, " $ Humans() $ " human players. Fill quota: " $ Quota $ ".";
}

defaultproperties
{
    Quota=6
    AutoFill=True
    RemoteRole=ROLE_None
}
