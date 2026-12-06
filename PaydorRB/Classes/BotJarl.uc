class BotJarl extends BotKarl;

static function int GetNumSkins()
{
    return 2;
}

static function string GetSkinName(int Skin)
{
    switch(Skin)
    {
        case 0:     return "Default";
        case 1:     return "Jarl";
    }

    return "";
}

static function SetSkinActor(actor SkinActor, int NewSkin)
{
    local texture tex1, tex2, tex3;
    local int i;

    switch(NewSkin)
    {
        case 0:
            for (i=0; i<16; i++)
            {
                SkinActor.SkelGroupSkins[i] = Default.SkelGroupSkins[i];
            }
            break;
        case 1:
            tex1 = Texture(DynamicLoadObject("Players.ragnarJarl_armleg", class'Texture'));
            tex2 = Texture(DynamicLoadObject("Players.ragnarJarl_chest", class'Texture'));
            tex3 = Texture(DynamicLoadObject("Players.ragnarJarl_head", class'Texture'));
            SkinActor.SkelGroupSkins[1]=tex2;
            SkinActor.SkelGroupSkins[2]=tex1;
            SkinActor.SkelGroupSkins[3]=tex1;
            SkinActor.SkelGroupSkins[4]=tex1;
            SkinActor.SkelGroupSkins[5]=tex3;
            SkinActor.SkelGroupSkins[6]=tex1;
            SkinActor.SkelGroupSkins[7]=tex1;
            SkinActor.SkelGroupSkins[8]=tex1;
            SkinActor.SkelGroupSkins[9]=tex1;
            SkinActor.SkelGroupSkins[10]=tex1;
            SkinActor.SkelGroupSkins[11]=tex1;
            SkinActor.SkelGroupSkins[12]=tex1;
            SkinActor.SkelGroupSkins[13]=tex1;
            break;
    }
}

function SpecialPainSkin(int BodyPart)
{
    local texture tex1, tex2, tex3;

    switch(CurrentSkin)
    {
        case 1:
            tex1 = Texture(DynamicLoadObject("Players.ragnarJarl_armlegpain", class'Texture'));
            tex2 = Texture(DynamicLoadObject("Players.ragnarJarl_chestpain", class'Texture'));
            tex3 = Texture(DynamicLoadObject("Players.ragnarJarl_headpain", class'Texture'));
            switch(BodyPart)
            {
                case BODYPART_TORSO:
                    SkelGroupSkins[1] = tex2;
                    break;
                case BODYPART_HEAD:
                    SkelGroupSkins[5] = tex3;
                    break;
                case BODYPART_LARM1:
                    SkelGroupSkins[11] = tex1;
                    SkelGroupSkins[9] = tex1;
                    break;
                case BODYPART_RARM1:
                    SkelGroupSkins[6] = tex1;
                    SkelGroupSkins[8] = tex1;
                    break;
                case BODYPART_LLEG1:
                    SkelGroupSkins[3] = tex1;
                    SkelGroupSkins[12] = tex1;
                    break;
                case BODYPART_RLEG1:
                    SkelGroupSkins[2] = tex1;
                    SkelGroupSkins[13] = tex1;
                    break;
            }
            break;
    }
}

defaultproperties
{
    StartStowWeapon=Class'RuneI.TrialPitMace'
}
