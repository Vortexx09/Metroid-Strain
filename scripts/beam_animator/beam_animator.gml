function beam_animator_is_diagonal(_direction) {
    return (round(_direction / 45) mod 2) != 0;
}

function beam_animator_effect(_sprite, _x, _y, _angle = 0, _xscale = 1, _yscale = 1) {
    return { sprite: _sprite, x: _x, y: _y, angle: _angle, xscale: _xscale, yscale: _yscale, frame: 0 };
}

function beam_animator_charged_flash(_x, _y, _direction) {
    var sector = round(_direction / 45) mod 8;
    var mirror_x = sector >= 3 && sector <= 5 ? -1 : 1;
    if (sector mod 2 != 0) {
        var mirror_y = sector >= 5 ? -1 : 1;
        return beam_animator_effect(spr_beam_powercharged_fire_b, _x, _y, 0, mirror_x, mirror_y);
    }

    var rotation = sector == 2 || sector == 6 ? sector * 45 : 0;
    return beam_animator_effect(spr_beam_powercharged_fire_a, _x, _y, rotation, mirror_x);
}

function beam_animator_update_effects(_effects) {
    for (var i = array_length(_effects) - 1; i >= 0; i--) {
        var effect = _effects[i];
        effect.frame += sprite_get_speed(effect.sprite) * delta_time / 1000000;
        if (effect.frame >= sprite_get_number(effect.sprite)) {
            array_delete(_effects, i, 1);
        }
    }
    return _effects;
}

function beam_animator_draw_effects(_effects) {
    for (var i = 0; i < array_length(_effects); i++) {
        var effect = _effects[i];
        draw_sprite_ext(effect.sprite, floor(effect.frame), effect.x, effect.y,
            effect.xscale, effect.yscale, effect.angle, c_white, 1);
    }
}

function beam_animator_draw_charge() {
    if (missile_selected || beam_charge_steps <= beam_charge_delay
        || animator.state == PlayerAnimationState.RunJump) {
        return;
    }

    var muzzle = beam_animator_charge_muzzle(sprite_index, floor(image_index));
    var origin = player_shooting_origin(player_shooting_angle(beam_visual_aim), muzzle);
    if (beam_charge_steps >= beam_charge_full) {
        draw_sprite(spr_beam_power_charging_b, floor(beam_full_visual_frame), origin.x, origin.y);
    } else {
        var progress = (beam_charge_steps - beam_charge_delay - 1) / (beam_charge_full - beam_charge_delay - 1);
        var frame = floor(progress * sprite_get_number(spr_beam_power_charging_a));
        draw_sprite(spr_beam_power_charging_a, frame, origin.x, origin.y);
    }
}

function beam_animator_charge_muzzle(_sprite, _frame) {
    // El cañón cambia de posición durante los giros, incluso con el mismo sprite.
    if (_frame < 2) {
        switch (_sprite) {
            case spr_samus_idle_l:    return _frame == 0 ? [32, 24] : [24, 25];
            case spr_samus_idle_r:    return _frame == 0 ? [30, 24] : [29, 29];
            case spr_samus_idle_u_l:  return _frame == 0 ? [38, 4] : [30, 4];
            case spr_samus_idle_u_r:  return _frame == 0 ? [28, 4] : [33, 4];
            case spr_samus_idle_du_l: return _frame == 0 ? [41, 12] : [23, 12];
            case spr_samus_idle_du_r: return _frame == 0 ? [19, 12] : [39, 12];
            case spr_samus_idle_dd_l: return _frame == 0 ? [34, 36] : [22, 36];
            case spr_samus_idle_dd_r: return _frame == 0 ? [22, 36] : [34, 36];
            case spr_samus_idle_d_l:  return _frame == 0 ? [32, 36] : [23, 36];
            case spr_samus_idle_d_r:  return _frame == 0 ? [21, 36] : [30, 36];
        }
    }
    switch (_sprite) {
        case spr_samus_wallgrab_l: return [24, 25];
        case spr_samus_wallgrab_r: return _frame == 0 ? [40, 24] : [40, 23];
    }
    return undefined;
}
