class ValhallaBot extends Bots;

function eAttitude AttitudeTo(Pawn Other)
{
    local byte result;
    if ( Other.IsA('Spectator') )
        return ATTITUDE_Ignore;
    if ( Level.Game.bTeamGame && (PlayerReplicationInfo.Team == Other.PlayerReplicationInfo.Team) )
        return ATTITUDE_Friendly;

    if ( Level.Game.IsA('RB_ArenaGame') )
    {
        result = RB_ArenaGame(Level.Game).AssessBotAttitude(self, Other);
        Switch (result)
        {
            case 0: return ATTITUDE_Fear;
            case 1: return ATTITUDE_Hate;
            case 2: return ATTITUDE_Ignore;
            case 3: return ATTITUDE_Friendly;
        }
    }
    if ( Level.Game.IsA('RB_HeadBall') )
    {
        result = RB_HeadBall(Level.Game).AssessBotAttitude(self, Other);
        Switch (result)
        {
            case 0: return ATTITUDE_Fear;
            case 1: return ATTITUDE_Hate;
            case 2: return ATTITUDE_Ignore;
            case 3: return ATTITUDE_Friendly;
        }
    }

    return Super.AttitudeTo(Other);
}

state Dying
{
ignores SeePlayer, EnemyNotVisible, HearNoise, KilledBy, Trigger, Bump, HitWall, HeadZoneChange, FootZoneChange, ZoneChange, Falling, WarnTarget, Died, LongFall, PainTimer, Landed, EnemyAcquired, CheckForEnemies;

    function ReStartPlayer()
    {
        if( bHidden && Level.Game.RestartPlayer(self) )
        {
            Velocity = vect(0,0,0);
            Acceleration = vect(0,0,0);
            ViewRotation = Rotation;
            SetPhysics(PHYS_Falling);
            GotoState('Roaming');
        }
        else
            GotoState('Dying', 'TryAgain');
    }

    function BeginState()
    {
        if ( Level.NetMode != NM_Standalone )
        {
            if( Level.Game.IsA('RB_DeathMatch') && RB_DeathMatch(Level.Game).TooManyBots() )
            {
                Destroy();
                return;
            }
            if( Level.Game.IsA('RB_ArenaGame')  && RB_ArenaGame(Level.Game).TooManyBots() )
            {
                Destroy();
                return;
            }
            if( Level.Game.IsA('RB_HeadBall')   && RB_HeadBall(Level.Game).TooManyBots() )
            {
                Destroy();
                return;
            }
        }
    }

    function SpawnBloodSplot()
    {
        local vector headLoc;
        local vector start, end;
        local vector loc, norm;

        if (!HeadRegion.Zone.bWaterZone)
        {
            headLoc = GetJointPos(JointNamed('head'));
            start = headLoc;
            end = headLoc - vect(0, 0, 50);
            if(Trace(loc, norm, end, start) != None)
            {
                loc = loc + norm * FRand();
                Spawn(class'DecalBlood4',,,loc, rotator(-norm));
            }
        }
    }

    function AmbientSoundTimer()
    {
    }

    function Timer()
    {
        Super.Timer();
        SpawnBloodSplot();
    }
Begin:
    Sleep(0.2);
    if ( !bHidden )
    {
        SpawnCarcass();
        HidePlayer();
    }
TryAgain:
    Sleep(1.0);
    ReStartPlayer();
    Goto('TryAgain');
WaitingForStart:
    bHidden = true;
}

defaultproperties
{
}
