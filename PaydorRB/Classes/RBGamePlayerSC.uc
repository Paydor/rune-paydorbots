class RBGamePlayerSC extends RuneMenuScrollingDialogClient;

function Created()
{
    ClientClass = class'RBGamePlayerCW';
    FixedAreaClass = None;
    Super.Created();
}

defaultproperties
{
}
