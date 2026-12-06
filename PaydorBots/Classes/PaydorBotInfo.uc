class PaydorBotInfo extends BotInfo;

static function class<Bots> ResolveClass(BotInfo Profile, int Slot)
{
    local string ClassName;
    local class<Bots> Model;

    ClassName = Profile.BotClasses[Slot];
    if (Left(ClassName, 9) ~= "RuneBots.")
        ClassName = "PaydorRB." $ Mid(ClassName, 9);
    else if (Left(ClassName, 8) ~= "HOVBots.")
        ClassName = "PaydorH." $ Mid(ClassName, 8);
    if (Left(ClassName, 9) ~= "PaydorRB." || Left(ClassName, 8) ~= "PaydorH.")
        Model = class<Bots>(DynamicLoadObject(ClassName, class'Class'));
    if (Model == None)
        Model = class'BotRagnar';
    return Model;
}

function class<Bots> GetBotClass(int Slot)
{
    return ResolveClass(Self, Slot);
}
