enum PlayerPowerup {
    ChargeBeam,
    Count
}

function player_powerups_init() {
    if (!variable_global_exists("player_powerups_unlocked")) {
        global.player_powerups_unlocked = array_create(PlayerPowerup.Count, false);
    }
}

function player_powerups_has(_powerup) {
    player_powerups_init();
    return global.player_powerups_unlocked[_powerup];
}

function player_powerups_grant(_powerup) {
    player_powerups_init();
    global.player_powerups_unlocked[_powerup] = true;
}
