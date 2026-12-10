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
    var position = player_presentation_sprite_position();
    draw_sprite(sprite_index, image_index, position.x, position.y);
    beam_animator_draw_charge();
    beam_animator_draw_effects(beam_fire_effects);
}

function player_presentation_draw_hud() {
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
