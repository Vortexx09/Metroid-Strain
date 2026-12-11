main_menu_init();
if (!instance_exists(obj_music)) {
    instance_create_depth(0, 0, 0, obj_music);
}

window_set_size(room_width, room_height);
if (surface_exists(application_surface)) {
    surface_resize(application_surface, room_width, room_height);
}
