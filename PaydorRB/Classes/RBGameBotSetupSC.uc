class RBGameBotSetupSC extends UWindowScrollingDialogClient;

function Created()
{
    ClientClass = class'RBGameBotSetupCW';
    FixedAreaClass = None;
    Super.Created();
}

defaultproperties
{
}
