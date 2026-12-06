class RBGameBotSetupBase extends RuneMenuPlayerSetupClient;

var int ConfigureBot;

var UWindowComboControl BotCombo;
var localized string BotText;
var localized string BotHelp;
var localized string BotWord;

var UWindowComboControl FavoriteWeaponCombo;
var localized string FavoriteWeaponText;
var localized string FavoriteWeaponHelp;
var localized string NoFavoriteWeapon;

var UWindowSmallButton DefaultsButton;
var localized string DefaultsText;
var localized string DefaultsHelp;

var UWindowSmallButton CloseButton;

function Created()
{
    local int ControlWidth, ControlLeft, ControlRight;
    local int CenterWidth, CenterPos;
    local int i;

    ControlWidth = WinWidth/3;
    ControlLeft = (WinWidth/2 - ControlWidth)/2;
    ControlRight = WinWidth/2 + ControlLeft;

    CenterWidth = (WinWidth/4)*3;
    CenterPos = (WinWidth - CenterWidth)/2;

    DefaultsButton = UWindowSmallButton(CreateControl(class'UWindowSmallButton', 30, 10, 48, 16));
    DefaultsButton.SetText(DefaultsText);
    DefaultsButton.SetFont(F_Normal);
    DefaultsButton.SetHelpText(DefaultsHelp);

    BotCombo = UWindowComboControl(CreateControl(class'UWindowComboControl', CenterPos, ControlOffset, CenterWidth, 1));
    BotCombo.SetButtons(True);
    BotCombo.SetText(BotText);
    BotCombo.SetHelpText(BotHelp);
    BotCombo.SetFont(F_Normal);
    BotCombo.SetEditable(False);
    LoadBots();
    BotCombo.SetSelectedIndex(0);
    ConfigureBot = 0;
    ControlOffset += 25;

    Super.Created();

    ControlOffset += 25;
    FavoriteWeaponCombo = UWindowComboControl(CreateControl(class'UWindowComboControl', CenterPos, ControlOffset, CenterWidth, 1));
    FavoriteWeaponCombo.SetText(FavoriteWeaponText);
    FavoriteWeaponCombo.SetHelpText(FavoriteWeaponHelp);
    FavoriteWeaponCombo.SetFont(F_Normal);
    FavoriteWeaponCombo.SetEditable(False);
    LoadWeapons();
}

function LoadWeapons()
{
    local int NumWeaponClasses;
    local string NextWeapon, NextDesc;
    local string WeaponBaseClass;

    WeaponBaseClass = "Weapon";

    FavoriteWeaponCombo.AddItem(NoFavoriteWeapon, "None");

    GetPlayerOwner().GetNextIntDesc(WeaponBaseClass, 0, NextWeapon, NextDesc);
    while( (NextWeapon != "") && (NumWeaponClasses < 64) )
    {
        FavoriteWeaponCombo.AddItem(NextDesc, NextWeapon);
        NumWeaponClasses++;
        GetPlayerOwner().GetNextIntDesc(WeaponBaseClass, NumWeaponClasses, NextWeapon, NextDesc);
    }
    FavoriteWeaponCombo.Sort();
}

function LoadBots()
{
}

function ResetBots()
{
}

function BeforePaint(Canvas C, float X, float Y)
{
    local int ControlWidth, ControlLeft, ControlRight;
    local int CenterWidth, CenterPos;
    local float W;

    W = Min(WinWidth, 220);

    ControlWidth = W/3;
    ControlLeft = (W/2 - ControlWidth)/2;
    ControlRight = W/2 + ControlLeft;

    CenterWidth = (W/7)*6;
    CenterPos = (W - CenterWidth)/2;

    DefaultsButton.AutoWidth(C);
    DefaultsButton.WinLeft = CenterPos + CenterWidth - DefaultsButton.WinWidth;

    Super.BeforePaint(C, X, Y);

    BotCombo.SetSize(CenterWidth, 1);
    BotCombo.WinLeft = CenterPos;
    BotCombo.EditBoxWidth = 105;

    FavoriteWeaponCombo.SetSize(CenterWidth, 1);
    FavoriteWeaponCombo.WinLeft = CenterPos;
    FavoriteWeaponCombo.EditBoxWidth = 105;
}

function Notify(UWindowDialogControl C, byte E)
{
    Super.Notify(C, E);

    switch(E)
    {
    case DE_Click:
        switch(C)
        {
            case DefaultsButton:
                ResetBots();
                break;
            case CloseButton:
                Close();
                break;
        }
        break;
    case DE_Change:
        switch(C)
        {
            case FavoriteWeaponCombo:
                FavouriteWeaponChanged();
                break;
            case BotCombo:
                BotChanged();
                break;
        }
        break;
    }
}

function FavouriteWeaponChanged()
{
}

function BotChanged()
{
    if (Initialized)
    {
        Initialized = False;
        ConfigureBot = BotCombo.GetSelectedIndex();
        LoadCurrent();
        UseSelected();
        Initialized = True;
    }
}

defaultproperties
{
    BotText="Bot:"
    BotHelp="Select the bot you wish to configure."
    BotWord="Bot"
    FavoriteWeaponText="Starting Weapon:"
    FavoriteWeaponHelp="Select this bot's starting weapon."
    NoFavoriteWeapon="(hand axe)"
    DefaultsText="Reset"
    DefaultsHelp="Reset all bot configurations to their default settings."
    ControlOffset=35
    PlayerBaseClass="PaydorBots.Bots"
    NameHelp="Set this bot's name."
    TeamText="Color:"
    TeamHelp="Select the team color for this bot."
    ClassHelp="Select this bot's class."
    SkinHelp="Choose a skin for this bot."
}
