var transition = instance_find(obj_room_transition, 0);
if (transition != noone && transition.traveller != id) {
    transition.fallback_x = x;
    transition.fallback_y = y;
    instance_destroy();
    exit;
}

player_controller_init();
if (!instance_exists(obj_music)) {
    instance_create_depth(0, 0, 0, obj_music);
}
room_transition_fire_released = false;
room_transition_finish_ascent = false;
camera_follow_x = undefined;
camera_follow_y = undefined;

if (view_enabled && view_visible[0]) {
    window_set_size(view_wport[0], view_hport[0]);
    if (surface_exists(application_surface)) {
        surface_resize(application_surface, view_wport[0], view_hport[0]);
    }
    player_presentation_update_camera(true);
}
