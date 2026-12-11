var gui_width = display_get_gui_width();
var gui_height = display_get_gui_height();
if (transition_phase == "capture_exit" || transition_phase == "capture_entry") {
    var picture = -1;
    if (surface_exists(application_surface)) {
        var width = surface_get_width(application_surface);
        var height = surface_get_height(application_surface);
        picture = surface_create(width, height);
        if (surface_exists(picture)) {
            surface_copy(picture, 0, 0, application_surface);
        }
    }

    var camera = view_camera[0];
    var scale_x = gui_width / camera_get_view_width(camera);
    var scale_y = gui_height / camera_get_view_height(camera);
    var sprite_position;
    with (traveller) {
        sprite_position = player_presentation_sprite_position();
    }
    var pose = {
        x: (sprite_position.x - camera_get_view_x(camera)) * scale_x,
        y: (sprite_position.y - camera_get_view_y(camera)) * scale_y,
        scale_x: scale_x,
        scale_y: scale_y
    };

    if (transition_phase == "capture_exit") {
        exit_surface = picture;
        exit_pose = pose;
        transition_phase = "darken";
    } else {
        entry_surface = picture;
        entry_pose = pose;
        transition_phase = "slide";
    }
    transition_time = 0;
}

var progress = clamp(transition_time / slide_duration, 0, 1);
var slide = progress * progress * (3 - 2 * progress);
var previous_colour = draw_get_colour();
var previous_alpha = draw_get_alpha();
draw_set_colour(c_black);
draw_set_alpha(1);

if (transition_phase == "slide") {
    draw_rectangle(0, 0, gui_width, gui_height, false);
} else {
    var darkening = transition_phase == "darken";
    var background = darkening ? exit_surface : entry_surface;
    if (surface_exists(background)) {
        draw_surface_stretched_ext(background, 0, 0, gui_width, gui_height, c_white, 1);
    }
    var fade = darkening ? clamp(transition_time / darken_duration, 0, 1)
        : 1 - clamp(transition_time / reveal_duration, 0, 1);
    draw_set_alpha(fade);
    draw_rectangle(0, 0, gui_width, gui_height, false);
}

var pose = transition_phase == "darken" ? exit_pose : entry_pose;
var hero_x = pose.x;
var hero_y = pose.y;
if (transition_phase == "slide") {
    hero_x = lerp(exit_pose.x, entry_pose.x, slide);
    hero_y = lerp(exit_pose.y, entry_pose.y, slide);
}
draw_set_alpha(1);
draw_sprite_ext(traveller.sprite_index, floor(traveller.image_index), round(hero_x), round(hero_y),
    pose.scale_x, pose.scale_y, 0, c_white, 1);
draw_set_colour(previous_colour);
draw_set_alpha(previous_alpha);
