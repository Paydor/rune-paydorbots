class PaydorArena extends RB_ArenaGame;

var bool FriendlyFire;

function PostBeginPlay()
{
    Super.PostBeginPlay();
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
    return false;
}

function bool FightIsLive()
{
    return GameState == ASTATE_DuringMatch && bStartedTimer;
}

function SetBotFighterReady(Bots Fighter, bool bReady)
{
    if (Fighter == None || Fighter.Health <= 0)
        return;
    if (!bReady)
        Fighter.GotoState('ArenaCountdown');
    else if (Fighter.IsInState('ArenaCountdown'))
    {
        if (FightIsLive())
        {
            Fighter.bArenaPreparing = false;
            Fighter.bArenaReadyToQueue = false;
        }
        Fighter.GotoState('Roaming');
    }
}

function SetBotFightersReady(bool bReady)
{
    local int Slot;
    for (Slot = 0; Slot < maxArenaTeam; Slot++)
    {
        SetBotFighterReady(Bots(ChampionList[Slot].Fighter), bReady);
        SetBotFighterReady(Bots(ChallengerList[Slot].Fighter), bReady);
    }
}

function StateChangeFighters(bool bReady)
{
    Super.StateChangeFighters(bReady);
    SetBotFightersReady(bReady);
}

function ResetStateChange()
{
    local Pawn Fighter;
    Super.ResetStateChange();
    for (Fighter = Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
        SetBotFighterReady(Bots(Fighter), true);
}

function StartMatch()
{
    // The engine teleports fighters before it releases their controls on the next timer tick.
    SetBotFightersReady(false);
    Super.StartMatch();
}

function EnteredQueueZone(Pawn Fighter)
{
    if (Fighter == None || Fighter.PlayerReplicationInfo == None || maxArenaTeam == 0)
        return;
    if (Bots(Fighter) != None)
        if (!Bots(Fighter).bArenaReadyToQueue || IsPlaying(Fighter, 255) || BotQueued(Bots(Fighter)))
            return;
    Super.EnteredQueueZone(Fighter);
}

function LeftQueueZone(Pawn Fighter)
{
    if (Bots(Fighter) == None)
        Super.LeftQueueZone(Fighter);
}

function int QueueSlot(Pawn Fighter)
{
    local int Slot;
    for (Slot = 0; Slot < ArrayCount(RBArenaQueue); Slot++)
        if (RBArenaQueue[Slot].bUsed && RBArenaQueue[Slot].aPlayer == Fighter)
            return Slot;
    return -1;
}

function bool BotQueued(Bots Fighter)
{
    return QueueSlot(Fighter) >= 0;
}

function Killed(Pawn Killer, Pawn Fighter, name DamageType)
{
    local int Slot;
    Super.Killed(Killer, Fighter, DamageType);
    if (Bots(Fighter) != None)
    {
        Slot = QueueSlot(Fighter);
        if (Slot >= 0)
            RemoveQueueElement(Slot);
    }
}

function bool RestartPlayer(Pawn Fighter)
{
    if (Bots(Fighter) != None && Fighter != RBLastRestarted)
    {
        if (GameState == ASTATE_DuringMatch && IsPlaying(Fighter, 255))
            return false;
        Bots(Fighter).bArenaPreparing = true;
        Bots(Fighter).bArenaReadyToQueue = false;
        Bots(Fighter).bPauseForPassing = false;
        Bots(Fighter).ArenaRestarts++;
    }
    return Super.RestartPlayer(Fighter);
}

function EquipPawn(Pawn Fighter, PlayerInventory Loadout)
{
    local Weapon StartingWeapon;
    local int Slot;

    // The base Arena loadout expects human pawns to support stowing each of these.
    if (Bots(Fighter) != None)
        for (Slot = 0; Slot < ArrayCount(Loadout.StowedWeapons); Slot++)
            Loadout.StowedWeapons[Slot] = None;
    Super.EquipPawn(Fighter, Loadout);
    if (Bots(Fighter) == None || Fighter.Weapon != None || Fighter.BodyPartMissing(BODYPART_RARM1))
        return;
    StartingWeapon = Spawn(class'VikingBroadSword',,, Fighter.Location);
    if (StartingWeapon != None)
    {
        StartingWeapon.Instigator = Fighter;
        StartingWeapon.bTossedOut = true;
        StartingWeapon.BecomeItem();
        Fighter.AddInventory(StartingWeapon);
        Fighter.AcquireInventory(StartingWeapon);
    }
}

function ReduceDamage(out int BluntDamage, out int SeverDamage, name DamageType, Pawn Injured, Pawn Attacker)
{
    Super(RuneMultiPlayer).ReduceDamage(BluntDamage, SeverDamage, DamageType, Injured, Attacker);
    if (Injured != None && Attacker != None && Injured != Attacker
        && Injured.PlayerReplicationInfo != None && Attacker.PlayerReplicationInfo != None
        && (!FightIsLive() || !IsPlaying(Injured, 255) || !IsPlaying(Attacker, 255)
            || ArenaZone(Injured.Region.Zone) == None || ArenaZone(Attacker.Region.Zone) == None
            || (!FriendlyFire && Injured.PlayerReplicationInfo.Team == Attacker.PlayerReplicationInfo.Team)))
    {
        BluntDamage = 0;
        SeverDamage = 0;
    }
}

defaultproperties
{
    BotConfigType=class'PaydorHOVBotInfo'
    GameName="PaydorBots Arena"
}
