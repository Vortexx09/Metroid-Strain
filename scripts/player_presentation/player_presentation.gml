function player_presentation_update_camera(_snap = false) {
    if (!view_enabled || !view_visible[0]) {
        return;
    }

    var camera = view_camera[0];
    if (camera == -1) {
        return;
    }

    var width = camera_get_view_width(camera);
    var height = camera_get_view_height(camera);
    var center_x = (bbox_left + bbox_right) * 0.5;
    var center_y = (bbox_top + bbox_bottom) * 0.5;
    var max_x = max(0, room_width - width);
    var max_y = max(0, room_height - height);
    var tiles_below = 5;
    var tile_height = 16;
    var lower_view_limit = clamp(bbox_bottom + tiles_below * tile_height - height, 0, max_y);
    var target_x = clamp(center_x - width * 0.5, 0, max_x);
    var target_y = clamp(center_y - height * 0.5, 0, lower_view_limit);

    if (_snap || is_undefined(camera_follow_x)) {
        camera_follow_x = target_x;
        camera_follow_y = target_y;
    } else {
        var follow_amount = 1 - exp(-22 * delta_time / 1000000);
        camera_follow_x = lerp(camera_follow_x, target_x, follow_amount);
        camera_follow_y = lerp(camera_follow_y, target_y, follow_amount);
    }
    camera_follow_y = min(camera_follow_y, lower_view_limit);

    // Cuantiza solo el dibujo, en píxeles del viewport, y conserva la posición fraccional del seguimiento.
    var scale_x = max(1, view_wport[0] / width);
    var scale_y = max(1, view_hport[0] / height);
    var view_x = clamp(round(camera_follow_x * scale_x) / scale_x, 0, max_x);
    var aligned_lower_limit = floor(lower_view_limit * scale_y) / scale_y;
    var view_y = clamp(round(camera_follow_y * scale_y) / scale_y, 0, aligned_lower_limit);
    if (room == rm_area_00_00) {
        // Compensa parte del recorrido de la cámara para dar profundidad a las montañas.
        var previous_view_x = camera_get_view_x(camera);
        var previous_view_y = camera_get_view_y(camera);
        var mountains = layer_get_id("Background_Mountains");
        layer_x(mountains, layer_get_x(mountains) + round(view_x * 0.85) - round(previous_view_x * 0.85));
        layer_y(mountains, layer_get_y(mountains) + round(view_y * 0.85) - round(previous_view_y * 0.85));
    }
    if (!_snap && room == rm_area_00_03) {
        var boss = instance_find(obj_boss_corpius, 0);
        if (boss != noone && boss.corpius_scene == CorpiusCutscene.Tremor) {
            var time = boss.corpius_scene_time;
            var strength = lerp(1, 4, clamp(time / 0.85, 0, 1));
            view_x += round(sin(time * 91) * strength);
            view_y += round(sin(time * 137) * strength);
        } else if (boss != noone && boss.corpius_scene == CorpiusCutscene.Fall) {
            view_y += round(36 * clamp(boss.corpius_scene_time / 0.55, 0, 1));
        }
    }
    camera_set_view_pos(camera, view_x, view_y);
}

function player_presentation_wall_aim_offset(_facing_right) {
    // Los lienzos de apuntado colocan la mano en posiciones distintas a los de agarre.
    return _facing_right ? [-8, 0] : [10, -7];
}

function player_presentation_sprite_position() {
    var draw_x = x - 16;
    var draw_y = y - 16;
    switch (animator.state) {
        case PlayerAnimationState.WallAim:
            var wall_offset = player_presentation_wall_aim_offset(facing_right);
            draw_x += wall_offset[0];
            draw_y += wall_offset[1];
            break;
        case PlayerAnimationState.WallGrab:
        case PlayerAnimationState.WallClimb:
        case PlayerAnimationState.WallJumpReady:
        case PlayerAnimationState.WallJump:
        case PlayerAnimationState.GrabJump:
            // Las animaciones de pared se alinean con el origen del editor.
            break;
        default:
            draw_x += sprite_get_xoffset(sprite_index);
            draw_y += sprite_get_yoffset(sprite_index);
            break;
    }
    return { x: draw_x, y: draw_y };
}

function player_presentation_draw() {
    if (arrival_cutscene_time >= 0) {
        var standing_time = max(0, arrival_cutscene_time - arrival_fade_duration);
        var frame = min(sprite_get_number(arrival_sprite) - 1, floor(standing_time * sprite_get_speed(arrival_sprite)));
        draw_sprite(arrival_sprite, frame, x - 16 + sprite_get_xoffset(arrival_sprite),
            y - 16 + sprite_get_yoffset(arrival_sprite));
        return;
    }

    var position = player_presentation_sprite_position();
    var flash_white = hurt_flash_steps > 0 && (hurt_flash_steps - 1) mod 8 >= 4;
    if (flash_white) {
        shader_set(shd_damage_flash);
    }
    draw_sprite(sprite_index, image_index, position.x, position.y);
    if (flash_white) {
        shader_reset();
    }
    beam_animator_draw_charge();
    beam_animator_draw_effects(beam_fire_effects);
}

function player_presentation_draw_hud() {
    if (arrival_cutscene_time >= 0) {
        var previous_colour = draw_get_colour();
        var previous_alpha = draw_get_alpha();
        draw_set_colour(c_black);
        draw_set_alpha(1 - clamp(arrival_cutscene_time / arrival_fade_duration, 0, 1));
        draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
        draw_set_alpha(previous_alpha);
        draw_set_colour(previous_colour);
        return;
    }

    var previous_colour = draw_get_colour();
    draw_set_colour(missile_selected ? c_orange : c_aqua);
    var weapon_name = missile_selected ? "Misiles"
        : (player_powerups_has(PlayerPowerup.ChargeBeam) ? "Rayo de carga" : "Rayo");
    if (missiles_unlocked) {
        weapon_name += "   |   Munición: " + string(missile_ammo) + "   [Q] Cambiar";
    }
    draw_text(12, 12, weapon_name);
    draw_set_colour(weapon_overheated ? c_red : c_orange);
    draw_text(12, 30, "Calor " + string(weapon_heat) + "%" + (weapon_overheated ? "  Sobrecalentada" : ""));
    if (beam_charge_steps > beam_charge_delay) {
        var charge = (beam_charge_steps - beam_charge_delay) / (beam_charge_full - beam_charge_delay);
        draw_set_colour(charge >= 1 ? c_yellow : c_aqua);
        draw_text(12, 48, charge >= 1 ? "Rayo cargado" : "Carga " + string(floor(charge * 100)) + "%");
    } else if (missile_charge_steps > 0) {
        draw_set_colour(c_yellow);
        var charge = floor(100 * missile_charge_steps / missile_charge_duration);
        draw_text(12, 48, "Carga del misil: " + string(charge) + "%");
    }
    draw_set_colour(previous_colour);
}
