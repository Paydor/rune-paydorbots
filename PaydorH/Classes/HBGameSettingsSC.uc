class HBGameSettingsSC extends UWindowScrollingDialogClient;

function Created()
{
    ClientClass = class'HBGameSettingsCW';
    FixedAreaClass = None;
    Super.Created();
}

defaultproperties
{
}
