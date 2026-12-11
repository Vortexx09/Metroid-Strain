if (!instance_exists(traveller)) {
    instance_destroy();
    exit;
}

if (keyboard_check_released(ord("Z"))) {
    traveller.room_transition_fire_released = true;
}

var elapsed = delta_time / 1000000;
switch (transition_phase) {
    case "darken":
        transition_time += elapsed;
        if (transition_time >= darken_duration) {
            global.room_entry = {
                room_id: destination_room,
                exit_id: destination_exit,
                airborne: airborne,
                height_offset: height_offset
            };
            transition_phase = "capture_entry";
            room_goto(destination_room);
        }
        break;

    case "slide":
        transition_time += elapsed;
        if (transition_time >= slide_duration) {
            transition_time = 0;
            transition_phase = "reveal";
        }
        break;

    case "reveal":
        transition_time += elapsed;
        if (transition_time >= reveal_duration) {
            traveller.room_transition_finish_ascent = airborne && traveller.vertical_speed < 0
                && !keyboard_check(vk_space) && !keyboard_check(ord("W"));
            traveller.image_speed = previous_image_speed;
            traveller.persistent = previous_persistence;
            instance_destroy();
        }
        break;
}
