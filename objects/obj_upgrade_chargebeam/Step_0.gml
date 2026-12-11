if (instance_exists(obj_room_transition)) {
    exit;
}

var player = collision_rectangle(x - 9, y - 9, x + 9, y + 9, obj_player, false, true);
if (player != noone) {
    player_powerups_grant(PlayerPowerup.ChargeBeam);
    instance_destroy();
}
