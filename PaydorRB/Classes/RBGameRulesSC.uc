class RBGameRulesSC extends UWindowScrollingDialogClient;

function Created()
{
    ClientClass = class'RBGameRulesCW';
    FixedAreaClass = None;
    Super.Created();
}

defaultproperties
{
}
