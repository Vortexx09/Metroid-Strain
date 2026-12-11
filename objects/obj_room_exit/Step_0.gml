if (destination_room == noone || destination_exit == "" || instance_exists(obj_room_transition)
    || corpius_cutscene_locks_player()) {
    return;
}

var player = collision_rectangle(bbox_left, bbox_top, bbox_right, bbox_bottom, obj_player, false, true);
if (arrival_locked) {
    arrival_locked = player != noone;
    return;
}
if (player != noone && !player.hanging && !player.climbing) {
    var airborne = !player.ground_contact || player.vertical_speed < 0;
    var door = id;
    var takeoff = undefined;
    with (player) {
        takeoff = player_movement_door_entry(door, terrain_collision_get());
    }
    instance_create_layer(x, y, layer, obj_room_transition, {
        traveller: player,
        destination_room: destination_room,
        destination_exit: destination_exit,
        airborne: airborne,
        height_offset: is_undefined(takeoff) ? 0 : player.y - takeoff.y
    });
}
