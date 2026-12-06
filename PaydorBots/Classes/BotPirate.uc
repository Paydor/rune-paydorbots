class BotPirate extends ValhallaBot;

function Texture PainSkin(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_TORSO:
            SkelGroupSkins[8] = Texture'pi_bodypain';
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[7] = Texture'pi_headpain';
            break;
        case BODYPART_LARM1:
            SkelGroupSkins[9] = Texture'pi_armspain';
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[4] = Texture'pi_armspain';
            break;
        case BODYPART_LLEG1:
            SkelGroupSkins[2] = Texture'pi_legspain';
            break;
        case BODYPART_RLEG1:
            SkelGroupSkins[6] = Texture'pi_legspain';
            break;
    }

    return None;
}

function int BodyPartForPolyGroup(int polygroup)
{
    switch(polygroup)
    {
        case 7:                             return BODYPART_HEAD;
        case 9:                             return BODYPART_LARM1;
        case 4:                             return BODYPART_RARM1;
        case 2:                             return BODYPART_LLEG1;
        case 6:                             return BODYPART_RLEG1;
        case 1: case 3: case 5:
        case 8: case 10: case 11:           return BODYPART_TORSO;
    }
    return BODYPART_BODY;
}

function ApplyGoreCap(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
            SkelGroupSkins[10] = Texture'runefx.gore_bone';
            SkelGroupFlags[10] = SkelGroupFlags[10] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_RARM1:
            SkelGroupSkins[5] = Texture'runefx.gore_bone';
            SkelGroupFlags[5] = SkelGroupFlags[5] & ~POLYFLAG_INVISIBLE;
            break;
        case BODYPART_HEAD:
            SkelGroupSkins[11] = Texture'runefx.gore_bone';
            SkelGroupFlags[11] = SkelGroupFlags[11] & ~POLYFLAG_INVISIBLE;
            break;
    }
}

function class<Actor> SeveredLimbClass(int BodyPart)
{
    switch(BodyPart)
    {
        case BODYPART_LARM1:
        case BODYPART_RARM1:
            return class'PirateArm';
        case BODYPART_HEAD:
            return class'PirateHead';
    }

    return None;
}

defaultproperties
{
    Die=Sound'Addon.malepir.death01'
    Die2=Sound'Addon.malepir.death02'
    Die3=Sound'Addon.malepir.death03'
    SkelMesh=13
    SkelGroupSkins(0)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(1)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(2)=Texture'HallsOfValhalla.pi_Legs'
    SkelGroupSkins(3)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(4)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(5)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(6)=Texture'HallsOfValhalla.pi_Legs'
    SkelGroupSkins(7)=Texture'HallsOfValhalla.pi_head'
    SkelGroupSkins(8)=Texture'HallsOfValhalla.pi_Body'
    SkelGroupSkins(9)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(10)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(11)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(12)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(13)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(14)=Texture'HallsOfValhalla.pi_Arms'
    SkelGroupSkins(15)=Texture'HallsOfValhalla.pi_Arms'
}
