class PaydorDeathMatch extends RB_DeathMatch;

function PostBeginPlay()
{
    Super.PostBeginPlay();
    RemainingBots = 0;
    class'PaydorBotControl'.static.Start(Self);
}

function bool NeedPlayers()
{
    return false;
}

function bool ForceAddBot()
{
    return class'PaydorBotControl'.static.ForceAdd(Self);
}

function bool TooManyBots()
{
    // The portal reconciles the bot quota independently of deaths.
    return false;
}

defaultproperties
{
    BotConfigType=class'PaydorBotInfo'
    GameName="PaydorBots Deathmatch"
}
