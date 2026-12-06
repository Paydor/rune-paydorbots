class RBGameRulesCW extends RuneMenuRulesBase;

function LoadCurrentValues()
{
    FragEdit.SetValue(string(Class<RB_DeathMatch>(ServerParent.GameClass).Default.FragLimit));

    TimeEdit.SetValue(string(Class<RB_DeathMatch>(ServerParent.GameClass).Default.TimeLimit));

    if(MaxPlayersEdit != None)
        MaxPlayersEdit.SetValue(string(Class<RB_DeathMatch>(ServerParent.GameClass).Default.MaxPlayers));

    if(MaxSpectatorsEdit != None)
        MaxSpectatorsEdit.SetValue(string(Class<RB_DeathMatch>(ServerParent.GameClass).Default.MaxSpectators));

    WeaponsCheck.bChecked = Class<RB_DeathMatch>(ServerParent.GameClass).Default.bCoopWeaponMode;
}

function FragChanged()
{
    Class<RB_DeathMatch>(ServerParent.GameClass).Default.FragLimit = int(FragEdit.GetValue());
}

function TimeChanged()
{
    Class<RB_DeathMatch>(ServerParent.GameClass).Default.TimeLimit = int(TimeEdit.GetValue());
}

function MaxPlayersChanged()
{
    if(int(MaxPlayersEdit.GetValue()) > 16)
        MaxPlayersEdit.SetValue("16");

    if(int(MaxPlayersEdit.GetValue()) < 1)
        MaxPlayersEdit.SetValue("1");

    Class<RB_DeathMatch>(ServerParent.GameClass).Default.MaxPlayers = int(MaxPlayersEdit.GetValue());
}

function MaxSpectatorsChanged()
{
    if(int(MaxSpectatorsEdit.GetValue()) > 16)
        MaxSpectatorsEdit.SetValue("16");

    if(int(MaxSpectatorsEdit.GetValue()) < 0)
        MaxSpectatorsEdit.SetValue("0");

    Class<RB_DeathMatch>(ServerParent.GameClass).Default.MaxSpectators = int(MaxSpectatorsEdit.GetValue());
}

function WeaponsChecked()
{
    Class<RB_DeathMatch>(ServerParent.GameClass).Default.bCoopWeaponMode = WeaponsCheck.bChecked;
}

defaultproperties
{
}
