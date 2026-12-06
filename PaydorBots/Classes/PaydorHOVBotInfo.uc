class PaydorHOVBotInfo extends HOVBotInfo;

function class<Bots> GetBotClass(int Slot)
{
    return class'PaydorBotInfo'.static.ResolveClass(Self, Slot);
}
