if (instance_exists(obj_room_transition)) {
    exit;
}

if (!corpius_cutscene_locks_player()) {
    player_controller_step();
}
player_presentation_update_camera();
