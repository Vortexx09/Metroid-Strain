enum CorpiusCutscene {
    Disabled,
    Approach,
    Reveal,
    Combat,
    Defeat,
    WalkToCenter,
    Tremor,
    Fall,
    End
}

function corpius_cutscene_init() {
    corpius_scene = room == rm_area_00_03 ? CorpiusCutscene.Approach : CorpiusCutscene.Disabled;
    corpius_scene_time = 0;
    corpius_scene_approach_x = clamp(round(x - 116), 16, room_width - 16);
    corpius_scene_center_x = floor(room_width * 0.5);
}

function corpius_cutscene_active(_scene) {
    return _scene != CorpiusCutscene.Disabled && _scene != CorpiusCutscene.Combat;
}

function corpius_cutscene_locks_player() {
    if (room != rm_area_00_03) {
        return false;
    }
    var boss = instance_find(obj_boss_corpius, 0);
    return boss != noone && corpius_cutscene_active(boss.corpius_scene);
}

function corpius_cutscene_enter(_scene) {
    corpius_scene = _scene;
    corpius_scene_time = 0;
}

function corpius_cutscene_step() {
    if (!corpius_cutscene_active(corpius_scene)) {
        return false;
    }

    var player = instance_find(obj_player, 0);
    if (player == noone) {
        return true;
    }
    corpius_scene_time += min(delta_time / 1000000, 0.1);

    switch (corpius_scene) {
        case CorpiusCutscene.Approach:
            if (corpius_cutscene_move_player(player, corpius_scene_approach_x) || corpius_scene_time >= 7) {
                boss_direction = player.x <= x ? -1 : 1;
                player.facing_right = player.x <= x;
                corpius_cutscene_enter(CorpiusCutscene.Reveal);
            }
            break;
        case CorpiusCutscene.Reveal:
            corpius_cutscene_move_player(player);
            if (corpius_scene_time >= sprite_get_number(spr_corpius_intro) / sprite_get_speed(spr_corpius_intro) + 0.35) {
                encounter_active = true;
                corpius_cutscene_enter(CorpiusCutscene.Combat);
            }
            break;
        case CorpiusCutscene.Defeat:
            corpius_cutscene_move_player(player);
            if (corpius_scene_time >= 1.6) {
                corpius_cutscene_enter(CorpiusCutscene.WalkToCenter);
            }
            break;
        case CorpiusCutscene.WalkToCenter:
            if (corpius_cutscene_move_player(player, corpius_scene_center_x) || corpius_scene_time >= 7) {
                var rumble = audio_play_sound(snd_missile_impact, 1, false);
                audio_sound_pitch(rumble, 0.52);
                audio_sound_gain(rumble, 0.65, 0);
                corpius_cutscene_enter(CorpiusCutscene.Tremor);
            }
            break;
        case CorpiusCutscene.Tremor:
            corpius_cutscene_move_player(player);
            if (corpius_scene_time >= 0.85) {
                corpius_cutscene_open_floor((player.bbox_left + player.bbox_right) * 0.5, player.bbox_bottom);
                audio_play_sound(snd_missile_impact, 2, false);
                corpius_cutscene_enter(CorpiusCutscene.Fall);
            }
            break;
        case CorpiusCutscene.Fall:
            corpius_cutscene_move_player(player);
            if (corpius_scene_time >= 0.82) {
                corpius_cutscene_enter(CorpiusCutscene.End);
            }
            break;
        case CorpiusCutscene.End:
            if (corpius_scene_time >= 0.7 && (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_escape))) {
                room_goto(rm_main_menu);
            }
            break;
    }
    return true;
}

function corpius_cutscene_move_player(_player, _target_x = undefined) {
    var arrived = false;
    with (_player) {
        // Usa el controlador físico y la máscara normal con una dirección indicada por la escena.
        var centre_x = (bbox_left + bbox_right) * 0.5;
        var move_direction = 0;
        if (!is_undefined(_target_x) && abs(_target_x - centre_x) > move_speed) {
            move_direction = sign(_target_x - centre_x);
        } else {
            horizontal_speed = 0;
            horizontal_remainder = 0;
        }
        hanging = false;
        climbing = false;
        wall_aiming = false;
        wall_last_aim = undefined;
        wall_jump_ready = false;
        crouching = false;
        spin_jump = false;
        wall_jump_steps = 0;
        hurt_knockback_steps = 0;
        hurt_knockback_airborne = false;
        hurt_flash_steps = 0;
        pending_shot = undefined;
        shoot_pose_steps = 0;
        beam_charge_steps = 0;
        missile_charge_steps = 0;
        beam_sound_charge_update(false);
        var movement = player_movement_step(false, false, move_direction);
        centre_x = (bbox_left + bbox_right) * 0.5;
        arrived = movement.grounded && !is_undefined(_target_x) && abs(_target_x - centre_x) <= move_speed;
        animator.update(facing_right ? 1 : -1, movement.moving && !arrived, movement.grounded, false,
            false, PlayerIdleAim.Forward, false, movement.jump_progress);
        player_audio_step(movement);
    }
    return arrived;
}

function corpius_cutscene_open_floor(_x, _feet_y) {
    var left = floor(_x / 16) * 16 - 48;
    var top = floor((_feet_y - 16) / 16) * 16;
    var layers = ["Tiles_Collision", "Tiles_Ground"];
    for (var i = 0; i < array_length(layers); i++) {
        var layer_id = layer_get_id(layers[i]);
        if (layer_id != -1) {
            var tilemap = layer_tilemap_get_id(layer_id);
            for (var tx = left + 8; tx < left + 96; tx += 16) {
                for (var ty = top + 8; ty < room_height; ty += 16) {
                    tilemap_set_at_pixel(tilemap, 0, tx, ty);
                }
            }
        }
    }
}

function corpius_cutscene_draw_gui() {
    if (corpius_scene != CorpiusCutscene.Fall && corpius_scene != CorpiusCutscene.End) {
        return;
    }
    var previous_colour = draw_get_colour();
    var previous_alpha = draw_get_alpha();
    var width = display_get_gui_width();
    var height = display_get_gui_height();
    var ending = corpius_scene == CorpiusCutscene.End;
    draw_set_colour(c_black);
    draw_set_alpha(ending ? 1 : clamp((corpius_scene_time - 0.14) / 0.60, 0, 1));
    draw_rectangle(0, 0, width, height, false);
    if (ending) {
        var title = "Gracias por jugar la demo";
        var hint = "Enter o Esc para volver al menú";
        draw_set_colour(c_white);
        draw_set_alpha(clamp(corpius_scene_time / 0.7, 0, 1));
        draw_text_transformed((width - string_width(title) * 2) * 0.5, height * 0.46, title, 2, 2, 0);
        draw_set_alpha(0.65 * clamp((corpius_scene_time - 0.35) / 0.45, 0, 1));
        draw_text((width - string_width(hint)) * 0.5, height * 0.56, hint);
    }
    draw_set_alpha(previous_alpha);
    draw_set_colour(previous_colour);
}
