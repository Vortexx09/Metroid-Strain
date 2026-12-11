enum PlayerJumpKind {
    None,
    Upright,
    Spin,
    Wall,
    Grab
}

function terrain_collision_get() {
    var _layer = layer_get_id("Tiles_Collision");
    if (_layer == -1) {
        return [obj_breakable_block];
    }
    var _map = layer_tilemap_get_id(_layer);
    return _map == -1 ? [obj_breakable_block] : [_map, obj_breakable_block];
}

function player_movement_door_entry(_door, _terrain) {
    var body_center_x = (bbox_left + bbox_right) * 0.5 - x;
    var body_center_y = (bbox_top + bbox_bottom) * 0.5 - y;
    var door_sprite = _door.sprite_index;
    var door_center_x = _door.x + sprite_get_width(door_sprite) * 0.5 - sprite_get_xoffset(door_sprite);
    var door_center_y = _door.y + sprite_get_height(door_sprite) * 0.5 - sprite_get_yoffset(door_sprite);
    var entry_x = round(door_center_x + _door.arrival_side * 16 - body_center_x);
    var entry_y = round(door_center_y - body_center_y);
    if (array_length(_terrain) == 0) {
        return { x: entry_x, y: entry_y, grounded: false };
    }

    // Una puerta colocada cerca del piso puede dejar la posición estimada unos píxeles dentro de él.
    if (place_meeting(entry_x, entry_y, _terrain)) {
        for (var lift = 1; lift <= 16; lift++) {
            if (!place_meeting(entry_x, entry_y - lift, _terrain)) {
                return { x: entry_x, y: entry_y - lift, grounded: true };
            }
        }
        while (entry_y < room_height && place_meeting(entry_x, entry_y, _terrain)) {
            entry_y++;
        }
        if (entry_y >= room_height) {
            return undefined;
        }
    }

    for (var floor_y = entry_y; floor_y < room_height; floor_y++) {
        if (place_meeting(entry_x, floor_y + 1, _terrain)) {
            return { x: entry_x, y: floor_y, grounded: true };
        }
    }
    return { x: entry_x, y: entry_y, grounded: false };
}

function terrain_collision_is_floor_slope(_terrain, _x, _y) {
    if (array_length(_terrain) < 2) {
        return false;
    }
    var _data = tilemap_get_at_pixel(_terrain[0], _x, _y);
    if (_data == -1) {
        return false;
    }
    var _tile = tile_get_index(_data);
    return _tile >= 9 && _tile <= 14;
}

function player_movement_init() {
    move_speed = 2.5;
    ground_startup_time = 0.06;
    ground_startup_speed = 0.28;
    ground_startup_friction = 0.1;
    ground_acceleration_per_step = 0.75;
    air_acceleration_per_step = 0.25;
    ground_friction = 0.5;
    run_jump_move_speed = 2;
    idle_jump_move_speed = 1.5;
    move_turn_delay = 0.1;
    move_start_delay = 0;
    held_move_direction = 0;
    move_hold_time = 0;
    horizontal_speed = 0;
    horizontal_remainder = 0;
    ground_run_started = false;
    ground_contact = false;
    crouching = false;
    crouch_move_direction = 0;
    crouch_move_time = 0;
    crouch_exit_delay = 0.25;
    foot_anchor_side = 0;
    // Alcance del pie trasero por fuera de la máscara del torso.
    foot_overhang = 3;
    foot_anchor_y = y;
    jump_height = 72;
    jump_speed = 6.13;
    wall_jump_vertical_speed = 5.42;
    gravity_per_step = 0.25;
    apex_hold_duration = 3;
    apex_hold_steps = 0;
    terminal_speed = 10.5;
    wall_jump_duration = 7;
    wall_jump_combo_steps = 6;
    wall_jump_contact_side = 0;
    wall_jump_jump_buffer = 0;
    wall_jump_away_buffer = 0;
    wall_jump_steps = 0;
    wall_jump_direction = 0;
    vertical_speed = 0;
    vertical_remainder = 0;
    jump_start_y = y;
    fall_start_y = y;
    facing_right = true;
    spin_jump = false;
    hanging = false;
    climbing = false;
    wall_jump_ready = false;
    climb_x = x;
    climb_y = y;
    ledge_grab_min_offset = -2;
    ledge_grab_max_offset = 16;
    ledge_grab_reach = 2;
    ledge_hang_offset = 8;
    ledge_drop_clear_y = undefined;
    hurt_knockback_steps = 0;
    hurt_knockback_airborne = false;
    hurt_flash_steps = 0;
}

function player_movement_take_hit() {
    hurt_knockback_steps = 12;
    hurt_knockback_airborne = true;
    hurt_flash_steps = 24;
    horizontal_speed = facing_right ? -3.5 : 3.5;
    vertical_speed = -3;
    horizontal_remainder = 0;
    vertical_remainder = 0;
    jump_start_y = y;
    fall_start_y = y;
    apex_hold_steps = 0;
    foot_anchor_side = 0;
    ground_contact = false;
    ground_run_started = false;
    crouching = false;
    spin_jump = false;
    hanging = false;
    climbing = false;
    wall_aiming = false;
    wall_last_aim = undefined;
    wall_jump_ready = false;
    wall_jump_steps = 0;
    ledge_drop_clear_y = undefined;
    room_transition_finish_ascent = false;
    player_movement_wall_jump_combo(0, 0, false);
}

function player_movement_try_start_climb(_direction, _terrain) {
    var _ledge_y = bbox_top + ledge_hang_offset;
    var _estimated_y = y + _ledge_y - bbox_bottom;
    var _stand_y = undefined;

    // Usa la posición que realmente toca el piso al sondear un píxel hacia abajo.
    for (var _candidate_y = _estimated_y - 2; _candidate_y <= _estimated_y + 1; _candidate_y++) {
        if (!place_meeting(climb_x, _candidate_y, _terrain)
            && place_meeting(climb_x, _candidate_y + 1, _terrain)) {
            _stand_y = _candidate_y;
            break;
        }
    }
    if (is_undefined(_stand_y)) {
        return false;
    }

    // Comprueba la subida y después el paso por encima del borde.
    for (var _check_y = y; _check_y >= _stand_y; _check_y--) {
        if (place_meeting(x, _check_y, _terrain)) {
            return false;
        }
    }
    for (var _offset = 1; _offset <= abs(climb_x - x); _offset++) {
        if (place_meeting(x + _direction * _offset, _stand_y, _terrain)) {
            return false;
        }
    }
    climb_y = _stand_y;
    climbing = true;
    return true;
}

function player_movement_finish_climb() {
    climbing = false;
    var _terrain = terrain_collision_get();
    if (place_meeting(climb_x, climb_y, _terrain) || !place_meeting(climb_x, climb_y + 1, _terrain)) {
        return false;
    }
    x = climb_x;
    y = climb_y;
    ground_contact = true;
    foot_anchor_side = 0;
    hanging = false;
    return true;
}

function player_movement_foot_has_support(_direction, _terrain) {
    var _edge_x = _direction < 0 ? bbox_left : bbox_right;
    // Con las colisiones modernas, bbox_bottom ya marca el límite inferior.
    // Muestrea el centro de la primera fila fuera de la máscara.
    var _floor_y = bbox_bottom + 0.5;
    for (var _offset = 1; _offset <= foot_overhang; _offset++) {
        var _sample_x = _edge_x + _direction * (_offset - 0.5);
        if (position_meeting(_sample_x, _floor_y, _terrain)
            && !position_meeting(_sample_x, _floor_y - 1, _terrain)) {
            return true;
        }
    }
    return false;
}

function player_movement_has_foot_anchor(_terrain) {
    return foot_anchor_side != 0 && y == foot_anchor_y
        && player_movement_foot_has_support(foot_anchor_side, _terrain);
}

function player_movement_try_grab_ledge(_direction, _terrain) {
    var _side_x = _direction > 0 ? bbox_right : bbox_left;
    var _top_y = bbox_top + ledge_grab_min_offset;
    var _bottom_y = bbox_top + ledge_grab_max_offset;
    if (place_meeting(x, y + 1, _terrain)) {
        return false;
    }

    // Busca una transición de aire a sólido, aunque la pared esté hecha de bloques apilados.
    var _ledge_x = undefined;
    var _ledge_y = undefined;
    for (var _reach = 0; _reach <= ledge_grab_reach && is_undefined(_ledge_y); _reach++) {
        var _probe_x = _side_x + _direction * _reach;
        var _solid_above = position_meeting(_probe_x, _top_y - 1, _terrain);
        for (var _probe_y = _top_y; _probe_y <= _bottom_y; _probe_y++) {
            if (!_solid_above && position_meeting(_probe_x, _probe_y, _terrain)) {
                _ledge_x = _probe_x;
                _ledge_y = _probe_y;
                break;
            }
            _solid_above = position_meeting(_probe_x, _probe_y, _terrain);
        }
    }
    if (is_undefined(_ledge_y)) {
        return false;
    }

    var _hang_y = y + _ledge_y - bbox_top - ledge_hang_offset;
    var _back_x = _direction > 0 ? bbox_left : bbox_right;
    var _stand_x = x + _ledge_x - _back_x;

    // La sonda da alcance de captura. El anclaje final queda a un paso de colisionar.
    var _hang_x = x;
    while (abs(_hang_x - x) <= ledge_grab_reach
        && !place_meeting(_hang_x + _direction, _hang_y, _terrain)) {
        _hang_x += _direction;
    }
    if (abs(_hang_x - x) > ledge_grab_reach || place_meeting(_hang_x, _hang_y, _terrain)
        || !place_meeting(_hang_x + _direction, _hang_y, _terrain)) {
        return false;
    }

    x = _hang_x;
    y = _hang_y;
    climb_x = _stand_x;
    facing_right = _direction > 0;
    vertical_speed = 0;
    vertical_remainder = 0;
    horizontal_speed = 0;
    horizontal_remainder = 0;
    spin_jump = false;
    wall_jump_steps = 0;
    ground_contact = false;
    foot_anchor_side = 0;
    wall_jump_ready = false;
    hanging = true;
    return true;
}

function player_movement_wall_jump_combo(_wall_side, _input_direction, _jump_pressed) {
    if (_wall_side != wall_jump_contact_side) {
        wall_jump_contact_side = _wall_side;
        wall_jump_jump_buffer = 0;
        wall_jump_away_buffer = 0;
    }
    if (_wall_side == 0) {
        return false;
    }

    wall_jump_jump_buffer = max(0, wall_jump_jump_buffer - 1);
    wall_jump_away_buffer = max(0, wall_jump_away_buffer - 1);
    if (_jump_pressed) {
        wall_jump_jump_buffer = wall_jump_combo_steps + 1;
    }
    if (_input_direction == -_wall_side && keyboard_check_pressed(_wall_side > 0 ? vk_left : vk_right)) {
        wall_jump_away_buffer = wall_jump_combo_steps + 1;
    }
    return wall_jump_jump_buffer > 0 && wall_jump_away_buffer > 0;
}

function player_movement_start_wall_jump(_wall_side) {
    hanging = false;
    wall_jump_ready = false;
    wall_jump_contact_side = 0;
    wall_jump_jump_buffer = 0;
    wall_jump_away_buffer = 0;
    wall_jump_direction = -_wall_side;
    wall_jump_steps = wall_jump_duration;
    vertical_speed = -wall_jump_vertical_speed;
    jump_start_y = y;
    fall_start_y = y;
    horizontal_remainder = 0;
    vertical_remainder = 0;
    apex_hold_steps = 0;
    spin_jump = true;
}

function player_movement_step(_fire_pressed, _knockback = false, _scripted_direction = undefined) {
    var jump_kind = PlayerJumpKind.None;
    var read_input = !_knockback && is_undefined(_scripted_direction);
    var move_left = read_input && keyboard_check(vk_left);
    var move_right = read_input && keyboard_check(vk_right);
    var up_pressed = read_input && keyboard_check_pressed(ord("W"));
    var space_pressed = read_input && keyboard_check_pressed(vk_space);
    var jump_pressed = space_pressed || up_pressed;
    var jump_held = _knockback || (read_input && (keyboard_check(vk_space) || keyboard_check(ord("W"))));
    if (jump_held || vertical_speed >= 0) {
        room_transition_finish_ascent = false;
    }
    jump_held = jump_held || room_transition_finish_ascent;
    var input_direction = is_undefined(_scripted_direction) ? move_right - move_left : _scripted_direction;
    var horizontal_step = input_direction;
    var terrain = terrain_collision_get();

    if (hanging) {
        player_movement_wall_jump_combo(0, 0, false);
        var toward_ledge = facing_right ? 1 : -1;
        var grab_jump_pressed = jump_pressed && input_direction == -toward_ledge;
        if (climbing || (wall_aiming && !grab_jump_pressed)) {
            return undefined;
        }
        if (!wall_aiming && keyboard_check_pressed(vk_down)) {
            hanging = false;
            wall_jump_ready = false;
            // El borde queda fuera de la sonda tras caer más allá de su extremo superior.
            ledge_drop_clear_y = y + ledge_hang_offset - ledge_grab_min_offset;
        } else {
            wall_jump_ready = input_direction == -toward_ledge;
            var climb_pressed = !wall_aiming && (keyboard_check_pressed(vk_up)
                || (jump_pressed && input_direction == toward_ledge));
            if (climb_pressed) {
                player_movement_try_start_climb(toward_ledge, terrain);
                return undefined;
            }
            if (!grab_jump_pressed) {
                return undefined;
            }

            wall_aiming = false;
            player_movement_start_wall_jump(toward_ledge);
            jump_kind = PlayerJumpKind.Grab;
        }
        jump_pressed = false;
    }

    var following_ground = vertical_speed >= 0
        && (place_meeting(x, y + 1, terrain) || (ground_contact && player_movement_has_foot_anchor(terrain)));
    if (!following_ground) {
        crouching = false;
    } else if (read_input && keyboard_check_pressed(ord("C"))) {
        crouching = !crouching;
        if (crouching) {
            horizontal_speed = 0;
            horizontal_remainder = 0;
            ground_run_started = false;
        }
    }
    if (crouching && jump_pressed) {
        crouching = false;
    }
    if (crouching) {
        if (input_direction != crouch_move_direction) {
            crouch_move_direction = input_direction;
            crouch_move_time = 0;
        }
        if (input_direction != 0) {
            facing_right = input_direction > 0;
            crouch_move_time += delta_time / 1000000;
            crouching = crouch_move_time < crouch_exit_delay;
        }
    }
    if (crouching) {
        input_direction = 0;
        jump_pressed = false;
    } else {
        crouch_move_direction = 0;
        crouch_move_time = 0;
    }
    var started_grounded = following_ground;
    if (following_ground) {
        jump_start_y = y;
        fall_start_y = y;
    }
    if (_fire_pressed && !following_ground && spin_jump && jump_kind != PlayerJumpKind.Grab) {
        spin_jump = false;
        wall_jump_steps = 0;
        horizontal_remainder = 0;
    }

    if (following_ground || !spin_jump || animator.state != PlayerAnimationState.RunJump) {
        player_movement_wall_jump_combo(0, 0, false);
    } else if (wall_jump_steps == 0) {
        var wall_side = wall_jump_contact_side;
        if (wall_side == 0 || (!place_meeting(x + wall_side, y, terrain) && wall_jump_away_buffer <= 1)) {
            var facing_side = facing_right ? 1 : -1;
            wall_side = place_meeting(x + facing_side, y, terrain) ? facing_side : 0;
        }

        if (player_movement_wall_jump_combo(wall_side, input_direction, jump_pressed)) {
            player_movement_start_wall_jump(wall_side);
            jump_kind = PlayerJumpKind.Wall;
            jump_pressed = false;
        }
    }

    var air_move_speed = spin_jump ? run_jump_move_speed : idle_jump_move_speed;
    var ground_motion = false;
    var look_direction = input_direction;
    var direction_changed = input_direction != held_move_direction;
    if (direction_changed) {
        held_move_direction = input_direction;
        move_hold_time = 0;
        move_start_delay = 0;
        ground_run_started = false;
    } else if (following_ground && input_direction != 0) {
        move_hold_time = min(move_hold_time + delta_time / 1000000, move_turn_delay + ground_startup_time);
    }

    if (_knockback) {
        horizontal_speed = sign(horizontal_speed) * max(0, abs(horizontal_speed) - 0.3);
    } else if (wall_jump_steps > 0) {
        look_direction = wall_jump_direction;
        horizontal_speed = wall_jump_direction * run_jump_move_speed;
        wall_jump_steps--;
    } else if (following_ground) {
        if (input_direction != 0 && facing_right != (input_direction > 0)) {
            horizontal_speed = 0;
            move_hold_time = 0;
            move_start_delay = move_turn_delay;
            horizontal_remainder = 0;
            ground_run_started = false;
        } else if (input_direction == 0) {
            var speed_limit = jump_pressed ? idle_jump_move_speed : move_speed;
            var braking = abs(horizontal_speed) <= ground_startup_speed ? ground_startup_friction : ground_friction;
            horizontal_speed = sign(horizontal_speed) * max(0, min(abs(horizontal_speed), speed_limit) - braking);
            if (horizontal_speed == 0) {
                horizontal_remainder = 0;
            }
            ground_motion = horizontal_speed != 0;
        } else if (move_hold_time >= move_start_delay) {
            var speed_limit = jump_pressed ? run_jump_move_speed : move_speed;
            var starting = move_hold_time < move_start_delay + ground_startup_time;
            var acceleration = starting ? ground_startup_speed : ground_acceleration_per_step;
            if (starting) {
                speed_limit = ground_startup_speed;
            }
            horizontal_speed = clamp(horizontal_speed + input_direction * acceleration, -speed_limit, speed_limit);
            ground_motion = true;
        }
    } else if (spin_jump && input_direction != 0) {
        if (sign(horizontal_speed) != input_direction) {
            horizontal_remainder = 0;
        }
        horizontal_speed = input_direction * run_jump_move_speed;
    } else if (input_direction != 0) {
        horizontal_speed = clamp(horizontal_speed + input_direction * air_acceleration_per_step, -air_move_speed, air_move_speed);
    } else if (spin_jump) {
        horizontal_speed = clamp(horizontal_speed, -air_move_speed, air_move_speed);
    } else {
        horizontal_speed = 0;
        horizontal_remainder = 0;
    }

    if (look_direction != 0) {
        facing_right = look_direction > 0;
    }

    var start_x = x;
    var horizontal_total = horizontal_speed + horizontal_remainder;
    // En suelo, redondea al píxel más cercano y conserva la diferencia para el siguiente paso.
    var horizontal_pixels = following_ground ? floor(horizontal_total + 0.5) : sign(horizontal_total) * floor(abs(horizontal_total));
    horizontal_step = sign(horizontal_pixels);
    horizontal_remainder = horizontal_total - horizontal_pixels;
    horizontal_pixels = abs(horizontal_pixels);
    repeat (horizontal_pixels) {
        var next_x = x + horizontal_step;
        var front_x = horizontal_step > 0 ? bbox_right - 0.5 : bbox_left + 0.5;
        var next_front_x = front_x + horizontal_step;
        if (place_meeting(next_x, y, terrain)) {
            var can_step_up = following_ground
                && terrain_collision_is_floor_slope(terrain, next_front_x, bbox_bottom - 0.5)
                && !place_meeting(next_x, y - 1, terrain);
            if (!can_step_up) {
                // En el aire, la pared bloquea el avance sin consumir el impulso de la voltereta.
                if (following_ground || !spin_jump) {
                    horizontal_speed = 0;
                }
                horizontal_remainder = 0;
                wall_jump_steps = 0;
                break;
            }
            y--;
        } else if (following_ground && !place_meeting(next_x, y + 1, terrain)
            && (terrain_collision_is_floor_slope(terrain, front_x, bbox_bottom + 0.5)
                || terrain_collision_is_floor_slope(terrain, next_front_x, bbox_bottom + 1.5))
            && place_meeting(next_x, y + 2, terrain)) {
            y++;
        }
        x = next_x;
        foot_anchor_side = 0;
        if (following_ground && !place_meeting(x, y + 1, terrain)) {
            var rear_side = facing_right ? -1 : 1;
            if (player_movement_foot_has_support(rear_side, terrain)) {
                foot_anchor_side = rear_side;
                foot_anchor_y = y;
            } else {
                following_ground = false;
                if (!jump_pressed) {
                    // Entra al hueco antes de consumir los píxeles horizontales restantes.
                    y++;
                    horizontal_remainder = 0;
                    break;
                }
            }
        }
    }

    var moved_horizontally = x != start_x;
    // Conserva la carrera si el siguiente píxel todavía se está acumulando.
    ground_run_started = ground_motion
        && (moved_horizontally || (horizontal_pixels == 0 && ground_run_started));

    if (jump_pressed && vertical_speed >= 0
        && (place_meeting(x, y + 1, terrain) || (following_ground && player_movement_has_foot_anchor(terrain)))) {
        spin_jump = input_direction != 0;
        jump_kind = spin_jump ? PlayerJumpKind.Spin : PlayerJumpKind.Upright;
        if (spin_jump) {
            // La voltereta tiene su propio impulso desde el despegue.
            horizontal_speed = input_direction * run_jump_move_speed;
            horizontal_remainder = 0;
        }
        vertical_speed = -jump_speed;
        jump_start_y = y;
        fall_start_y = y;
        vertical_remainder = 0;
        apex_hold_steps = 0;
    }
    // Soltar la tecla termina el ascenso antes de aplicar gravedad.
    if (!jump_held && vertical_speed < 0 && jump_kind != PlayerJumpKind.Wall && jump_kind != PlayerJumpKind.Grab) {
        vertical_speed = 0;
        vertical_remainder = 0;
    }
    if (following_ground && vertical_speed >= 0) {
        // El apoyo lateral sostiene a Samus a la misma altura que el apoyo del torso.
        vertical_speed = 0;
        vertical_remainder = 0;
    } else if (apex_hold_steps > 0) {
        apex_hold_steps--;
    } else {
        var next_vertical_speed = min(vertical_speed + gravity_per_step, terminal_speed);
        if (vertical_speed < 0 && next_vertical_speed >= 0) {
            vertical_speed = 0;
            vertical_remainder = 0;
            apex_hold_steps = apex_hold_duration - 1;
        } else {
            vertical_speed = next_vertical_speed;
        }
    }

    if (following_ground || (!is_undefined(ledge_drop_clear_y) && y > ledge_drop_clear_y)) {
        ledge_drop_clear_y = undefined;
    }
    var can_grab_ledge = read_input && is_undefined(ledge_drop_clear_y) && input_direction != 0 && !following_ground
        && vertical_speed >= 0 && apex_hold_steps == 0;
    if (can_grab_ledge && player_movement_try_grab_ledge(input_direction, terrain)) {
        return undefined;
    }

    vertical_remainder += vertical_speed;
    var vertical_pixels = floor(abs(vertical_remainder));
    var vertical_step = sign(vertical_remainder);
    vertical_remainder -= vertical_pixels * vertical_step;
    repeat (vertical_pixels) {
        // Un salto vertical puede volver al mismo borde a la altura del despegue.
        var blocked = place_meeting(x, y + vertical_step, terrain)
            || (vertical_step > 0 && player_movement_has_foot_anchor(terrain));
        if (blocked) {
            vertical_speed = 0;
            vertical_remainder = 0;
            break;
        }
        y += vertical_step;
        if (can_grab_ledge && vertical_step > 0 && player_movement_try_grab_ledge(input_direction, terrain)) {
            return undefined;
        }
    }
    fall_start_y = min(fall_start_y, y);

    var grounded = vertical_speed >= 0
        && (place_meeting(x, y + 1, terrain) || player_movement_has_foot_anchor(terrain));
    ground_contact = grounded;
    crouching = crouching && grounded;
    if (grounded ? !player_movement_has_foot_anchor(terrain) : y > foot_anchor_y) {
        foot_anchor_side = 0;
    }
    var landed = grounded && !started_grounded;
    if (landed) {
        vertical_speed = 0;
        vertical_remainder = 0;
        horizontal_speed = 0;
        horizontal_remainder = 0;
        ground_run_started = false;
    }
    // -1 al despegar, 0 en el punto más alto y 1 al recorrer la altura del salto en la caída.
    var rise_distance = jump_start_y - fall_start_y;
    var fall_distance = rise_distance > 0 ? rise_distance : jump_height;
    var jump_progress = 0;
    if (vertical_speed < 0) {
        jump_progress = clamp((jump_start_y - y) / jump_height - 1, -1, -0.001);
    } else if (vertical_speed > 0) {
        jump_progress = clamp((y - fall_start_y) / fall_distance, 0.001, 1);
    }
    return {
        grounded: grounded,
        landed: landed,
        moving: !landed && (moved_horizontally || ground_run_started),
        jump_kind: jump_kind,
        jump_progress: jump_progress,
        terrain: terrain
    };
}
