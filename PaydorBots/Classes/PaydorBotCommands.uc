class PaydorBotCommands extends Mutator;

var PaydorBotControl Control;

function Mutate(string Command, PlayerPawn Sender)
{
    if (!(Left(Command, 11) ~= "paydorbots "))
    {
        Super.Mutate(Command, Sender);
        return;
    }
    if (Sender == None || Control == None)
        return;
    if (Level.NetMode != NM_Standalone && !Sender.bAdmin)
    {
        Sender.ClientMessage("PaydorBots: log in as a server administrator first.");
        return;
    }
    Sender.ClientMessage(Control.HandleCommand(Mid(Command, 11)));
}

defaultproperties
{
    RemoteRole=ROLE_None
}
