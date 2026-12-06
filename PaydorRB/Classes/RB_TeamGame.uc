class RB_TeamGame extends RB_DeathMatch;

var() config bool   bSpawnInTeamArea;
var() config bool   bNoTeamChanges;
var() config float  FriendlyFireScale;
var() config int    MaxTeams;
var TeamInfo Teams[4];
var() config float  GoalTeamScore;
var() config int    MaxTeamSize;
var  localized string NewTeamMessage;
var     int         NextBotTeam;
var byte TEAM_Red, TEAM_Blue, TEAM_Green, TEAM_Gold;
var localized string TeamColor[4];
var vector VColorRed, VColorBlue, VColorGreen, VColorGold, VColorWhite;
var int TeamSupported[4];

function PostBeginPlay()
{
    local int i;
    local NavigationPoint N;

    for (i=0;i<4;i++)
    {
        Teams[i] = Spawn(class'TeamInfo');
        Teams[i].Size = 0;
        Teams[i].Score = 0;
        Teams[i].TeamName = TeamColor[i];
        Teams[i].TeamIndex = i;
        RuneGameReplicationInfo(GameReplicationInfo).Teams[i] = Teams[i];
    }

    Super.PostBeginPlay();

    if(bLevelHasTeamOnly)
    {
        for ( N=Level.NavigationPointList; N!=None; N=N.nextNavigationPoint )
        {
            if (N.IsA('PlayerStart'))
            {

                if(PlayerStart(N).bTeamOnly)
                    TeamSupported[PlayerStart(N).TeamNumber] = 1;
            }
        }
    }
    else
    {
        for(i = 0; i < 4; i++)
        {
            TeamSupported[i] = 1;
        }
    }
}

event InitGame( string Options, out string Error )
{
    Super.InitGame(Options, Error);
    GoalTeamScore = FragLimit;
}

function InitGameReplicationInfo()
{
    Super.InitGameReplicationInfo();
    RuneGameReplicationInfo(GameReplicationInfo).GoalTeamScore = GoalTeamScore;
}

function string GetRules()
{
    local string ResultSet;
    ResultSet = Super.GetRules();

    ResultSet = ResultSet$"\\friendlyfire\\"$int(FriendlyFireScale*100)$"%";

    return ResultSet;
}

function playerpawn Login
(
    string Portal,
    string Options,
    out string Error,
    class<playerpawn> SpawnClass
)
{
    local PlayerPawn newPlayer;
    local NavigationPoint StartSpot;
    local byte newTeam;

    newPlayer = Super.Login(Portal, Options, Error, SpawnClass);
    if ( newPlayer == None)
        return None;

    newTeam = newPlayer.PlayerReplicationInfo.Team;

    if(newTeam < 0 || newTeam >= MaxTeams || TeamSupported[newTeam] == 0)
    {
        newTeam = ForceTeam(newPlayer);
    }

    if (bSpawnInTeamArea || bLevelHasTeamOnly)
    {
        StartSpot = FindPlayerStart(newPlayer, newTeam, Portal);
        if ( StartSpot != None )
        {
            NewPlayer.SetLocation(StartSpot.Location);
            NewPlayer.SetRotation(StartSpot.Rotation);
            NewPlayer.ViewRotation = StartSpot.Rotation;
            NewPlayer.ClientSetRotation(NewPlayer.Rotation);
            StartSpot.PlayTeleportEffect( NewPlayer, true );
        }
    }

    return newPlayer;
}

function byte ForceTeam(pawn aPlayer)
{
    local int i, s;
    local int NewTeam;
    local teaminfo SmallestTeam;

    for( i=0; i<MaxTeams; i++ )
    {
        if(TeamSupported[i] != 0)
        {
            if ((Teams[i].Size < MaxTeamSize) && ((SmallestTeam == None) || (SmallestTeam.Size > Teams[i].Size)))
            {
                s = i;
                SmallestTeam = Teams[i];
            }
        }
    }

    NewTeam = s;

    if(aPlayer.IsA('Spectator'))
    {
        aPlayer.PlayerReplicationInfo.Team = NewTeam;
        aPlayer.PlayerReplicationInfo.TeamName = Teams[NewTeam].TeamName;
        return NewTeam;
    }

    if (aPlayer.PlayerReplicationInfo.TeamName != "" )
        Teams[aPlayer.PlayerReplicationInfo.Team].Size--;

    AddToTeam(NewTeam, aPlayer);
    return NewTeam;
}

function Logout(pawn Exiting)
{
    Super.Logout(Exiting);
    if ( Exiting.IsA('Spectator') )
        return;
    Teams[Exiting.PlayerReplicationInfo.Team].Size--;
}

function NavigationPoint FindPlayerStart( Pawn Player, optional byte InTeam, optional string incomingName )
{
    local PlayerStart Dest, Candidate[16], Best;
    local float Score[16], BestScore, NextDist;
    local pawn OtherPlayer;
    local int i, num;
    local Teleporter Tel;
    local NavigationPoint N;
    local byte Team;

    if ( (Player != None) && (Player.PlayerReplicationInfo != None) )
        Team = Player.PlayerReplicationInfo.Team;
    else
        Team = InTeam;

    if( incomingName!="" )
        foreach AllActors( class 'Teleporter', Tel )
            if( string(Tel.Tag)~=incomingName )
                return Tel;

    num = 0;

    for ( N=Level.NavigationPointList; N!=None; N=N.nextNavigationPoint )
        if ( N.IsA('PlayerStart')
            && (!bSpawnInTeamArea || (Team == PlayerStart(N).TeamNumber)) )
        {
            if (num<16)
                Candidate[num] = PlayerStart(N);
            else if (Rand(num) < 16)
                Candidate[Rand(16)] = PlayerStart(N);
            num++;
        }

    if (num == 0 )
    {
        foreach AllActors( class'PlayerStart', Dest )
        {
            if (num<16)
                Candidate[num] = Dest;
            else if (Rand(num) < 16)
                Candidate[Rand(16)] = Dest;
            num++;
        }
    }
    if (num>16)
        num = 16;
    else if (num == 0)
        return None;

    for (i=0;i<num;i++)
    {

            Score[i] = 4000 * FRand();
    }

    for ( OtherPlayer=Level.PawnList; OtherPlayer!=None; OtherPlayer=OtherPlayer.NextPawn)
        if ( OtherPlayer.bIsPlayer && (OtherPlayer.Health > 0) && !OtherPlayer.IsA('Spectator') )
            for (i=0;i<num;i++)
                if ( OtherPlayer.Region.Zone == Candidate[i].Region.Zone )
                {

                    NextDist = VSize(OtherPlayer.Location - Candidate[i].Location);

                    if (NextDist < (CollisionRadius + CollisionHeight))
                        Score[i] -= 1000000.0;
                    else if ( (NextDist < 1400) && (Team != OtherPlayer.PlayerReplicationInfo.Team) && OtherPlayer.LineOfSightTo(Candidate[i]) )
                        Score[i] -= 10000.0;

                }

    BestScore = Score[0];
    Best = Candidate[0];
    for (i=1;i<num;i++)
    {
        if (Score[i] > BestScore)
        {
            BestScore = Score[i];
            Best = Candidate[i];
        }
    }

    return Best;
}

function bool AddBot()
{
    local NavigationPoint StartSpot, OldStartSpot;
    local Bots NewBot;
    local int BotN, DesiredTeam, i, MinSize;

    BotN = BotConfig.ChooseBotInfo();

    StartSpot = FindPlayerStart(None, 255);
    if( StartSpot == None )
    {
        log("Could not find starting spot for Bot");
        return false;
    }

    NewBot = Spawn(BotConfig.GetBotClass(BotN),,,StartSpot.Location,StartSpot.Rotation);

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

        MinSize = Teams[0].Size;
        DesiredTeam = 0;
        for ( i=1; i<MaxTeams; i++ )
            if ( Teams[i].Size < MinSize )
            {
                MinSize = Teams[i].Size;
                DesiredTeam = i;
            }

    NewBot.PlayerReplicationInfo.Team = 255;

    if ( (DesiredTeam == 255) || !ChangeTeam(NewBot, DesiredTeam) )
    {
        ChangeTeam(NewBot, NextBotTeam);
        NextBotTeam++;
        if ( NextBotTeam >= MaxTeams )
            NextBotTeam = 0;
    }

    if ( bSpawnInTeamArea )
    {
        OldStartSpot = StartSpot;
        StartSpot = FindPlayerStart(newBot, 255);
        if ( StartSpot != None )
        {
            NewBot.SetLocation(StartSpot.Location);
            NewBot.SetRotation(StartSpot.Rotation);
            NewBot.ViewRotation = StartSpot.Rotation;
            NewBot.ClientSetRotation(NewBot.Rotation);
            StartSpot.PlayTeleportEffect( NewBot, true );
        }
        else
            StartSpot = OldStartSpot;
    }

    return true;
}

function ReduceDamage(out int BluntDamage, out int SeverDamage, name DamageType, pawn injured, pawn instigatedBy)
{
    Super.ReduceDamage(BluntDamage, SeverDamage, DamageType, injured, instigatedBy);

    if ( instigatedBy == None)
        return;

    if ( (instigatedBy != injured) && injured.bIsPlayer && instigatedBy.bIsPlayer &&
        (injured.PlayerReplicationInfo.Team ~= instigatedBy.PlayerReplicationInfo.Team) )
    {
        BluntDamage *= FriendlyFireScale;
        SeverDamage *= FriendlyFireScale;
    }
}

function Killed(pawn killer, pawn Other, name damageType)
{
    Super.Killed(killer, Other, damageType);

    if( (killer == Other) || (killer == None) )
        Teams[Other.PlayerReplicationInfo.Team].Score -= 1.0;
    else
    {
        Teams[killer.PlayerReplicationInfo.Team].Score += 1.0;

        if ( (GoalTeamScore > 0) && (Teams[killer.PlayerReplicationInfo.Team].Score >= GoalTeamScore) )
            EndGame("teamscorelimit");
    }
}

function bool ChangeTeam(Pawn Other, int NewTeam)
{
    local int i, s;
    local pawn APlayer;
    local teaminfo SmallestTeam;
    local string SkinName, FaceName;

    for( i=0; i<MaxTeams; i++ )
    {

            if ( (Teams[i].Size < MaxTeamSize)
                    && ((SmallestTeam == None) || (SmallestTeam.Size > Teams[i].Size)) )
            {
                s = i;
                SmallestTeam = Teams[i];
            }

    }
    if ((NewTeam == 255))
        NewTeam = s;

    if ( Other.IsA('Spectator'))
    {
        Other.PlayerReplicationInfo.Team = NewTeam;
        Other.PlayerReplicationInfo.TeamName = Teams[NewTeam].TeamName;
        return true;
    }
    if ( Other.PlayerReplicationInfo.Team != 255 )
    {
        if ( bNoTeamChanges )
            return false;
        Teams[Other.PlayerReplicationInfo.Team].Size--;
    }

    for( i=0; i<MaxTeams; i++ )
    {
        if( i == NewTeam )
        {
            if (Teams[i].Size < MaxTeamSize)
            {
                AddToTeam(i, Other);
                return true;
            }
            else
                break;
        }
    }

    if ( (SmallestTeam != None) && (SmallestTeam.Size < MaxTeamSize) )
    {
        AddToTeam(s, Other);
        return true;
    }

    return false;
}

function AddToTeam( int num, Pawn Other )
{
    local teaminfo aTeam;
    local Pawn P;
    local bool bSuccess;
    local string SkinName, FaceName;

    aTeam = Teams[num];

    aTeam.Size++;
    Other.PlayerReplicationInfo.Team = num;
    Other.PlayerReplicationInfo.TeamName = aTeam.TeamName;
    bSuccess = false;
    if ( Other.IsA('PlayerPawn') )
        Other.PlayerReplicationInfo.TeamID = 0;
    else
        Other.PlayerReplicationInfo.TeamID = 1;

    while ( !bSuccess )
    {
        bSuccess = true;
        for ( P=Level.PawnList; P!=None; P=P.nextPawn )
                        if ( P.bIsPlayer && (P != Other)
                            && (P.PlayerReplicationInfo.Team == Other.PlayerReplicationInfo.Team)
                            && (P.PlayerReplicationInfo.TeamId == Other.PlayerReplicationInfo.TeamId) )
                bSuccess = false;
        if ( !bSuccess )
            Other.PlayerReplicationInfo.TeamID++;
    }

    BroadcastMessage(Other.PlayerReplicationInfo.PlayerName$NewTeamMessage$aTeam.TeamName, false);

    Other.DesiredColorAdjust = GetTeamVectorColor(num);
}

function vector GetTeamVectorColor(int num)
{
    local float brightness;
    brightness = 102;
    switch(num)
    {
        case 0:
            return vect(1,0,0)*brightness;
        case 1:
            return vect(0,0,1)*brightness;
        case 2:
            return vect(0,1,0)*brightness;
        case 3:
            return vect(1,1,0)*brightness;
    }
    return vect(0,0,0);
}

function bool CanSpectate( pawn Viewer, actor ViewTarget )
{
    return ( (Spectator(Viewer) != None)
            || ((Pawn(ViewTarget) != None) && (Pawn(ViewTarget).PlayerReplicationInfo.Team == Viewer.PlayerReplicationInfo.Team)) );
}

defaultproperties
{
    MaxTeams=2
    MaxTeamSize=16
    NewTeamMessage=" is now on "
    TEAM_Blue=1
    TEAM_Green=2
    TEAM_Gold=3
    TeamColor(0)="Red"
    TeamColor(1)="Blue"
    TeamColor(2)="Green"
    TeamColor(3)="Gold"
    VColorRed=(X=255.000000)
    VColorGold=(X=255.000000)
    VColorWhite=(X=255.000000)
    bCanChangeSkin=False
    bTeamGame=True
    ScoreBoardType=Class'RuneI.RuneScoreboardTeam'
    BeaconName="Team"
    GameName="RB Team-Game"
}
