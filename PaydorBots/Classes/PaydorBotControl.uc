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
    local PaydorTeamGame TeamGame;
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
    TeamGame = PaydorTeamGame(Level.Game);
    if (TeamGame != None)
        TeamGame.BalanceBots();
    return true;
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
