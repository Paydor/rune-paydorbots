class RBGameSettingsSC extends UWindowScrollingDialogClient;

function Created()
{
    ClientClass = class'RBGameSettingsCW';
    FixedAreaClass = None;
    Super.Created();
}

defaultproperties
{
}
