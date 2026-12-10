enum CorpiusPose {
    Idle,
    Walk,
    Windup,
    Sweep,
    Recover
}

function boss_corpius_init() {
    boss_pose = CorpiusPose.Idle;
    boss_pose_steps = 36;
    boss_direction = -1;
    var edge_margin = min(150, room_width * 0.5);
    arena_left = min(x, edge_margin);
    arena_right = max(x, room_width - edge_margin);
    activation_range = 300;
    arena_terrain = [obj_test_solid, obj_test_ramp];
    encounter_active = false;
    boss_defeated = false;
    victory_steps = 0;
    sweep_near = 94;
    sweep_blade_start = 168;
    sweep_far = 235;
    walk_distance = 0;
    walk_moving = false;
    walk_sprites = [spr_corpius_walk, spr_corpius_walk_02, spr_corpius_walk_03, spr_corpius_walk_04];
    boss_max_hp = 120;
    boss_hp = boss_max_hp;
    player_hp = 100;
    player_hurt_steps = 0;
    sweep_connected = false;
    impact_steps = 0;
    impact_x = x;
    impact_y = y;
    impact_blocked = false;
}

function boss_corpius_blocks_player_input() {
    var boss = instance_find(obj_boss_corpius, 0);
    return boss != noone && (boss.player_hp <= 0
        || (room == rm_corpius_test && boss.boss_defeated));
}

function boss_corpius_step() {
    if ((room == rm_corpius_test || player_hp <= 0) && keyboard_check_pressed(ord("R"))) {
        room_restart();
        return;
    }
    impact_steps = max(0, impact_steps - 1);
    player_hurt_steps = max(0, player_hurt_steps - 1);
    victory_steps = max(0, victory_steps - 1);
    if (boss_defeated || player_hp <= 0) {
        return;
    }

    var player = instance_find(obj_player, 0);
    if (!encounter_active) {
        if (player == noone || abs((player.bbox_left + player.bbox_right) * 0.5 - x) > activation_range
            || abs(player.bbox_bottom - y) > 96) {
            return;
        }
        encounter_active = true;
    }
    if (player != noone && player.y > room_height + 32) {
        player_hp = 0;
        return;
    }

    if (boss_pose == CorpiusPose.Walk) {
        boss_corpius_approach(player);
        return;
    }

    if (boss_pose == CorpiusPose.Sweep) {
        boss_corpius_check_sweep();
    }
    boss_pose_steps--;
    if (boss_pose_steps > 0) {
        return;
    }

    switch (boss_pose) {
        case CorpiusPose.Idle:
            boss_pose = CorpiusPose.Walk;
            walk_distance = 0;
            break;
        case CorpiusPose.Windup:
            boss_pose = CorpiusPose.Sweep;
            boss_pose_steps = 14;
            sweep_connected = false;
            audio_play_sound(snd_corpius_sweep, 2, false);
            break;
        case CorpiusPose.Sweep:
            boss_pose = CorpiusPose.Recover;
            boss_pose_steps = 62;
            break;
        case CorpiusPose.Recover:
            boss_pose = CorpiusPose.Idle;
            boss_pose_steps = 36;
            break;
    }
}

function boss_corpius_approach(_player) {
    walk_moving = false;
    if (_player == noone) {
        return;
    }

    var offset = (_player.bbox_left + _player.bbox_right) * 0.5 - x;
    var distance = abs(offset);
    if (distance > 8) {
        boss_direction = sign(offset);
    }

    var minimum_distance = sweep_near + 20;
    var maximum_distance = sweep_far - 25;
    var move_direction = 0;
    if (distance > maximum_distance) {
        move_direction = boss_direction;
    } else if (distance < minimum_distance) {
        // Make space to telegraph the attack if the player is underneath.
        move_direction = -boss_direction;
    }

    var next_x = clamp(x + move_direction * 1.3, arena_left, arena_right);
    if (next_x != x) {
        var leading_edge = move_direction * (move_direction == boss_direction ? 146 : 20);
        if (collision_point(next_x, y + 1, arena_terrain, true, true) == noone
            || collision_line(x + leading_edge, y - 35, next_x + leading_edge, y - 35,
                arena_terrain, true, true) != noone) {
            next_x = x;
        }
    }
    var in_sweep_range = distance >= minimum_distance && distance <= maximum_distance;
    var backed_into_wall = move_direction == -boss_direction && next_x == x;
    if (_player.bbox_bottom >= y - 28
        && (in_sweep_range || (backed_into_wall && distance >= sweep_near))) {
        // Facing is only updated while approaching, so the windup commits to this side.
        boss_pose = CorpiusPose.Windup;
        boss_pose_steps = 54;
        audio_play_sound(snd_corpius_windup, 2, false);
        return;
    }

    walk_moving = next_x != x;
    walk_distance += abs(next_x - x);
    x = next_x;
}

function boss_corpius_check_sweep() {
    if (sweep_connected || player_hurt_steps > 0) {
        return;
    }

    // The wide blade reaches slightly higher than the shaft near the ground.
    if (boss_corpius_sweep_touches_player(sweep_blade_start, sweep_far, 25)
        || boss_corpius_sweep_touches_player(sweep_near, sweep_blade_start, 16)) {
        player_hp = max(0, player_hp - 25);
        player_hurt_steps = 45;
        sweep_connected = true;
    }
}

function boss_corpius_sweep_touches_player(_near, _far, _height) {
    var near_x = x + boss_direction * _near;
    var far_x = x + boss_direction * _far;
    var player = collision_rectangle(min(near_x, far_x), y - _height,
        max(near_x, far_x), y - 1, obj_player, false, true);
    return player != noone && collision_line(x, y - _height * 0.5,
        (player.bbox_left + player.bbox_right) * 0.5, y - _height * 0.5,
        arena_terrain, true, true) == noone;
}

function boss_corpius_projectile_hit(_hit_x, _hit_y, _damage) {
    if (!encounter_active || boss_defeated || player_hp <= 0) {
        return false;
    }
    var forward = (_hit_x - x) * boss_direction;
    if (!point_in_rectangle(forward, _hit_y - y, 16, -96, 151, -1)) {
        return false;
    }

    impact_steps = 10;
    impact_x = _hit_x;
    impact_y = _hit_y;
    impact_blocked = boss_pose != CorpiusPose.Recover;
    if (!impact_blocked) {
        boss_hp = max(0, boss_hp - _damage);
        if (boss_hp == 0) {
            boss_defeated = true;
            victory_steps = 120;
            boss_pose = CorpiusPose.Idle;
        }
    }
    return true;
}

function boss_corpius_draw() {
    var pose_sprite = spr_corpius_idle;
    switch (boss_pose) {
        case CorpiusPose.Walk:
            if (walk_moving) {
                var pose_index = floor(walk_distance / 10) mod array_length(walk_sprites);
                pose_sprite = walk_sprites[pose_index];
            }
            break;
        case CorpiusPose.Windup:
            pose_sprite = spr_corpius_windup;
            break;
        case CorpiusPose.Sweep:
            pose_sprite = spr_corpius_sweep;
            break;
    }

    // The source poses all face left.
    var reach = boss_pose == CorpiusPose.Sweep ? sweep_far : 162;
    var pose_scale = reach / (sprite_get_xoffset(pose_sprite) - sprite_get_bbox_left(pose_sprite));
    var tint = boss_pose == CorpiusPose.Recover ? make_colour_rgb(255, 212, 140) : c_white;
    if (boss_pose == CorpiusPose.Windup) {
        tint = merge_colour(c_white, c_aqua, 0.30);
    }
    if (impact_steps > 6 && !impact_blocked) {
        tint = make_colour_rgb(255, 100, 75);
    }
    draw_sprite_ext(pose_sprite, 0, x, y, -boss_direction * pose_scale, pose_scale, 0, tint, boss_hp > 0 ? 1 : 0.45);

    var previous_colour = draw_get_colour();
    if (impact_steps > 0) {
        var radius = 3 + (10 - impact_steps) * 1.5;
        draw_set_colour(impact_blocked ? c_aqua : c_yellow);
        if (impact_blocked) {
            draw_circle(impact_x, impact_y, radius, true);
        } else {
            draw_line(impact_x - radius, impact_y, impact_x + radius, impact_y);
            draw_line(impact_x, impact_y - radius, impact_x, impact_y + radius);
        }
    }
    if (player_hurt_steps > 36) {
        var player = instance_find(obj_player, 0);
        if (player != noone) {
            draw_set_colour(c_red);
            draw_circle((player.bbox_left + player.bbox_right) * 0.5,
                (player.bbox_top + player.bbox_bottom) * 0.5, 20, true);
        }
    }
    draw_set_colour(previous_colour);
}

function boss_corpius_draw_hud() {
    if (!encounter_active || (boss_defeated && room != rm_corpius_test && victory_steps == 0)) {
        return;
    }

    var previous_colour = draw_get_colour();
    var previous_alpha = draw_get_alpha();
    var hud_right = display_get_gui_width() - 158;
    draw_set_colour(player_hurt_steps > 0 ? c_red : c_white);
    draw_text(hud_right, 44, "Vida: " + string(player_hp) + "/100");
    draw_set_colour(c_white);
    draw_text(hud_right, 20, "Corpius: " + string(boss_hp) + "/" + string(boss_max_hp));
    var centre_x = display_get_gui_width() * 0.5;
    if (boss_defeated || player_hp <= 0) {
        var centre_y = display_get_gui_height() * 0.48;
        var title = player_hp <= 0 ? "Derrota" : "Corpius derrotado";
        var hint = player_hp <= 0 || room == rm_corpius_test
            ? "R  Reintentar     Esc  Menú" : "Continúa por el nivel";
        draw_set_alpha(0.9);
        draw_set_colour(make_colour_rgb(12, 17, 33));
        draw_rectangle(centre_x - 220, centre_y - 55, centre_x + 220, centre_y + 55, false);
        draw_set_alpha(1);
        draw_set_colour(player_hp <= 0 ? c_red : c_yellow);
        draw_text_transformed(centre_x - string_width(title), centre_y - 33, title, 2, 2, 0);
        draw_set_colour(c_white);
        draw_text(centre_x - string_width(hint) * 0.5, centre_y + 15, hint);
    } else if (boss_pose == CorpiusPose.Recover) {
        var hint = "Corpius vulnerable";
        draw_text(centre_x - string_width(hint) * 0.5, 72, hint);
    }
    draw_set_alpha(previous_alpha);
    draw_set_colour(previous_colour);
}
