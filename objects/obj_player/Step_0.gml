if (instance_exists(obj_room_transition)) {
    exit;
}

player_controller_step();
player_presentation_update_camera();
