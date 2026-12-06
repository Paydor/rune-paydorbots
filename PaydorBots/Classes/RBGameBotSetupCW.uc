class RBGameBotSetupCW extends RBGameBotSetupBase;

var BotInfo BotInfo;

function LoadBots()
{
    local class<BotInfo> C;
    local int i;
    local int NumBots;

    C = class<BotInfo>(DynamicLoadObject("PaydorBots.BotInfo", class'Class'));
    BotInfo = GetEntryLevel().Spawn(C);

    for(i=0;i<32;i++)
        BotCombo.AddItem(BotWord@string(i+1), String(i));
}

function FavouriteWeaponChanged()
{
    local string NewWeapon;

    if (Initialized)
    {
        NewWeapon = FavoriteWeaponCombo.GetValue2();
        if(NewWeapon == "None")
            BotInfo.FavoriteWeapon[ConfigureBot] = "";
        else
            BotInfo.FavoriteWeapon[ConfigureBot] = NewWeapon;
    }
}

function ResetBots()
{
    local Class<BotInfo> C;

    C = BotInfo.Class;
    BotInfo.Destroy();

    C.ResetConfig();
    BotInfo = GetEntryLevel().Spawn(C);

    Initialized = False;
    ConfigureBot = 0;
    BotCombo.SetSelectedIndex(0);
    LoadCurrent();
    UseSelected();
    Initialized = True;
}

function LoadClasses()
{
    local int i;
    local int SortWeight;

    for(i=0;i<BotInfo.NumClasses;i++)
        ClassCombo.AddItem(BotInfo.AvailableDescriptions[i], BotInfo.AvailableClasses[i], SortWeight);
}

function Close(optional bool bByParent)
{
    Super.Close(bByParent);
    BotInfo.SaveConfig();
    BotInfo.Destroy();
    BotInfo = None;
    Root.Console.CloseUWindow();
}

function LoadCurrent()
{
    local int i;

    NameEdit.SetValue(BotInfo.GetBotName(ConfigureBot));
    i = TeamCombo.FindItemIndex2(string(BotInfo.BotTeams[ConfigureBot]));
    if(i == -1)
        i = 255;
    TeamCombo.SetSelectedIndex(i);
    ClassCombo.SetSelectedIndex(Max(ClassCombo.FindItemIndex2(BotInfo.GetBotClassName(ConfigureBot), True), 0));
    SkinCombo.SetSelectedIndex(Max(SkinCombo.FindItemIndex2(BotInfo.GetBotSkin(ConfigureBot), True), 0));
    FavoriteWeaponCombo.SetSelectedIndex(Max(FavoriteWeaponCombo.FindItemIndex2(BotInfo.FavoriteWeapon[ConfigureBot], True), 0));
}

function NameChanged()
{
    if (Initialized)
    {
        BotInfo.SetBotName(NameEdit.GetValue(), ConfigureBot);
    }
}

function UseSelected()
{
    local int NewTeam;

    if (Initialized)
    {

        BotInfo.SetBotClass(ClassCombo.GetValue2(), ConfigureBot);
        BotInfo.SetBotSkin(SkinCombo.GetValue2(), ConfigureBot);
        BotInfo.SetBotTeam(Int(TeamCombo.GetValue2()), ConfigureBot);
    }

    MeshWindow.SetClass(NewPlayerClass);
    MeshWindow.SetTeam(NewTeam);

    NewPlayerClass.static.SetSkinActor(MeshWindow.PlayerMesh, int(SkinCombo.GetValue2()));

}

function SaveConfigs()
{
    Super.SaveConfigs();
    if(BotInfo != None)
        BotInfo.SaveConfig();
}

defaultproperties
{
}
