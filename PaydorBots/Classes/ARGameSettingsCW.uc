class ARGameSettingsCW extends RBGameSettingsCW;

function LoadCurrentValues()
{
    local int S;

    BotConfig = Class<RB_ArenaGame>(ServerParent.GameClass).Default.BotConfigType;

    if ( Class<RB_ArenaGame>(ServerParent.GameClass).Default.bMegaSpeed )
        StyleCombo.SetSelectedIndex(2);
    else if ( Class<RB_ArenaGame>(ServerParent.GameClass).Default.bHardcoreMode )
        StyleCombo.SetSelectedIndex(1);
    else
        StyleCombo.SetSelectedIndex(0);

    S = Class<RB_ArenaGame>(ServerParent.GameClass).Default.GameSpeed * 100.0;
    SpeedSlider.SetValue(S);
    SpeedSlider.SetText(SpeedText$" ["$S$"%]:");

    TauntLabel.SetText(SkillTaunts[BotConfig.Default.Difficulty]);
    BaseCombo.SetSelectedIndex(BotConfig.Default.Difficulty);
    if (AutoAdjustCheck != None)
        AutoAdjustCheck.bChecked = BotConfig.Default.bAdjustSkill;
    RandomCheck.bChecked = BotConfig.Default.bRandomOrder;
    NumBotsEdit.SetValue(string(Class<RB_ArenaGame>(ServerParent.GameClass).Default.MinPlayers));
}

function NumBotsChanged()
{
    if (int(NumBotsEdit.GetValue()) > 15)
        NumBotsEdit.SetValue("15");
    Class<RB_ArenaGame>(ServerParent.GameClass).Default.MinPlayers = int(NumBotsEdit.GetValue());
}

function StyleChanged()
{
    switch (StyleCombo.GetSelectedIndex())
    {
        case 0:
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bMegaSpeed = false;
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bHardCoreMode = false;
            break;
        case 1:
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bMegaSpeed = false;
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bHardCoreMode = true;
            break;
        case 2:
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bMegaSpeed = true;
            Class<RB_ArenaGame>(ServerParent.GameClass).Default.bHardCoreMode = true;
            break;
    }
}

function SpeedChanged()
{
    local int S;

    S = SpeedSlider.GetValue();
    SpeedSlider.SetText(SpeedText$" ["$S$"%]:");
    Class<RB_ArenaGame>(ServerParent.GameClass).Default.GameSpeed = float(S) / 100.0;
}

function ConfigureIndivBots()
{
    if(Class<RB_ArenaGame>(ServerParent.GameClass).Default.MinPlayers == 0)
        MessageBox(AtLeastOneBotTitle, AtLeastOneBotText, MB_OK, MR_OK, MR_OK);
    else
        Root.CreateWindow(class'RBGamePlayerSC', 200, 100, 440, 360);
}

function SaveConfigs()
{
    Super.SaveConfigs();
    BotConfig.static.StaticSaveConfig();
    Class<RB_ArenaGame>(ServerParent.GameClass).static.StaticSaveConfig();
}

defaultproperties
{
}
