class RB_HeadBall extends HeadBallGame
    config(PaydorBots);

var() globalconfig int  MinPlayers;
var   int           NumBots;
var int         RemainingBots;
var() globalconfig int  InitialBots;
var     BotInfo BotConfig;
var class<BotInfo> BotConfigType;
var     bool            bStartBots;

function PostBeginPlay()
{
    BotConfig = spawn(BotConfigType);
    if ( (Level.NetMode == NM_Standalone) )
        RemainingBots = MinPlayers;
    Super.PostBeginPlay();
    MaxTeams=2;
    bStartBots = false;
}

function StartGame()
{
    local Pawn aPawn;

    BroadcastLocalizedMessage(class'HBStartGameMessage');
    RemainingTime = 60 * TimeLimit;
    HeadBallGameReplicationInfo(GameReplicationInfo).bGameStarted = true;
    HeadBallGameReplicationInfo(GameReplicationInfo).bCountingDown = false;
    HeadBallGameReplicationInfo(GameReplicationInfo).bStopCountDown = false;

    GameReplicationInfo.RemainingTime = RemainingTime;
    bGameStarted = true;
    bCountingDown = false;
    bStartBots = true;
}

function byte AssessBotAttitude(Bots aBot, Pawn Other)
{
    if(!bStartBots)
        return 2;
    else
        return 1;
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

function bool RestartPlayer( pawn aPlayer )
{
    local ValhallaBot B;
    local bool bResult;

    B = ValhallaBot(aPlayer);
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

function bool CheckTeamsReady()
{
    local int i;

    return true;
}

function bool AddBot()
{
    local NavigationPoint StartSpot;
    local ValhallaBot NewBot;
    local int BotN, DesiredTeam;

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

    DesiredTeam = BotConfig.GetBotTeam(BotN);
    if ( (DesiredTeam == 255) || !ChangeTeam(NewBot, DesiredTeam) )
    {
        ChangeTeam(NewBot, NextBotTeam);
        NextBotTeam++;
        if ( NextBotTeam >= MaxTeams )
            NextBotTeam = 0;
    }

    if ( bSpawnInTeamArea )
    {
        StartSpot = FindPlayerStart(newBot, newBot.PlayerReplicationInfo.Team);
        if ( StartSpot != None )
        {
            NewBot.SetLocation(StartSpot.Location);
            NewBot.SetRotation(StartSpot.Rotation);
            NewBot.ViewRotation = StartSpot.Rotation;
            NewBot.ClientSetRotation(NewBot.Rotation);
            StartSpot.PlayTeleportEffect( NewBot, true );
        }
    }

    return true;
}

function Logout(pawn Exiting)
{
    Super.Logout(Exiting);
    if ( Exiting.IsA('ValhallaBot') )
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
    SettingsMenuType="PaydorBots.HBGameSettingsSC"
    BeaconName="RBHeadBall"
    GameName="RB Head-Ball"
}
