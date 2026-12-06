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

function EnteredQueueZone(Pawn Fighter)
{
    local int Slot;
    if (Bots(Fighter) != None)
        for (Slot = 0; Slot < ArrayCount(RBArenaQueue); Slot++)
            if (RBArenaQueue[Slot].bUsed && RBArenaQueue[Slot].aPlayer == Fighter)
                return;
    Super.EnteredQueueZone(Fighter);
}

function LeftQueueZone(Pawn Fighter)
{
    if (Bots(Fighter) == None)
        Super.LeftQueueZone(Fighter);
}

function Timer()
{
    local Pawn Fighter;
    if (!bGameEnded && maxArenaTeam > 0)
        for (Fighter = Level.PawnList; Fighter != None; Fighter = Fighter.NextPawn)
            if (Bots(Fighter) != None && Fighter.Health > 0 && !Fighter.bHidden
                && Fighter.PlayerReplicationInfo != None && !IsPlaying(Fighter, 255))
                EnteredQueueZone(Fighter);
    Super.Timer();
}

function EquipPawn(Pawn Fighter, PlayerInventory Loadout)
{
    local Weapon StartingWeapon;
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
    if (!FriendlyFire && Injured != None && Attacker != None
        && Injured.PlayerReplicationInfo != None && Attacker.PlayerReplicationInfo != None
        && Injured.PlayerReplicationInfo.Team == Attacker.PlayerReplicationInfo.Team)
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
