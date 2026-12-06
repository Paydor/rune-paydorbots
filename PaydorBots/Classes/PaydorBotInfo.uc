class PaydorBotInfo extends BotInfo;

static function class<Bots> ResolveClass(BotInfo Profile, int Slot)
{
    local string ClassName, PackageName;
    local int Separator;
    local class<Bots> Model;

    ClassName = Profile.BotClasses[Slot];
    Separator = InStr(ClassName, ".");
    if (Separator > 0)
    {
        PackageName = Caps(Left(ClassName, Separator));
        if (PackageName == "RUNEBOTS" || PackageName == "HOVBOTS" || PackageName == "PAYDORRB" || PackageName == "PAYDORH")
            ClassName = "PaydorBots." $ Mid(ClassName, Separator + 1);
    }
    if (Left(ClassName, Len("PaydorBots.")) ~= "PaydorBots.")
        Model = class<Bots>(DynamicLoadObject(ClassName, class'Class'));
    if (HOVBotInfo(Profile) != None && class<ValhallaBot>(Model) == None)
        return class'BotWren';
    if (Model == None)
        Model = class'BotRagnar';
    return Model;
}

function class<Bots> GetBotClass(int Slot)
{
    return ResolveClass(Self, Slot);
}
