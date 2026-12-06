class BotInfo extends Info
    config(PaydorBots);

var() config bool   bAdjustSkill;
var() config bool   bRandomOrder;
var   config byte   Difficulty;

var() config string BotNames[32];
var() config int BotTeams[32];
var() config float BotSkills[32];

var() config string FavoriteWeapon[32];
var   byte ConfigUsed[32];
var() config string BotClasses[32];
var() config string BotSkins[32];
var string AvailableClasses[128], AvailableDescriptions[128], NextBotClass;
var int NumClasses;
var string DesiredName;

function PreBeginPlay()
{

}

function PostBeginPlay()
{
    local string NextBotClass, NextBotDesc;
    local int i;

    Super.PostBeginPlay();

    GetNextIntDesc("Bots", 0, NextBotClass, NextBotDesc);
    while ( (NextBotClass != "") && (NumClasses < 128) )
    {
        AvailableClasses[NumClasses] = NextBotClass;
        AvailableDescriptions[NumClasses] = NextBotDesc;
        NumClasses++;
        GetNextIntDesc("Bots", NumClasses, NextBotClass, NextBotDesc);
    }
}

function String GetAvailableClasses(int n)
{
    return AvailableClasses[n];
}

function int ChooseBotInfo()
{
    local int n, start;

    if ( DesiredName != "" )
    {
        for ( n=0; n<32; n++ )
            if ( BotNames[n] ~= DesiredName )
            {
                DesiredName = "";
                return n;
            }
        DesiredName = "";
    }

    if ( bRandomOrder )
        n = Rand(32);
    else
        n = 0;

    start = n;
    while ( (n < 32) && (ConfigUsed[n] == 1) )
        n++;

    if ( (n == 32) && bRandomOrder )
    {
        n = 0;
        while ( (n < start) && (ConfigUsed[n] == 1) )
            n++;
    }

    if ( n > 31 )
        n = 31;

    return n;
}

function class<bots> GetBotClass(int n)
{
    return class<bots>( DynamicLoadObject(GetBotClassName(n), class'Class') );
}

function Individualize(bots NewBot, int n, int NumBots)
{
    local texture NewSkin;

    if ( (n >= 0) && (n < 32) && (BotSkins[n] != "") && (BotSkins[n] != "None") )
    {
        NewSkin = texture(DynamicLoadObject(BotSkins[n], class'Texture'));
        if ( NewSkin != None )
            NewBot.Skin = NewSkin;
    }

    if ( (BotNames[n] == "") || (ConfigUsed[n] == 1) )
        BotNames[n] = "Bot";

    Level.Game.ChangeName( NewBot, BotNames[n], false );
    if ( BotNames[n] != NewBot.PlayerReplicationInfo.PlayerName )
        Level.Game.ChangeName( NewBot, ("Bot"$NumBots), false);

    ConfigUsed[n] = 1;

    NewBot.Skill = FClamp(NewBot.Skill + BotSkills[n], 0, 3);
    if ( (FavoriteWeapon[n] != "") && (FavoriteWeapon[n] != "None") )
        NewBot.StartStowWeapon = class<Weapon>(DynamicLoadObject(FavoriteWeapon[n],class'Class'));

}

function SetBotClass(String ClassName, int n)
{
    BotClasses[n] = ClassName;
}

function SetBotName( coerce string NewName, int n )
{
    BotNames[n] = NewName;
}

function String GetBotName(int n)
{
    return BotNames[n];
}

function int GetBotTeam(int num)
{
    return BotTeams[Num];
}

function SetBotTeam(int NewTeam, int n)
{
    BotTeams[n] = NewTeam;
}

function int GetBotIndex( coerce string BotName )
{
    local int i;
    local bool found;

    found = false;
    for (i=0; i<ArrayCount(BotNames)-1; i++)
        if (BotNames[i] == BotName)
        {
            found = true;
            break;
        }

    if (!found)
        i = -1;

    return i;
}

function string GetBotSkin( int num )
{
    return BotSkins[Num];
}

function SetBotSkin( coerce string NewSkin, int n )
{
    BotSkins[n] = NewSkin;
}

function String GetBotClassName(int n)
{
    if ( (n < 0) || (n > 31) )
        return AvailableClasses[Rand(NumClasses)];

    if ( BotClasses[n] == "" )
        BotClasses[n] = AvailableClasses[Rand(NumClasses)];

    return BotClasses[n];
}

defaultproperties
{
    Difficulty=2
    BotNames(0)="NiGhTmArE"
    BotNames(1)="Laurie"
    BotNames(2)="Thor"
    BotNames(3)="Kazi_Wren"
    BotNames(4)="Zodiak"
    BotNames(5)="Hallower"
    BotNames(6)="MstrEditor"
    BotNames(7)="Za'arok"
    BotNames(8)="Elite_Ravager"
    BotNames(9)="TacoBell"
    BotNames(10)="RichardSimmons"
    BotNames(11)="Testicules"
    BotNames(12)="SuperBestia"
    BotNames(13)="Krusade"
    BotNames(14)="SorenBjerg"
    BotNames(15)="FrankStallone"
    BotNames(16)="BOSA-BOT"
    BotNames(17)="YellowBeard"
    BotNames(18)="Runa"
    BotNames(19)="PingKing"
    BotNames(20)="MoorKhan"
    BotNames(21)="MeanBone"
    BotNames(22)="GreyMouser"
    BotNames(23)="CrimSon_ReD"
    BotNames(24)="Warlord_666"
    BotNames(25)="eagleAR"
    BotNames(26)="ExprtRaider"
    BotNames(27)="BioHazard"
    BotNames(28)="3133t_"
    BotNames(29)="Lar"
    BotNames(30)="Guru"
    BotNames(31)="Silent_Death"
    BotTeams(0)=1
    BotTeams(2)=1
    BotTeams(4)=1
    BotTeams(6)=1
    BotTeams(8)=1
    BotTeams(10)=1
    BotTeams(12)=1
    BotTeams(14)=1
    BotTeams(16)=1
    BotTeams(18)=1
    BotTeams(20)=1
    BotTeams(22)=1
    BotTeams(24)=1
    BotTeams(26)=1
    BotTeams(28)=1
    BotTeams(30)=1
    FavoriteWeapon(0)="RuneI.VikingBroadSword"
    FavoriteWeapon(1)="RuneI.VikingAxe"
    FavoriteWeapon(2)="RuneI.RustyMace"
    FavoriteWeapon(3)="RuneI.DwarfWorkSword"
    FavoriteWeapon(4)="RuneI.TrialPitMace"
    FavoriteWeapon(5)="RuneI.GoblinAxe"
    FavoriteWeapon(6)="RuneI.VikingShortSword"
    FavoriteWeapon(7)="RuneI.SigurdAxe"
    FavoriteWeapon(8)="RuneI.DwarfWorkHammer"
    FavoriteWeapon(9)="RuneI.RomanSword"
    FavoriteWeapon(10)="RuneI.DwarfBattleSword"
    FavoriteWeapon(11)="RuneI.VikingAxe"
    FavoriteWeapon(12)="RuneI.RustyMace"
    FavoriteWeapon(13)="RuneI.DwarfWorkSword"
    FavoriteWeapon(14)="RuneI.TrialPitMace"
    FavoriteWeapon(15)="RuneI.DwarfBattleHammer"
    FavoriteWeapon(16)="RuneI.VikingShortSword"
    FavoriteWeapon(17)="RuneI.SigurdAxe"
    FavoriteWeapon(18)="RuneI.DwarfWorkHammer"
    FavoriteWeapon(19)="RuneI.RomanSword"
    FavoriteWeapon(20)="RuneI.VikingBroadSword"
    FavoriteWeapon(21)="RuneI.DwarfBattleAxe"
    FavoriteWeapon(22)="RuneI.RustyMace"
    FavoriteWeapon(23)="RuneI.DwarfWorkSword"
    FavoriteWeapon(24)="RuneI.TrialPitMace"
    FavoriteWeapon(25)="RuneI.GoblinAxe"
    FavoriteWeapon(26)="RuneI.VikingShortSword"
    FavoriteWeapon(27)="RuneI.SigurdAxe"
    FavoriteWeapon(28)="RuneI.DwarfWorkHammer"
    FavoriteWeapon(29)="RuneI.RomanSword"
    FavoriteWeapon(30)="RuneI.VikingBroadSword"
    FavoriteWeapon(31)="RuneI.VikingAxe"
    BotClasses(0)="PaydorBots.BotZombie"
    BotClasses(1)="PaydorBots.BotZombie2"
    BotClasses(2)="PaydorBots.BotValkyrie"
    BotClasses(3)="PaydorBots.BotTownRagnar"
    BotClasses(4)="PaydorBots.BotWolfgar"
    BotClasses(5)="PaydorBots.BotUlf"
    BotClasses(6)="PaydorBots.BotJun"
    BotClasses(7)="PaydorBots.BotRagnarSnow"
    BotClasses(8)="PaydorBots.BotSven"
    BotClasses(9)="PaydorBots.BotSigurd"
    BotClasses(10)="PaydorBots.BotShipWreckRagnar"
    BotClasses(11)="PaydorBots.BotSarkAxe"
    BotClasses(12)="PaydorBots.BotSarkConrack"
    BotClasses(13)="PaydorBots.BotHammer"
    BotClasses(14)="PaydorBots.BotSarkRagnar"
    BotClasses(15)="PaydorBots.BotSarkSpawn"
    BotClasses(16)="PaydorBots.BotSarkSword"
    BotClasses(17)="PaydorBots.BotRagnar"
    BotClasses(18)="PaydorBots.BotAlric"
    BotClasses(19)="PaydorBots.BotJarl"
    BotClasses(20)="PaydorBots.BotWolfgar"
    BotClasses(21)="PaydorBots.BotConrack"
    BotClasses(22)="PaydorBots.BotDarkViking"
    BotClasses(23)="PaydorBots.BotDarkWarrior"
    BotClasses(24)="PaydorBots.BotElder"
    BotClasses(25)="PaydorBots.BotKarl"
    BotClasses(26)="PaydorBots.BotLokiGuard"
    BotClasses(27)="PaydorBots.BotSigurd"
    BotClasses(28)="PaydorBots.BotSven"
    BotClasses(29)="PaydorBots.BotValkyrie"
    BotClasses(30)="PaydorBots.BotBerserker"
    BotClasses(31)="PaydorBots.BotRagnar"
}
