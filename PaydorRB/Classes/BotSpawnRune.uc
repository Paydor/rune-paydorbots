class BotSpawnRune extends RuneOfPower;

function PickupFunction(Pawn Other)
{
    if(Other.IsA('Bots'))
    {
        Other.RunePower += RunePower;
        if (Other.RunePower > Other.MaxPower)
            Other.RunePower = Other.MaxPower;
    }
    Destroy();
}

function bool PawnWantsRune(Pawn Other)
{
    return true;
}

defaultproperties
{
    RunePower=3.000000
    SpheresClass=None
    PickupMessage=""
    PickupSound=None
    DrawType=DT_None
    Texture=Texture'Engine.S_Actor'
    AmbientSound=None
    CollisionHeight=13.000000
    Skeletal=None
}
