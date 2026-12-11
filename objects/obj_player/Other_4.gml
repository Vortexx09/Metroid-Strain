if (!variable_global_exists("room_entry") || is_undefined(global.room_entry)) {
    return;
}

var entry = global.room_entry;
global.room_entry = undefined;
if (entry.room_id != room) {
    return;
}

var transition = instance_find(obj_room_transition, 0);
var previous_y = y;
var terrain = terrain_collision_get();
var arrival_x = transition.fallback_x;
var arrival_y = transition.fallback_y;

// Las puertas ya ejecutaron su código de creación al comenzar la sala.
for (var i = 0; i < instance_number(obj_room_exit); i++) {
    var door = instance_find(obj_room_exit, i);
    if (door.exit_id != entry.exit_id) {
        continue;
    }

    var landing = player_movement_door_entry(door, terrain);
    door.arrival_locked = true;
    if (!is_undefined(landing)) {
        arrival_x = landing.x;
        arrival_y = landing.y;
        if (entry.airborne) {
            // Reproduce la altura sobre el piso hasta el primer obstáculo de la sala nueva.
            var height_offset = landing.grounded ? min(0, entry.height_offset) : entry.height_offset;
            var step_y = sign(height_offset);
            repeat (abs(round(height_offset))) {
                if (place_meeting(arrival_x, arrival_y + step_y, terrain)) {
                    break;
                }
                arrival_y += step_y;
            }
        }
    }
    break;
}

x = arrival_x;
y = arrival_y;
foot_anchor_side = 0;
ledge_drop_clear_y = undefined;
wall_jump_contact_side = 0;
wall_jump_jump_buffer = 0;
wall_jump_away_buffer = 0;
ground_contact = !entry.airborne && place_meeting(x, y + 1, terrain);
if (entry.airborne) {
    jump_start_y += y - previous_y;
    fall_start_y += y - previous_y;
} else {
    jump_start_y = y;
    fall_start_y = y;
}

if (view_enabled && view_visible[0]) {
    if (window_get_width() != view_wport[0] || window_get_height() != view_hport[0]) {
        window_set_size(view_wport[0], view_hport[0]);
    }
    if (surface_exists(application_surface)
        && (surface_get_width(application_surface) != view_wport[0]
            || surface_get_height(application_surface) != view_hport[0])) {
        surface_resize(application_surface, view_wport[0], view_hport[0]);
    }
    player_presentation_update_camera(true);
}
