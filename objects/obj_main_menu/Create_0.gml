main_menu_init();

window_set_size(room_width, room_height);
if (surface_exists(application_surface)) {
    surface_resize(application_surface, room_width, room_height);
}
