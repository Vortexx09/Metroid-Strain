function player_shooting_init() {
    shot_cooldown = 0;
    shot_interval = 6;
    missile_interval = 20;
    missiles_unlocked = false;
    missile_selected = false;
    missile_ammo = 0;
    missile_charge_steps = 0;
    missile_charge_duration = 45;
    shoot_pose_steps = 0;
    shoot_pose_duration = 6;
    beam_charge_steps = 0;
    beam_full_visual_frame = 0;
    beam_visual_aim = { x: 0, y: 0 };
    beam_fire_effects = [];
    beam_charge_delay = 15;
    beam_charge_full = 65;
    weapon_heat = 0;
    weapon_overheated = false;
    heat_recovery_delay = 0;
}

function player_shooting_step() {
    beam_fire_effects = beam_animator_update_effects(beam_fire_effects);
    if (beam_charge_steps >= beam_charge_full) {
        beam_full_visual_frame += sprite_get_speed(spr_beam_power_charging_b) * delta_time / 1000000;
        beam_full_visual_frame = beam_full_visual_frame mod sprite_get_number(spr_beam_power_charging_b);
    } else {
        beam_full_visual_frame = 0;
    }
    shot_cooldown = max(0, shot_cooldown - 1);
    shoot_pose_steps = max(0, shoot_pose_steps - 1);
    heat_recovery_delay = max(0, heat_recovery_delay - 1);
    if (!keyboard_check(ord("Z")) && heat_recovery_delay == 0) {
        weapon_heat = max(0, weapon_heat - 2);
        if (weapon_heat <= 35) {
            weapon_overheated = false;
        }
    }

    if (missiles_unlocked && keyboard_check_pressed(ord("Q"))) {
        missile_selected = !missile_selected;
        beam_charge_steps = 0;
        missile_charge_steps = 0;
        beam_sound_switch();
    }
}

function player_shooting_aim(_running, _idle_jumping = false) {
    var aim_x = keyboard_check(ord("L")) - keyboard_check(ord("J"));
    var aim_y = keyboard_check(ord("K")) - keyboard_check(ord("I"));
    var forward = facing_right ? 1 : -1;
    var arrow_aim_x = _running ? forward : 0;
    if (_idle_jumping) {
        arrow_aim_x = keyboard_check(vk_right) - keyboard_check(vk_left);
    }

    if (keyboard_check(vk_up)) {
        return { x: arrow_aim_x, y: -1 };
    }
    if (keyboard_check(vk_down)) {
        return { x: arrow_aim_x, y: 1 };
    }
    if (keyboard_check(ord("A"))) {
        return { x: forward, y: -1 };
    }
    if (keyboard_check(ord("S"))) {
        return { x: forward, y: 1 };
    }

    if (_running && aim_y != 0 && aim_x == 0) {
        aim_x = forward;
    }
    return { x: aim_x, y: aim_y };
}

function player_shooting_prepare(_pressed) {
    var fire_key = ord("Z");
    var released = room_transition_fire_released || keyboard_check_released(fire_key);
    room_transition_fire_released = false;
    var held = keyboard_check(fire_key);
    var can_charge_beam = !missile_selected && player_powerups_has(PlayerPowerup.ChargeBeam);
    var releasing_charge = can_charge_beam && released && beam_charge_steps > beam_charge_delay;
    var charged = releasing_charge && beam_charge_steps >= beam_charge_full;
    var firing = _pressed || releasing_charge;
    if (missile_selected) {
        firing = released && missile_charge_steps > 0 && missile_ammo > 0;
        charged = firing && missile_charge_steps >= missile_charge_duration;
        if (held && missile_ammo > 0 && shot_cooldown == 0) {
            missile_charge_steps = min(missile_charge_steps + 1, missile_charge_duration);
        } else if (!held || missile_ammo == 0) {
            missile_charge_steps = 0;
        }
    } else if (can_charge_beam && held) {
        beam_charge_steps = min(beam_charge_steps + 1, beam_charge_full);
    } else {
        beam_charge_steps = 0;
    }
    if (shot_cooldown > 0 || !firing) {
        return undefined;
    }

    if (missile_selected) {
        missile_ammo--;
    }
    weapon_heat = min(100, weapon_heat + (missile_selected ? 26 : 9));
    weapon_overheated = weapon_overheated || weapon_heat >= 100;
    heat_recovery_delay = 12;
    var base_interval = missile_selected ? missile_interval : (releasing_charge ? 16 : shot_interval);
    shot_cooldown = weapon_overheated ? base_interval * 2 : base_interval;
    return charged;
}

function player_shooting_angle(_aim) {
    var aim_x = _aim.x;
    var aim_y = _aim.y;
    if (aim_x == 0 && aim_y == 0) {
        aim_x = facing_right ? 1 : -1;
    }

    return point_direction(0, 0, aim_x, aim_y);
}

function player_shooting_origin(_shot_angle, _muzzle_override = undefined) {
    var beam_x = x + 16;
    var beam_y = y + (crouching ? 20 : 12);
    var muzzle_x = beam_x + lengthdir_x(14, _shot_angle);
    var muzzle_y = beam_y + lengthdir_y(14, _shot_angle);
    // Las coordenadas de IdleJump están indexadas desde la secuencia anterior al nuevo fotograma de giro.
    var muzzle_frame = animator.state == PlayerAnimationState.IdleJump ? image_index - 1 : image_index;
    var muzzle = is_undefined(_muzzle_override)
        ? player_shooting_muzzle(sprite_index, muzzle_frame) : _muzzle_override;
    if (!is_undefined(muzzle)) {
        var position = player_presentation_sprite_position();
        var sprite_x = position.x - sprite_get_xoffset(sprite_index);
        var sprite_y = position.y - sprite_get_yoffset(sprite_index);
        muzzle_x = sprite_x + muzzle[0];
        muzzle_y = sprite_y + muzzle[1];
        if (wall_aiming) {
            beam_x = sprite_x + (facing_right ? 36 : 27);
            beam_y = sprite_y + (facing_right ? 33 : 42);
        }
    }
    return { x: muzzle_x, y: muzzle_y, base_x: beam_x, base_y: beam_y };
}

function player_shooting_fire(_terrain, _aim, _charged) {
    var shot_angle = player_shooting_angle(_aim);
    var origin = player_shooting_origin(shot_angle);
    var muzzle_x = origin.x;
    var muzzle_y = origin.y;
    var beam_x = origin.base_x;
    var beam_y = origin.base_y;
    if (!missile_selected && _charged) {
        array_push(beam_fire_effects, beam_animator_charged_flash(muzzle_x, muzzle_y, shot_angle));
    }
    beam_sound_fired(missile_selected, _charged);
    var blocked_at_muzzle = collision_line(beam_x, beam_y, muzzle_x, muzzle_y, _terrain, true, true) != noone;
    if (blocked_at_muzzle) {
        // Coloca el efecto en el primer tramo que toca la superficie.
        var segments = max(1, ceil(point_distance(beam_x, beam_y, muzzle_x, muzzle_y)));
        var previous_x = beam_x;
        var previous_y = beam_y;
        for (var i = 1; i <= segments; i++) {
            var next_x = lerp(beam_x, muzzle_x, i / segments);
            var next_y = lerp(beam_y, muzzle_y, i / segments);
            if (beam_projectile_hits_terrain(previous_x, previous_y, next_x, next_y, _terrain)) {
                muzzle_x = next_x;
                muzzle_y = next_y;
                break;
            }
            previous_x = next_x;
            previous_y = next_y;
        }
        if (missile_selected) {
            beam_sound_impact(true);
            return;
        }
    }
    var base_damage = missile_selected ? 24 : 10;
    if (_charged) {
        base_damage *= missile_selected ? 2 : 3;
    }
    instance_create_layer(muzzle_x, muzzle_y, layer, obj_beam, {
        direction: shot_angle,
        is_missile: missile_selected,
        is_charged: _charged,
        impact_on_spawn: blocked_at_muzzle,
        shot_damage: weapon_overheated ? base_damage * 0.5 : base_damage,
        terrain: _terrain
    });
}

// Punta del cañón en píxeles desde la esquina superior izquierda del fotograma.
function player_shooting_muzzle(_sprite, _frame) {
    var points;
    switch (_sprite) {
        case spr_samus_idle_l:         return [16, 25];
        case spr_samus_idle_r:         return [47, 25];
        case spr_samus_idle_u_l:       return [29, 3];
        case spr_samus_idle_u_r:       return [34, 3];
        case spr_samus_idle_du_l:      return [18, 13];
        case spr_samus_idle_du_r:      return [44, 13];
        case spr_samus_idle_dd_l:      return [18, 31];
        case spr_samus_idle_dd_r:      return [45, 31];
        case spr_samus_crouchidle_l:     return [15, 35];
        case spr_samus_crouchidle_r:     return [47, 35];
        case spr_samus_crouchidle_du_l:  return [15, 19];
        case spr_samus_crouchidle_du_r:  return [48, 19];
        case spr_samus_crouchidle_dd_l:  return [17, 40];
        case spr_samus_crouchidle_dd_r:  return [46, 40];
        case spr_samus_crouchshoot_l:    return [17, 35];
        case spr_samus_crouchshoot_r:    return [45, 35];
        case spr_samus_crouchshoot_du_l: return [16, 19];
        case spr_samus_crouchshoot_du_r: return [46, 19];
        case spr_samus_crouchshoot_dd_l: return [18, 39];
        case spr_samus_crouchshoot_dd_r: return [45, 39];
        case spr_samus_wallshoot_l:    return [47, 42];
        case spr_samus_wallshoot_r:    return [15, 33];
        case spr_samus_wallshoot_d_l:  return [32, 53];
        case spr_samus_wallshoot_d_r:  return [32, 47];
        case spr_samus_wallshoot_dd_l: return [44, 51];
        case spr_samus_wallshoot_dd_r: return [20, 38];
        case spr_samus_wallshoot_du_l: return [43, 33];
        case spr_samus_wallshoot_du_r: return [18, 23];
        case spr_samus_wallshoot_u_l:  return [31, 23];
        case spr_samus_wallshoot_u_r:  return [31, 14];
        case spr_samus_wallidle_l:    return [48, 42];
        case spr_samus_wallidle_r:    return [14, 33];
        case spr_samus_wallidle_d_l:  return [32, 55];
        case spr_samus_wallidle_d_r:  return [32, 48];
        case spr_samus_wallidle_dd_l: return [44, 51];
        case spr_samus_wallidle_dd_r: return [19, 41];
        case spr_samus_wallidle_du_l: return [43, 31];
        case spr_samus_wallidle_du_r: return [18, 22];
        case spr_samus_wallidle_u_l:  return [31, 22];
        case spr_samus_wallidle_u_r:  return [31, 13];
        case spr_samus_idle_d_l:        return [26, 40];
        case spr_samus_idle_d_r:        return [38, 40];
        case spr_samus_idleshoot_d_l:   return [26, 38];
        case spr_samus_idleshoot_d_r:   return [37, 39];
        case spr_samus_idleshoot_dd_l:
            return [16, 32];
        case spr_samus_idleshoot_dd_r:
            return [47, 33];
        case spr_samus_idleshoot_du_l:
            return [16, 11];
        case spr_samus_idleshoot_du_r:
            return [47, 11];
        case spr_samus_idleshoot_l:
            return [17, 26];
        case spr_samus_idleshoot_r:
            return [47, 26];
        case spr_samus_idleshoot_u_l:
            return [28, 3];
        case spr_samus_idleshoot_u_r:
            return [36, 3];
        case spr_samus_runshoot_dd_l:
            points = [
                [18, 31], [17, 30], [17, 30], [17, 29], [17, 30],
                [18, 31], [17, 30], [17, 30], [17, 29], [18, 30]
            ];
            break;
        case spr_samus_runshoot_dd_r:
            points = [
                [45, 31], [46, 30], [46, 30], [46, 29], [46, 30],
                [45, 31], [46, 30], [46, 30], [46, 29], [46, 30]
            ];
            break;
        case spr_samus_runshoot_du_l:
            points = [
                [18, 14], [18, 13], [16, 11], [16, 10], [17, 12],
                [18, 14], [17, 13], [16, 11], [17, 10], [17, 12]
            ];
            break;
        case spr_samus_runshoot_du_r:
            points = [
                [45, 14], [45, 13], [46, 12], [46, 10], [47, 13],
                [46, 14], [47, 14], [46, 12], [46, 10], [46, 12]
            ];
            break;
        case spr_samus_runshoot_l:
            points = [
                [17, 26], [16, 24], [15, 24], [15, 24], [16, 24],
                [17, 26], [16, 26], [15, 24], [15, 24], [16, 24]
            ];
            break;
        case spr_samus_runshoot_r:
            points = [
                [46, 26], [47, 24], [48, 24], [48, 24], [47, 24],
                [46, 26], [47, 26], [48, 24], [48, 24], [47, 24]
            ];
            break;
        case spr_samus_idlejump_d_l:
            points = [
                [20, 36], [24, 42]
            ];
            break;
        case spr_samus_idlejump_d_r:
            points = [
                [36, 36], [40, 42]
            ];
            break;
        case spr_samus_idlejump_dd_l:
            points = [
                [18, 34], [16, 29], [16, 27], [17, 29], [17, 29],
                [16, 30], [16, 27]
            ];
            break;
        case spr_samus_idlejump_dd_r:
            points = [
                [42, 33], [47, 29], [47, 27], [46, 28], [46, 28],
                [47, 27], [47, 26]
            ];
            break;
        case spr_samus_idlejump_du_l:
            points = [
                [18, 14], [16, 10], [17, 10], [18, 12], [18, 12],
                [17, 12], [17, 10]
            ];
            break;
        case spr_samus_idlejump_du_r:
            points = [
                [44, 14], [47, 10], [46, 10], [45, 12], [45, 12],
                [46, 10], [46, 9]
            ];
            break;
        case spr_samus_idlejump_l:
            points = [
                [21, 30], [15, 24], [16, 22], [17, 24], [17, 24],
                [16, 24], [15, 24]
            ];
            break;
        case spr_samus_idlejump_r:
            points = [
                [39, 24], [48, 24], [47, 22], [46, 24], [46, 24],
                [47, 24], [48, 24]
            ];
            break;
        case spr_samus_idlejump_u_l:
            points = [
                [28, 5], [28, 3], [28, 3], [28, 3], [28, 3],
                [26, 3], [28, 3]
            ];
            break;
        case spr_samus_idlejump_u_r:
            points = [
                [38, 5], [36, 3], [36, 3], [36, 3], [36, 3],
                [36, 3], [36, 3]
            ];
            break;
        default:
            return undefined;
    }
    return points[clamp(floor(_frame), 0, array_length(points) - 1)];
}
