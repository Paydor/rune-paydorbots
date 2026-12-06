class RB_ArenaGame extends ArenaGameInfo
    config(PaydorBots);

var() globalconfig int  MinPlayers;
var   int           NumBots;
var int         RemainingBots;
var() globalconfig int  InitialBots;
var     BotInfo BotConfig;
var class<BotInfo>  BotConfigType;
var     Pawn            RBLastRestarted;
var     bool            bBotReady;

var struct RBArenaPlayerInfo
{
    var Pawn aPlayer;
    var bool bUsed;
} RBArenaQueue[16];

function PostBeginPlay()
{
    BotConfig = spawn(BotConfigType);
    if ( (Level.NetMode == NM_Standalone) )
        RemainingBots = MinPlayers - 1;
    Super.PostBeginPlay();
}

function ResetDeadPlayers()
{
    local Pawn aPawn;

    bBotReady = false;
    for(aPawn = Level.PawnList; aPawn != None; aPawn = aPawn.NextPawn)
    {
        if (aPawn.PlayerReplicationInfo != None)
        {
            if(aPawn.PlayerReplicationInfo.Team == LTYPE_Champion)
                RestartFighter(aPawn);
        }
    }
}

function RBCopyPlayerInfo(out RBArenaPlayerInfo dest, RBArenaPlayerInfo src)
{
    dest.bUsed = src.bUsed;
    dest.aPlayer = src.aPlayer;
}

function GetNewChampions()
{
    local int i;

    i = 0;
    while(!IsFull(LTYPE_Champion))
    {
        if(RBArenaQueue[i].bUsed && RBArenaQueue[i].aPlayer != None)
        {
            if(!IsPlaying(RBArenaQueue[i].aPlayer, 255))
            {
                RBArenaQueue[i].aPlayer.PlayerReplicationInfo.Team = LTYPE_Champion;
                AddFighter(LTYPE_Champion, RBArenaQueue[i].aPlayer);
            }

            i++;
        }
        else
            break;
    }

    GetNextChallengers(i);
}

function GetNextChallengers(int startIndex)
{
    local int i, x;
    local Pawn NewChallenger;

    x = startIndex;
    while(!IsFull(LTYPE_Challenger))
    {
        if(!RBArenaQueue[x].bUsed || RBArenaQueue[x].aPlayer == None)
            return;

        if(!IsPlaying(RBArenaQueue[x].aPlayer, 255))
        {
            RBArenaQueue[x].aPlayer.PlayerReplicationInfo.Team = LTYPE_Challenger;
            AddFighter(LTYPE_Challenger, RBArenaQueue[x].aPlayer);
        }

        x++;
    }

    return;
}

function RemoveQueueElement(int element)
{
    local int i;

    if(RBArenaQueue[element].bUsed)
    {
        RBArenaQueue[element].aPlayer.PlayerReplicationInfo.TeamID = 255;
        RBArenaQueue[element].bUsed = false;
        RBArenaQueue[element].aPlayer = None;

        for(i = element; i < 15; i++)
        {
            if(!RBArenaQueue[i+1].bUsed)
                return;

            RBCopyPlayerInfo(RBArenaQueue[i], RBArenaQueue[i+1]);

            RBArenaQueue[i].aPlayer.PlayerReplicationInfo.TeamID = (i+1);
            RBArenaQueue[i+1].bUsed = false;
            RBArenaQueue[i+1].aPlayer = None;
        }
    }
}

function RemoveFromQueue(Pawn aPawn)
{
    local bool bFound;
    local int i;

    bFound = false;

    if(aPawn == None )
        return;

    for(i = 0; i < 16; i++)
    {
        if(bFound)
        {
            if(RBArenaQueue[i].bUsed)
            {
                aPawn.PlayerReplicationInfo.TeamID = 255;

                RBCopyPlayerInfo(RBArenaQueue[i-1], RBArenaQueue[i]);

                RBArenaQueue[i-1].aPlayer.PlayerReplicationInfo.TeamID = (i);
                RBArenaQueue[i].bUsed = false;
                RBArenaQueue[i].aPlayer = None;
            }
            else
                return;
        }
        else if(RBArenaQueue[i].bUsed && RBArenaQueue[i].aPlayer == aPawn)
        {
            bFound = true;

            RBArenaQueue[i].aPlayer.PlayerReplicationInfo.TeamID = 255;
            RBArenaQueue[i].bUsed = false;
            RBArenaQueue[i].aPlayer = None;
        }
        else if(!RBArenaQueue[i].bUsed)
            return;
    }
}

function int GetQueueSize()
{
    local int i;
    local int count;

    count = 0;

    for(i = 0; i < 16; i++)
    {
        if(!RBArenaQueue[i].bUsed)
            return count;
        else if(RBArenaQueue[i].aPlayer != None && !IsPlaying(RBArenaQueue[i].aPlayer, 255) && RBArenaQueue[i].aPlayer.Health > 0)
            count++;
        else if(RBArenaQueue[i].aPlayer != None && RBArenaQueue[i].aPlayer.Health <= 0)
            RemoveQueueElement(i);
    }

    return count;
}

function EnteredQueueZone(Pawn aPawn)
{
    local int i;

    if(aPawn == None )
        return;

    for(i = 0; i < 16; i++)
    {
        if(!RBArenaQueue[i].bUsed)
        {
            RBArenaQueue[i].bUsed = true;
            RBArenaQueue[i].aPlayer = aPawn;
            aPawn.PlayerReplicationInfo.TeamID = (i+1);

            i = 16;
        }
    }

    if(GameState == ASTATE_WaitingPlayers)
        InterruptMatchStart();
}

function RestartFighter(Pawn aPlayer)
{
    local ArenaStart aStart;
    local RunePlayer rPlayer;

    if(aPlayer == None)
        return;
    bBotReady = false;

    RBLastRestarted = aPlayer;
    if(aPlayer.IsA('PlayerPawn'))
        PlayerPawn(aPlayer).ServerRestartPlayer();
    else
        aPlayer.RestartPlayer();
    aStart = FindArenaStart(aPlayer, aPlayer.PlayerReplicationInfo.Team);

    if (aStart != None && aPlayer.SetLocation(aStart.Location))
        SetArenaTeleportSpot(aStart, aPlayer);

    RestorePawnHealth(aPlayer);

    rPlayer = RunePlayer(aPlayer);
    if (rPlayer!=None)
    {
        rPlayer.OldCameraStart = rPlayer.Location;
        rPlayer.OldCameraStart.Z += rPlayer.CameraHeight;
        rPlayer.CurrentDist = rPlayer.CameraDist;
        rPlayer.LastTime = 0;
        rPlayer.CurrentTime = 0;
        rPlayer.CurrentRotation = rPlayer.Rotation;
    }

    if (maxArenaTeam != 1)
        aPlayer.DesiredColorAdjust = GetTeamVectorColor(GetListColor(aPlayer.PlayerReplicationInfo.Team));
}

function bool RestartPlayer( pawn aPlayer )
{
    local Bots B;
    local bool result;

    B = Bots(aPlayer);
    if ( (B != None)
        && (Level.NetMode != NM_Standalone)
        && TooManyBots() )
    {
        aPlayer.Destroy();
        return false;
    }

    if(aPlayer != None && aPlayer == RBLastRestarted)
    {
        RBLastRestarted = None;
        return true;
    }

    result = Super(RuneMultiplayer).RestartPlayer(aPlayer);

    aPlayer.DesiredColorAdjust = aPlayer.Default.DesiredColorAdjust;
    aPlayer.MaxHealth = 200;
    aPlayer.Health = 200;
    bBotReady = false;

    if(aPlayer != None)
    {
        aPlayer.PlayerReplicationInfo.Team = 255;
        aPlayer.PlayerReplicationInfo.TeamID = 255;
    }

    return result;
}

function ReduceDamage( out int BluntDamage, out int SeverDamage, name DamageType, pawn injured, pawn instigatedBy )
{
    local Pawn aInstigator, aInjured;

    Super(RuneMultiplayer).ReduceDamage(BluntDamage, SeverDamage, DamageType, injured, instigatedBy);

    if(injured == None || instigatedBy == None)
        return;

    if(instigatedBy.PlayerReplicationInfo.Team == injured.PlayerReplicationInfo.Team)
    {
        BluntDamage = 0;
        SeverDamage = 0;
    }
}

function AnnounceResults(byte lType)
{
    local Pawn aPawn;
    local Pawn aPlayer, aLoser, aWinner;

    if(maxArenaTeam == 1)
    {
        if(lType == LTYPE_Champion)
        {
            aWinner = ChampionList[0].Fighter;
            if(aWinner == None)
            {
                return;
            }
            aLoser = ChallengerList[0].Fighter;
            if(aLoser == None)
            {
                return;
            }

            BroadcastLocalizedMessage(class'MatchResultMessage', 1, aWinner.PlayerReplicationInfo, aLoser.PlayerReplicationInfo);

        }
        else if(lType == LTYPE_Challenger)
        {
            aWinner = ChallengerList[0].Fighter;
            if(aWinner == None)
            {
                return;
            }

            aLoser = ChampionList[0].Fighter;
            if(aLoser == None)
            {
                return;
            }

            BroadcastLocalizedMessage(class'MatchResultMessage', 2, aWinner.PlayerReplicationInfo, aLoser.PlayerReplicationInfo);

        }

    }
    else
    {
        if(lType == LTYPE_Champion)
            BroadcastLocalizedMessage(class'MatchResultMessage', 3);

        else if(lType == LTYPE_Challenger)
            BroadcastLocalizedMessage(class'MatchResultMessage', 4);
    }

}

function MoveChallengers()
{
    local int i, temp;
    local Pawn aPlayer;
    local ArenaGameReplicationInfo ArenaGRI;
    bBotReady = true;

    if(!IsEmpty(LTYPE_Challenger))
    {
        for(i = 0; i < maxArenaTeam; i++)
        {
            if(ChallengerList[i].Fighter != None)
            {
                aPlayer = ChallengerList[i].Fighter;
                if(aPlayer != None)
                    aPlayer.PlayerReplicationInfo.Team = LTYPE_Champion;

                CopyFighterList(ChampionList[i], ChallengerList[i]);
                ClearFighterList(ChallengerList[i]);
            }
        }

        if(maxArenaTeam != 1)
        {
            ArenaGRI = ArenaGameReplicationInfo(GameReplicationInfo);
            temp = TeamCurrentColor[LTYPE_Champion];
            TeamCurrentColor[LTYPE_Champion] = TeamCurrentColor[LTYPE_Challenger];
            TeamCurrentColor[LTYPE_Challenger] = temp;
            if(ArenaGRI != None)
            {
                ArenaGRI.TeamColor[LTYPE_Champion] = TeamCurrentColor[LTYPE_Champion];
                ArenaGRI.TeamColor[LTYPE_Challenger] = TeamCurrentColor[LTYPE_Challenger];
            }
        }
    }
}

function Pawn AddFighter(byte aType, Pawn aPawn)
{
    local int i;

    bBotReady = true;
    if(aType == LTYPE_Champion)
    {
        for(i = 0; i < maxArenaTeam; i++)
        {
            if(ChampionList[i].Fighter == None)
            {
                ChampionList[i].Fighter = aPawn;
                if(aPawn != None)
                    aPawn.PlayerReplicationInfo.Team = LTYPE_Champion;

                ChampionList[i].bNewFighter = true;
                return ChampionList[i].Fighter;
            }
        }
    }
    else if(aType == LTYPE_Challenger)
    {
        for(i = 0; i < maxArenaTeam; i++)
        {
            if(ChallengerList[i].Fighter == None)
            {
                ChallengerList[i].Fighter = aPawn;
                if(aPawn != None)
                    aPawn.PlayerReplicationInfo.Team = LTYPE_Challenger;

                ChallengerList[i].bNewFighter = true;
                return ChallengerList[i].Fighter;
            }
        }
    }

    return None;
}

function bool IsPlaying(Pawn aPawn, byte aType)
{
    local int i;

    if (aPawn != None && aPawn.PlayerReplicationInfo != None)
    {
        if(aType == 255 && (aPawn.PlayerReplicationInfo.Team == 0 || aPawn.PlayerReplicationInfo.Team == 1))
            return true;
        else if(aType != 255 && aPawn.PlayerReplicationInfo.Team == aType)
            return true;
    }

    return false;
}

function Pawn RemoveFighter(byte aType, Pawn aPawn)
{
    local int i;
    local Pawn foundPawn;

    bBotReady = false;
    if(aType == LTYPE_Champion)
    {
        for(i = 0; i < maxArenaTeam; i++)
        {
            if(ChampionList[i].Fighter == aPawn)
            {
                foundPawn = ChampionList[i].Fighter;

                if(aPawn != None)
                    aPawn.PlayerReplicationInfo.Team = 255;

                ClearFighterList(ChampionList[i]);
                for(i = i; i < maxArenaTeam - 1; i++)
                {
                    if(ChampionList[i+1].Fighter != None)
                    {
                        CopyFighterList(ChampionList[i], ChampionList[i+1]);
                        ClearFighterList(ChampionList[i+1]);
                    }
                    else
                        return foundPawn;
                }

                return foundPawn;
            }
        }
    }
    else if(aType == LTYPE_Challenger)
    {
        for(i = 0; i < maxArenaTeam; i++)
        {
            if(ChallengerList[i].Fighter == aPawn)
            {
                foundPawn = ChallengerList[i].Fighter;

                if(aPawn != None)
                    aPawn.PlayerReplicationInfo.Team = 255;

                ClearFighterList(ChallengerList[i]);
                for(i = i; i < maxArenaTeam - 1; i++)
                {
                    if(ChallengerList[i+1].Fighter != None)
                    {
                        CopyFighterList(ChallengerList[i], ChallengerList[i+1]);
                        ClearFighterList(ChallengerList[i+1]);
                    }
                    else
                        return foundPawn;
                }

                return foundPawn;
            }
        }
    }

    return None;
}

function bool ClearList(byte lType)
{
    local int i;
    local Pawn aPlayer;

    bBotReady = false;
    if(lType == LTYPE_Champion)
    {
        AnnounceResults(LTYPE_Challenger);

        for(i = 0; i < MaxArenaPlayers; i++)
        {
            aPlayer = ChampionList[i].Fighter;
            if(aPlayer != None)
            {
                aPlayer.PlayerReplicationInfo.Deaths += 1;
                aPlayer.PlayerReplicationInfo.Team = 255;
            }

            ClearFighterList(ChampionList[i]);

            aPlayer = ChallengerList[i].Fighter;

            if(aPlayer != None)
                aPlayer.PlayerReplicationInfo.Score += 1;
        }

        return true;
    }
    else if(lType == LTYPE_Challenger)
    {
        AnnounceResults(LTYPE_Champion);

        for(i = 0; i < MaxArenaPlayers; i++)
        {
            aPlayer = ChallengerList[i].Fighter;
            if(aPlayer != None)
            {
                aPlayer.PlayerReplicationInfo.Deaths += 1;
                aPlayer.PlayerReplicationInfo.Team = 255;
            }

            ClearFighterList(ChallengerList[i]);

            aPlayer = ChampionList[i].Fighter;
            if(aPlayer != None)
                aPlayer.PlayerReplicationInfo.Score += 1;
        }

        return true;
    }

    return false;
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

function byte AssessBotAttitude(Bots aBot, Pawn Other)
{
    if( aBot.Region.Zone.IsA('ArenaZone') && Other.Region.Zone.IsA('ArenaZone') )
        return 1;
    else
        return 2;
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

function bool AddBot()
{
    local NavigationPoint StartSpot;
    local ValhallaBot NewBot;
    local int BotN;

    Difficulty = BotConfig.Difficulty;
    BotN = BotConfig.ChooseBotInfo();

    StartSpot = FindPlayerStart(None, 255);
    if( StartSpot == None )
    {
        log("Could not find starting spot for Bot");
        return false;
    }

    NewBot = Spawn(class<ValhallaBot>(BotConfig.GetBotClass(BotN)),,,StartSpot.Location,StartSpot.Rotation);

    if ( NewBot == None )
        return false;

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

function bool TooManyBots()
{
    return (NumBots + NumPlayers > MinPlayers);
}

function bool NeedPlayers()
{
    return (!bGameEnded && (NumPlayers + NumBots < MinPlayers));
}

defaultproperties
{
    InitialBots=4
    BotConfigType=Class'PaydorBots.HOVBotInfo'
    SettingsMenuType="PaydorBots.ARGameSettingsSC"
    BeaconName="RBArena"
    GameName="RB Arena-Match"
}
