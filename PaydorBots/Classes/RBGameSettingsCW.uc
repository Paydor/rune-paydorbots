class RBGameSettingsCW extends RuneMenuSettingsBase;

var Class<BotInfo> BotConfig;

var UWindowComboControl BaseCombo;
var localized string BaseText;
var localized string BaseHelp;

var RuneMenuLabelControl TauntLabel;
var RuneMenuLabelControl BotLabel;

var localized string Skills[8];
var localized string SkillTaunts[8];

var UWindowEditControl NumBotsEdit;
var localized string NumBotsText;
var localized string NumBotsHelp;

var UWindowCheckbox AutoAdjustCheck;
var localized string AutoAdjustText;
var localized string AutoAdjustHelp;

var UWindowCheckbox RandomCheck;
var localized string RandomText;
var localized string RandomHelp;

var UWindowSmallButton ConfigBots;
var localized string ConfigBotsText;
var localized string ConfigBotsHelp;

var localized string AtLeastOneBotTitle;
var localized string AtLeastOneBotText;

var UWindowSmallButton StartButton;

function Created()
{
    local int i;
    local int ControlWidth, ControlLeft, ControlRight;
    local int CenterWidth, CenterPos, ButtonWidth, ButtonLeft;

    Super.Created();

    ControlWidth = WinWidth/2.5;
    ControlLeft = (WinWidth/2 - ControlWidth)/2;
    ControlRight = WinWidth/2 + ControlLeft;

    CenterWidth = (WinWidth/4)*3;
    CenterPos = (WinWidth - CenterWidth)/2;

    ButtonWidth = WinWidth - 140;
    ButtonLeft = WinWidth - ButtonWidth - 40;

    ControlOffset += 25;

    BotLabel = RuneMenuLabelControl(CreateWindow(class'RuneMenuLabelControl', CenterPos, ControlOffset, CenterWidth, 1));
    BotLabel.SetText("Bot Settings");
    BotLabel.SetFont(F_Normal);
    BotLabel.Align = TA_Center;
    ControlOffset += 25;

    BaseCombo = UWindowComboControl(CreateControl(class'UWindowComboControl', CenterPos, ControlOffset, CenterWidth, 1));
    BaseCombo.SetText(BaseText);
    BaseCombo.SetHelpText(BaseHelp);
    BaseCombo.SetFont(F_Normal);
    BaseCombo.SetEditable(False);
    for (i=0; i<8; i++)
    {
        if (Skills[i] != "")
            BaseCombo.AddItem(Skills[i]);
    }
    ControlOffset += 25;

    TauntLabel = RuneMenuLabelControl(CreateWindow(class'RuneMenuLabelControl', CenterPos, ControlOffset, CenterWidth, 1));
    TauntLabel.Align = TA_Center;
    ControlOffset += 25;

    NumBotsEdit = UWindowEditControl(CreateControl(class'UWindowEditControl', ControlLeft, ControlOffset, ControlWidth, 1));
    NumBotsEdit.SetText(NumBotsText);
    NumBotsEdit.SetHelpText(NumBotsHelp);
    NumBotsEdit.SetFont(F_Normal);
    NumBotsEdit.SetNumericOnly(True);
    NumBotsEdit.SetMaxLength(2);
    NumBotsEdit.Align = TA_Right;

    ConfigBots = UWindowSmallButton(CreateControl(class'UWindowSmallButton', ControlRight, ControlOffset, 48, 16));
    ConfigBots.SetText(ConfigBotsText);
    ConfigBots.SetFont(F_Normal);
    ConfigBots.SetHelpText(ConfigBotsHelp);
    ControlOffset += 25;

    RandomCheck = UWindowCheckbox(CreateControl(class'UWindowCheckbox', ControlRight, ControlOffset, ControlWidth, 1));
    RandomCheck.SetText(RandomText);
    RandomCheck.SetHelpText(RandomHelp);
    RandomCheck.SetFont(F_Normal);
    RandomCheck.Align = TA_Right;
    ControlOffset += 50;

    StartButton = UWindowSmallButton(CreateControl(class'UWindowSmallButton', ControlRight, ControlOffset, 48, 16));
    StartButton.SetText("Start Practice Session");
    StartButton.SetFont(F_Normal);
    StartButton.SetHelpText("Start a practice session");
    ControlOffset += 25;
}

function BeforePaint(Canvas C, float X, float Y)
{
    local int ControlWidth, ControlLeft, ControlRight;
    local int CenterWidth, CenterPos, ButtonWidth, ButtonLeft;

    Super.BeforePaint(C, X, Y);

    ControlWidth = WinWidth/2.5;
    ControlLeft = (WinWidth/2 - ControlWidth)/2;
    ControlRight = WinWidth/2 + ControlLeft;

    CenterWidth = (WinWidth/4)*3;
    CenterPos = (WinWidth - CenterWidth)/2;

    BotLabel.SetSize(CenterWidth, 1);
    BotLabel.WinLeft = CenterPos;

    BaseCombo.SetSize(CenterWidth, 1);
    BaseCombo.WinLeft = CenterPos;
    BaseCombo.EditBoxWidth = 120;

    TauntLabel.SetSize(CenterWidth, 1);
    TauntLabel.WinLeft = CenterPos;

    NumBotsEdit.SetSize(ControlWidth + 10, 1);
    NumBotsEdit.WinLeft = ControlLeft - 5;
    NumBotsEdit.EditBoxWidth = 20;

    ConfigBots.AutoWidth(C);
    ConfigBots.WinLeft = ControlRight - 5;

    RandomCheck.SetSize(ControlWidth + 10, 1);
    RandomCheck.WinLeft = ControlRight - 5;

    StartButton.AutoWidth(C);
    StartButton.WinLeft = ControlRight - 5;
}

function Notify(UWindowDialogControl C, byte E)
{
    if (!Initialized)
        return;

    Super.Notify(C, E);

    switch(E)
    {
    case DE_Change:
        switch(C)
        {
        case BaseCombo:
            BaseChanged();
            break;
        case NumBotsEdit:
            NumBotsChanged();
            break;
        case AutoAdjustCheck:
            AutoAdjustChecked();
            break;
        case RandomCheck:
            RandomChecked();
            break;
        }
    case DE_Click:
        switch(C)
        {
        case ConfigBots:
            ConfigureIndivBots();
            break;
        case StartButton:
            StartPressed();
            break;
        }
    }
}

function LoadCurrentValues()
{
    local int S;

    BotConfig = Class<RB_DeathMatch>(ServerParent.GameClass).Default.BotConfigType;

    if ( Class<RB_DeathMatch>(ServerParent.GameClass).Default.bMegaSpeed )
        StyleCombo.SetSelectedIndex(2);
    else if ( Class<RB_DeathMatch>(ServerParent.GameClass).Default.bHardcoreMode )
        StyleCombo.SetSelectedIndex(1);
    else
        StyleCombo.SetSelectedIndex(0);

    S = Class<RB_DeathMatch>(ServerParent.GameClass).Default.GameSpeed * 100.0;
    SpeedSlider.SetValue(S);
    SpeedSlider.SetText(SpeedText$" ["$S$"%]:");

    TauntLabel.SetText(SkillTaunts[BotConfig.Default.Difficulty]);
    BaseCombo.SetSelectedIndex(BotConfig.Default.Difficulty);
    if (AutoAdjustCheck != None)
        AutoAdjustCheck.bChecked = BotConfig.Default.bAdjustSkill;
    RandomCheck.bChecked = BotConfig.Default.bRandomOrder;
    NumBotsEdit.SetValue(string(Class<RB_DeathMatch>(ServerParent.GameClass).Default.MinPlayers));

}

function StartPressed()
{
    local string URL, Checksum;
    local GameInfo NewGame;

    Root.Console.CloseUWindow();

    ServerParent.GameClass.Static.ResetGame();

    URL = ServerParent.Map $ "?Game="$ServerParent.GameType$"?Mutator="$ServerParent.MutatorList;

    GetPlayerOwner().ClientTravel(URL, TRAVEL_Absolute, false);
}

function BaseChanged()
{
    TauntLabel.SetText(SkillTaunts[BaseCombo.GetSelectedIndex()]);
    BotConfig.Default.Difficulty = BaseCombo.GetSelectedIndex();
}

function NumBotsChanged()
{
    if (int(NumBotsEdit.GetValue()) > 15)
        NumBotsEdit.SetValue("15");
    Class<RB_DeathMatch>(ServerParent.GameClass).Default.MinPlayers = int(NumBotsEdit.GetValue());
}

function StyleChanged()
{
    switch (StyleCombo.GetSelectedIndex())
    {
        case 0:
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bMegaSpeed = false;
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bHardCoreMode = false;
            break;
        case 1:
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bMegaSpeed = false;
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bHardCoreMode = true;
            break;
        case 2:
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bMegaSpeed = true;
            Class<RB_DeathMatch>(ServerParent.GameClass).Default.bHardCoreMode = true;
            break;
    }
}

function SpeedChanged()
{
    local int S;

    S = SpeedSlider.GetValue();
    SpeedSlider.SetText(SpeedText$" ["$S$"%]:");
    Class<RB_DeathMatch>(ServerParent.GameClass).Default.GameSpeed = float(S) / 100.0;
}

function AutoAdjustChecked()
{
    BotConfig.Default.bAdjustSkill = AutoAdjustCheck.bChecked;
}

function RandomChecked()
{
    BotConfig.Default.bRandomOrder = RandomCheck.bChecked;
}

function ConfigureIndivBots()
{
    if(Class<RB_DeathMatch>(ServerParent.GameClass).Default.MinPlayers == 0)
        MessageBox(AtLeastOneBotTitle, AtLeastOneBotText, MB_OK, MR_OK, MR_OK);
    else
        Root.CreateWindow(class'RBGamePlayerSC', 200, 100, 440, 360);
}

function SaveConfigs()
{
    Super.SaveConfigs();
    BotConfig.static.StaticSaveConfig();
    Class<RB_DeathMatch>(ServerParent.GameClass).static.StaticSaveConfig();
}

defaultproperties
{
    BaseText="Base Skill:"
    BaseHelp="This is the base skill level of the bots."
    Skills(0)="Novice"
    Skills(1)="Average"
    Skills(2)="Skilled"
    Skills(3)="Masterful"
    SkillTaunts(0)="They won't hurt you...much."
    SkillTaunts(1)="Don't get cocky."
    SkillTaunts(2)="You think you're tough?"
    SkillTaunts(3)="You're already dead."
    NumBotsText="Minimum Players"
    NumBotsHelp="This is the number of bots that you will play against."
    AutoAdjustText="Auto Adjust Skill"
    AutoAdjustHelp="If checked, bots will increase or decrease their skill to match your skill level."
    RandomText="Random Order"
    RandomHelp="If checked, bots will chosen at random from the list of bot configurations."
    ConfigBotsText="Configure"
    ConfigBotsHelp="Configure the names, appearance and other attributes of individual bots."
    AtLeastOneBotTitle="Configure Bots"
    AtLeastOneBotText="You must choose at least one bot in order to use the configure bots screen."
}
