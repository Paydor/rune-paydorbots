class RB_DeathMatch extends RuneGameInfo
    config(PaydorBots);

var() globalconfig int  FragLimit;
var() globalconfig int  TimeLimit;
var() bool  bMultiPlayerBots;
var() globalconfig bool bChangeLevels;
var() globalconfig bool bHardCoreMode;
var() globalconfig bool bMegaSpeed;
var() globalconfig int  MinPlayers;

var bool    bDontRestart;
var bool    bAlreadyChanged;
var bool    bFirstBlood;
var int RemainingTime;

var   int           NumBots;
var int         RemainingBots;
var() globalconfig int  InitialBots;
var     BotInfo     BotConfig;
var class<BotInfo> BotConfigType;

var localized string GlobalNameChange;
var localized string NoNameChange;
var localized string TimeMessage[16];
var localized string GlobalNameChangeTrailer;
var localized string FirstBloodMsg;
var localized string SpreeMsg;
var localized string SpreeEndMsg;
var localized string SpreeEndTrailer;
var localized string HeadKillMsg;

var localized string CrushedMessage;
var localized string DrownedMessage;
var localized string FellMessage;
var localized string ThrownMessage;
var localized string NormalMessage;
var localized string FireMessage;
var localized string HeadMessage;
var localized string SuicidedMessage;

var NavigationPoint LastStartSpot;
var Runes Runess;
var bool bLevelHasTeamOnly;
var bool bInitGame;

function PostBeginPlay()
{
    local string NextPlayerClass;
    local int i;
    local NavigationPoint N;

    BotConfig = spawn(BotConfigType);
    RemainingTime = 60 * TimeLimit;
    if ( Level.NetMode == NM_Standalone )
        RemainingBots = (MinPlayers - 1);
    Super.PostBeginPlay();

    GameReplicationInfo.RemainingTime = RemainingTime;
}

function PreCacheReferences()
{

}

function int GetIntOption( string Options, string ParseString, int CurrentValue)
{
    if ( !bTeamGame && (ParseString ~= "Team") )
        return 255;

    return Super.GetIntOption(Options, ParseString, CurrentValue);
}

function bool IsRelevant(actor Other)
{
    if ( bMegaSpeed && Other.IsA('Pawn') && Pawn(Other).bIsPlayer )
    {
        Pawn(Other).GroundSpeed *= 1.5;
        Pawn(Other).WaterSpeed *= 1.5;
        Pawn(Other).AirSpeed *= 1.5;
        Pawn(Other).Acceleration *= 1.5;
    }
    return Super.IsRelevant(Other);
}

function bool FindSpecialAttractionFor(Bots aBot)
{
    return false;
}

function bool FindPathToFortFor(Bots aBot, Actor Dest)
{
    local Runes F;

    if ( Dest == None )
        return false;

    F = Runes(Dest);
    aBot.MoveTarget = aBot.FindPathToward(Dest);

    if ( aBot.MoveTarget == None )
        return false;
    else
    {
        SetAttractionStateFor(aBot);
        return true;
    }
}

function SetAttractionStateFor(Bots aBot)
{
    if ( aBot.Enemy != None )
    {
        if ( !aBot.IsInState('Hunting') )
        {
            aBot.TweenToMoving(0.15);
            aBot.GotoState('Hunting','SpecialNavig');
        }
    }
    else if ( !aBot.IsInState('Roaming') )
    {
        aBot.TweenToMoving(0.15);
        aBot.GotoState('Roaming', 'SpecialNavig');
    }
}

function LogGameParameters(StatLog StatLog)
{
    if (StatLog == None)
        return;

    Super.LogGameParameters(StatLog);

    StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"FragLimit"$Chr(9)$FragLimit);
    StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"TimeLimit"$Chr(9)$TimeLimit);
    StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MultiPlayerBots"$Chr(9)$bMultiPlayerBots);
    StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"HardCore"$Chr(9)$bHardCoreMode);
    StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MegaSpeed"$Chr(9)$bMegaSpeed);
}

function float PlayerJumpZScaling()
{
    if ( bHardCoreMode )
        return 1.1;
    else
        return 1.0;
}

function SetGameSpeed( Float T )
{
    GameSpeed = FMax(T, 0.1);
    Level.TimeDilation = GameSpeed;
    SetTimer(Level.TimeDilation, true);
}

event InitGame( string Options, out string Error )
{
    local string InOpt;

    Super.InitGame(Options, Error);

    FragLimit = GetIntOption( Options, "FragLimit", FragLimit );
    TimeLimit = GetIntOption( Options, "TimeLimit", TimeLimit );

    InOpt = ParseOption( Options, "CoopWeaponMode");
    if ( InOpt != "" )
    {
        log("CoopWeaponMode "$bool(InOpt));
        bCoopWeaponMode = bool(InOpt);
    }
}

function string GetRules()
{
    local string ResultSet;
    ResultSet = Super.GetRules();

    ResultSet = ResultSet$"\\timelimit\\"$TimeLimit;

    ResultSet = ResultSet$"\\fraglimit\\"$FragLimit;

    if( bMultiplayerBots )
        Resultset = ResultSet$"\\MultiplayerBots\\"$true;
    else
        Resultset = ResultSet$"\\MultiplayerBots\\"$false;

    if( bChangeLevels )
        Resultset = ResultSet$"\\ChangeLevels\\"$true;
    else
        Resultset = ResultSet$"\\ChangeLevels\\"$false;

    return ResultSet;
}

function ReduceDamage(out int BluntDamage, out int SeverDamage, name DamageType, pawn injured, pawn instigatedBy)
{
    if (injured.Region.Zone.bNeutralZone)
    {
        BluntDamage = 0;
        SeverDamage = 0;
    }
    else if (injured.bIsPlayer)
    {
        if ( bHardCoreMode )
        {
            BluntDamage *= 1.5;
            SeverDamage *= 1.5;
        }

        if (injured.ReducedDamageType=='All')
        {
            BluntDamage = 0;
            SeverDamage = 0;
        }
        else if (injured.ReducedDamageType=='conventional')
        {
            if (DamageType=='blunt' || DamageType=='thrownweaponblunt' ||
                DamageType=='sever' || DamageType=='thrownweaponsever' ||
                DamageType=='bluntsever' || DamageType=='thrownweaponbluntsever')
            {
                BluntDamage = float(BluntDamage) * (1 - injured.ReducedDamagePct);
                SeverDamage = float(SeverDamage) * (1 - injured.ReducedDamagePct);
            }
        }
        else if (injured.Inventory != None)
        {
            injured.Inventory.ReduceDamage(BluntDamage, SeverDamage, DamageType, injured.Location);
        }
    }

    if ( instigatedBy == None)
        return;

    BluntDamage *= instigatedBy.DamageScaling;
    SeverDamage *= instigatedBy.DamageScaling;
}

function float PlaySpawnEffect(inventory Inv)
{
    if(Inv.IsA('BotSpawnRune'))
        return 0.0;
    else
    {
        spawn( class 'RespawnFire',,, Inv.Location );
        return 0.3;
    }
}

function PlayTeleportEffect( actor Incoming, bool bOut, bool bSound)
{
    local actor PTE;

    if ( Incoming.bIsPawn && (Incoming.Skeletal != None) )
    {
        if ( bSound )
        {
            PTE = spawn(class'RespawnFire',Incoming,, Incoming.Location, Incoming.Rotation);

            PTE.PlaySound(Sound'OtherSnd.Respawns.respawn02',, 10.0);
        }
    }
}

function RestartGame()
{
    local string NextMap;
    local MapList myList;

    if ( bDontRestart )
        return;

    log("Restart Game");

    if ( bChangeLevels && !bAlreadyChanged && (MapListType != None) )
    {

        bAlreadyChanged = true;
        myList = spawn(MapListType);
        NextMap = myList.GetNextMap();
        myList.Destroy();
        if ( NextMap == "" )
            NextMap = GetMapName(MapPrefix, NextMap,1);
        if ( NextMap != "" )
        {
            log("Changing to "$NextMap);
            Level.ServerTravel(NextMap, false);
            return;
        }
    }

    Level.ServerTravel("?Restart" , false);
}

event playerpawn Login
(
    string Portal,
    string Options,
    out string Error,
    class<playerpawn> SpawnClass
)
{
    local playerpawn NewPlayer;

    NewPlayer = Super.Login(Portal, Options, Error, SpawnClass );
    if ( NewPlayer != None )
    {
        if ( Left(NewPlayer.PlayerReplicationInfo.PlayerName, 6) == DefaultPlayerName )
            ChangeName( NewPlayer, (DefaultPlayerName$NumPlayers), false );
        NewPlayer.bAutoActivate = true;
    }
    return NewPlayer;
}

function bool AddBot()
{
    local NavigationPoint StartSpot;
    local bots NewBot;
    local int BotN;

    Difficulty = BotConfig.Difficulty;
    BotN = BotConfig.ChooseBotInfo();

    StartSpot = FindPlayerStart(None, 255);
    if( StartSpot == None )
    {
        log("Could not find starting spot for Bot");
        return false;
    }

    NewBot = Spawn(BotConfig.GetBotClass(BotN),,,StartSpot.Location,StartSpot.Rotation);

    switch(Difficulty)
    {
    case 0:
        break;
    case 1:
        NewBot.Strength *= 1.2;
        NewBot.Health *= 1.2;
        break;
    case 2:
        NewBot.Strength *= 1.5;
        NewBot.Health *= 1.5;
        break;
    case 3:
        NewBot.Strength *= 2.0;
        NewBot.Health *= 2.0;
        break;
    }

    if ( NewBot == None )
        return false;

    if ( (bHumansOnly || Level.bHumansOnly) && !NewBot.bIsHuman )
    {
        NewBot.Destroy();
        log("Failed to spawn bot");
        return false;
    }

    StartSpot.PlayTeleportEffect(NewBot, true);

    BotConfig.Individualize(NewBot, BotN, NumBots);
    NewBot.ViewRotation = StartSpot.Rotation;

    BroadcastMessage( NewBot.PlayerReplicationInfo.PlayerName$EnteredMessage, true );

    AddDefaultInventory( NewBot );
    NumBots++;

    NewBot.PlayerReplicationInfo.bIsABot = True;

    NewBot.PlayerReplicationInfo.PlayerID = CurrentID++;

    return true;
}

function Logout(pawn Exiting)
{
    Super.Logout(Exiting);
    if ( Exiting.IsA('Bots') )
        NumBots--;
    if ( (Level.NetMode != NM_Standalone) && NeedPlayers() && !AddBot() )
        RemainingBots++;
}

function SendCountdownMessage()
{

}

function bool TooManyBots()
{
    return (NumBots + NumPlayers > MinPlayers);
}

function bool NeedPlayers()
{
    return (!bGameEnded && (NumPlayers + NumBots < MinPlayers));
}

function Timer()
{
    Super.Timer();

    if ( Level.NetMode != NM_Standalone )
    {
        if ( NeedPlayers() )
            AddBot();
    }
    else
        while ( (RemainingBots > 0) && AddBot() )
            RemainingBots--;

    if ( bGameEnded )
    {
        RemainingTime--;
        if ( RemainingTime < -7 )
            RestartGame();
    }
    else if ( TimeLimit > 0 )
    {
        RemainingTime--;
        GameReplicationInfo.RemainingTime = RemainingTime;
        if (RemainingTime % 60 == 0)
            GameReplicationInfo.RemainingMinute = RemainingTime;
        SendCountdownMessage();
        if ( RemainingTime <= 0 )
            EndGame("timelimit");
    }
}

function NavigationPoint FindPlayerStart( Pawn Player, optional byte InTeam, optional string incomingName )
{
    local PlayerStart Dest, Candidate[4], Best;
    local float Score[4], BestScore, NextDist;
    local pawn OtherPlayer;
    local int i, num;
    local Teleporter Tel;
    local NavigationPoint N;

    if( incomingName!="" )
        foreach AllActors( class 'Teleporter', Tel )
            if( string(Tel.Tag)~=incomingName )
                return Tel;

    num = 0;

    N = Level.NavigationPointList;
    While ( N != None )
    {
        if ( N.IsA('PlayerStart') && !N.Region.Zone.bWaterZone )
        {
            if (num<4)
                Candidate[num] = PlayerStart(N);
            else if (Rand(num) < 4)
                Candidate[Rand(4)] = PlayerStart(N);
            num++;
        }
        N = N.nextNavigationPoint;
    }

    if (num == 0 )
        foreach AllActors( class 'PlayerStart', Dest )
        {
            if (num<4)
                Candidate[num] = Dest;
            else if (Rand(num) < 4)
                Candidate[Rand(4)] = Dest;
            num++;
        }

    if (num>4) num = 4;
    else if (num == 0)
        return None;

    for (i=0;i<num;i++)
        Score[i] = 4000 * FRand();

    for ( OtherPlayer=Level.PawnList; OtherPlayer!=None; OtherPlayer=OtherPlayer.NextPawn)
        if ( OtherPlayer.bIsPlayer && (OtherPlayer.Health > 0) )
            for (i=0;i<num;i++)
                if ( OtherPlayer.Region.Zone == Candidate[i].Region.Zone )
                {
                    NextDist = VSize(OtherPlayer.Location - Candidate[i].Location);
                    if (NextDist < OtherPlayer.CollisionRadius + OtherPlayer.CollisionHeight)
                        Score[i] -= 1000000.0;
                    else if ( (NextDist < 2000) && OtherPlayer.LineOfSightTo(Candidate[i]) )
                        Score[i] -= 10000.0;
                }

    BestScore = Score[0];
    Best = Candidate[0];
    for (i=1;i<num;i++)
        if (Score[i] > BestScore)
        {
            BestScore = Score[i];
            Best = Candidate[i];
        }

    return Best;
}

function byte AssessBotAttitude(Bots aBot, Pawn Other)
{
    return 1;
}

function bool RestartPlayer( pawn aPlayer )
{
    local Bots B;
    local bool bResult;

    B = Bots(aPlayer);
    if ( (B != None)
        && (Level.NetMode != NM_Standalone)
        && TooManyBots() )
    {
        aPlayer.Destroy();
        return false;
    }
    bResult = Super.RestartPlayer(aPlayer);

    return bResult;
}

function AcceptInventory(pawn PlayerPawn)
{

    local inventory Inv;
    local inventory next;

    for( Inv=PlayerPawn.Inventory; Inv!=None; Inv = next )
    {
        next = Inv.Inventory;
        Inv.Destroy();
    }
    PlayerPawn.Weapon = None;
    PlayerPawn.SelectedItem = None;
    AddDefaultInventory( PlayerPawn );
}

function ChangeName( Pawn Other, coerce string S, bool bNameChange )
{
    local pawn APlayer;

    if ( S == "" )
        return;

    if (Other.PlayerReplicationInfo.PlayerName~=S)
        return;

    APlayer = Level.PawnList;

    While ( APlayer != None )
    {
        if ( APlayer.bIsPlayer && (APlayer.PlayerReplicationInfo.PlayerName~=S) )
        {
            Other.ClientMessage(S$NoNameChange);
            return;
        }
        APlayer = APlayer.NextPawn;
    }

    if (bNameChange)
        BroadcastMessage(Other.PlayerReplicationInfo.PlayerName$GlobalNameChange$S$GlobalNameChangeTrailer, false);

    Other.PlayerReplicationInfo.PlayerName = S;

    if (LocalLog != None)
        LocalLog.LogNameChange(Other);
    if (WorldLog != None)
        WorldLog.LogNameChange(Other);
}

function bool ShouldRespawn(Actor Other)
{
    return ( (Inventory(Other) != None) && (Inventory(Other).ReSpawnTime!=0.0) );
}

function bool CanSpectate( pawn Viewer, actor ViewTarget )
{
    return true;
}

function NotifySpree(Pawn Killer, int num)
{
    Killer.PlayerReplicationInfo.MaxSpree = Max(num, Killer.PlayerReplicationInfo.MaxSpree);
    BroadcastMessage(num@SpreeMsg@Killer.PlayerReplicationInfo.PlayerName, false );
}

function EndSpree(Pawn Killer, Pawn Other)
{
    if ( !Other.bIsPlayer )
        return;

    if ( (Killer != None) && Killer.bIsPlayer )
        BroadcastMessage(Killer.PlayerReplicationInfo.PlayerName@ SpreeEndMsg @Other.PlayerReplicationInfo.PlayerName$SpreeEndTrailer, false );
}

function Killed(pawn killer, pawn Other, name damageType)
{
    Super.Killed(killer, Other, damageType);

    if (Other.Spree > 2)
        EndSpree(Killer, Other);
    Other.Spree = 0;

    if ( (killer == None) || (Other == None) )
        return;

    if ( damageType == 'decapitated' && Killer.bIsPlayer && (Killer != Other))
    {
        Killer.PlayerReplicationInfo.HeadKills++;
        BroadcastMessage(Killer.PlayerReplicationInfo.PlayerName@HeadKillMsg, false );
    }

    if ( !bFirstBlood )
    {
        if ( Killer.bIsPlayer && (Killer != Other) )
        {
            bFirstBlood = true;
            Killer.PlayerReplicationInfo.bFirstBlood = true;
            BroadcastMessage(Killer.PlayerReplicationInfo.PlayerName@FirstBloodMsg, false );
        }
    }

    if ( Other.bIsPlayer && (Killer != None) && Killer.bIsPlayer && (Killer != Other)
        && (!bTeamGame || (Other.PlayerReplicationInfo.Team != Killer.PlayerReplicationInfo.Team)) )
    {
        Killer.Spree++;
        if ( Killer.Spree > 2 )
            NotifySpree(Killer, Killer.Spree);
    }

    if ( !bTeamGame && (FragLimit > 0) && (killer.PlayerReplicationInfo.Score >= FragLimit) )
        EndGame("fraglimit");
}

function EndGame( string Reason )
{
    local actor A;
    local pawn aPawn;

    Super.EndGame(Reason);

    GameReplicationInfo.GameEndedComments = Reason;
    GameReplicationInfo.bStopCountdown = true;

    bGameEnded = true;
    aPawn = Level.PawnList;
    RemainingTime = -1;
}

static function string KillMessage( name damageType, pawn killer )
{
    if (killer == None)
    {
        switch(damageType)
        {
            case 'suicided':
                return default.SuicidedMessage;
            case 'crushed':
                return default.CrushedMessage;
            case 'fell':
                return default.FellMessage;
        }
        return default.SuicidedMessage;
    }

    switch(damageType)
    {
        case 'drowned':
            return default.DrownedMessage;
        case 'thrownweaponblunt':
        case 'thrownweaponsever':
        case 'thrownweaponbluntsever':
            return default.ThrownMessage;
        case 'blunt':
        case 'sever':
        case 'bluntsever':
        case 'gibbed':
            return default.NormalMessage;
        case 'fire':
        case 'electricity':
            return default.FireMessage;
        case 'decapitated':
            return default.HeadMessage;
    }
    return default.NormalMessage;
}

simulated function Debug(Canvas canvas, int mode)
{
    Super.Debug(canvas, mode);

    Canvas.DrawText("RuneMultiPlayer:");
    Canvas.CurY -= 8;
    Canvas.DrawText("  FragLimit:       " $ FragLimit);
    Canvas.CurY -= 8;
    Canvas.DrawText("  TimeLimit:       " $ TimeLimit);
    Canvas.CurY -= 8;
    Canvas.DrawText("  RemainingTime:   " $ RemainingTime);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bChangeLevels:   " $ bChangeLevels);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bHardCoreMode:   " $ bHardCoreMode);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bMegaSpeed:      " $ bMegaSpeed);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bDontRestart:    " $ bDontRestart);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bAlreadyChanged: " $ bAlreadyChanged);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bFirstBlood:     " $ bFirstBlood);
    Canvas.CurY -= 8;
    Canvas.DrawText("  bLevelHasTeamOnly: " $ bLevelHasTeamOnly);
    Canvas.CurY -= 8;
}

function bool ForceAddBot()
{

    if ( Level.NetMode != NM_Standalone )
        MinPlayers = Max(MinPlayers+1, NumPlayers + NumBots + 1);
    AddBot();
}

function bool OneOnOne()
{
    return ( NumPlayers + NumBots == 2 );
}

event PostLogin( playerpawn NewPlayer )
{
    Super.PostLogin(NewPlayer);
    if ( Level.NetMode == NM_Standalone )
    {
        while ( (RemainingBots > 0) && AddBot() )
            RemainingBots--;
    }
    else
        RemainingBots = 0;
}

function AddDefaultInventory( pawn PlayerPawn )
{
    local Bots aBot;

    if ( PlayerPawn.IsA('Bots') )
        Bots(PlayerPawn).StartWeapon();

    Super.AddDefaultInventory(PlayerPawn);
}

defaultproperties
{
    bMultiPlayerBots=True
    bChangeLevels=True
    bHardCoreMode=True
    InitialBots=4
    BotConfigType=Class'PaydorBots.BotInfo'
    GlobalNameChange=" changed name to "
    NoNameChange=" is already in use"
    TimeMessage(0)="5 minutes left in the game!"
    TimeMessage(1)="4 minutes left in the game!"
    TimeMessage(2)="3 minutes left in the game!"
    TimeMessage(3)="2 minutes left in the game!"
    TimeMessage(4)="1 minute left in the game!"
    TimeMessage(5)="30 seconds left!"
    TimeMessage(6)="10 seconds left!"
    TimeMessage(7)="5 seconds and counting..."
    TimeMessage(8)="4..."
    TimeMessage(9)="3..."
    TimeMessage(10)="2..."
    TimeMessage(11)="1..."
    TimeMessage(12)="Time Up!"
    FirstBloodMsg="drew FIRST BLOOD"
    SpreeMsg="in a row for"
    SpreeEndMsg="stopped"
    SpreeEndTrailer="'s killing spree."
    HeadKillMsg=" took a trophy."
    CrushedMessage=" was crushed."
    DrownedMessage="%o got a mouthful."
    FellMessage=" suffered deceleration trauma."
    ThrownMessage="%o got skewered by %k."
    NormalMessage="%o was whacked up by %k."
    FireMessage="%o got smoked by %k."
    HeadMessage="%o died by %k's blade."
    SuicidedMessage=" died."
    bRestartLevel=False
    bPauseable=False
    bNoCheating=False
    bDeathMatch=True
    DefaultWeapon=Class'RuneI.handaxe'
    ScoreBoardType=Class'RuneI.RuneScoreboard'
    RulesMenuType="PaydorBots.RBGameRulesSC"
    SettingsMenuType="PaydorBots.RBGameSettingsSC"
    MutatorMenuType="RMenu.RuneMenuMutatorScrollClient"
    MaplistMenuType="RMenu.RuneMenuMaplistScrollClient"
    GameUMenuType="RMenu.RuneMenu"
    MultiplayerUMenuType="RMenu.RuneMenuMultiplayerTop"
    GameOptionsMenuType="RMenu.RuneMenuOptionsTop"
    MapListType=Class'PaydorBots.BotDeathmatchMapList'
    MapPrefix="DM"
    BeaconName="DM"
    GameName="RB Death-Match"
}
