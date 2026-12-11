enum CorpiusPose {
    Idle,
    Walk,
    Retreat,
    Windup,
    Sweep,
    Recover
}

enum CorpiusProjectileHit {
    Miss,
    Blocked,
    Damaged
}

function boss_corpius_init() {
    boss_pose = CorpiusPose.Idle;
    boss_pose_steps = 36;
    boss_idle_frame = 0;
    windup_duration = 54;
    sweep_duration = 14;
    recover_duration = 62;
    image_speed = 0;
    image_angle = 0;
    boss_direction = -1;
    var edge_margin = min(150, room_width * 0.5);
    arena_left = min(x, edge_margin);
    arena_right = max(x, room_width - edge_margin);
    activation_range = 300;
    arena_terrain = terrain_collision_get();
    boss_corpius_snap_to_ground();
    encounter_active = false;
    boss_defeated = false;
    victory_steps = 0;
    var reference_scale = 235 / ((sprite_get_bbox_right(spr_corpius_attack_tail)
        - sprite_get_bbox_left(spr_corpius_attack_tail)) * 0.5);
    boss_geometry_scale_x = abs(image_xscale) / reference_scale;
    boss_geometry_scale_y = abs(image_yscale) / reference_scale;
    sweep_near = 94 * boss_geometry_scale_x;
    sweep_blade_start = 168 * boss_geometry_scale_x;
    sweep_far = 235 * boss_geometry_scale_x;
    walk_distance = 0;
    approach_duration = 120;
    retreat_distance = 0;
    boss_max_hp = 120;
    boss_hp = boss_max_hp;
    player_hp = 100;
    player_hurt_steps = 0;
    sweep_connected = false;
    damage_flash_steps = 0;
    damage_particles = [];
    corpius_cutscene_init();
    boss_corpius_update_sprite();
}

function boss_corpius_snap_to_ground() {
    // The room editor can place the feet slightly above or inside the floor.
    var start_y = round(y);
    var search_direction = collision_point(x, start_y, arena_terrain, true, true) == noone ? 1 : -1;
    for (var offset = 0; offset <= 16; offset++) {
        var ground_y = start_y + offset * search_direction;
        if (collision_point(x, ground_y - 1, arena_terrain, true, true) == noone
            && collision_point(x, ground_y, arena_terrain, true, true) != noone) {
            y = ground_y;
            return;
        }
    }
}

function boss_corpius_blocks_player_input() {
    var boss = instance_find(obj_boss_corpius, 0);
    return boss != noone && (boss.player_hp <= 0
        || (room == asset_get_index("rm_corpius_test") && boss.boss_defeated));
}

function boss_corpius_step() {
    if ((room == asset_get_index("rm_corpius_test") || player_hp <= 0) && keyboard_check_pressed(ord("R"))) {
        room_restart();
        return;
    }
    damage_flash_steps = max(0, damage_flash_steps - 1);
    boss_corpius_update_damage_particles();
    if (corpius_cutscene_step()) {
        return;
    }
    if (boss_pose == CorpiusPose.Idle && !boss_defeated) {
        var idle_frames = sprite_get_number(spr_corpius_idle);
        boss_idle_frame = (boss_idle_frame + sprite_get_speed(spr_corpius_idle) * delta_time / 1000000)
            mod idle_frames;
    }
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

    if (boss_pose == CorpiusPose.Retreat) {
        var next_x = boss_corpius_walk_target(-boss_direction, min(1.3, retreat_distance - walk_distance));
        if (next_x == x) {
            boss_pose = CorpiusPose.Idle;
            boss_pose_steps = 36;
            return;
        }
        walk_distance += abs(next_x - x);
        x = next_x;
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
            if (player == noone) {
                break;
            }
            boss_pose = CorpiusPose.Walk;
            boss_pose_steps = approach_duration;
            walk_distance = 0;
            break;
        case CorpiusPose.Windup:
            boss_pose = CorpiusPose.Sweep;
            boss_pose_steps = sweep_duration;
            sweep_connected = false;
            audio_play_sound(snd_corpius_sweep, 2, false);
            break;
        case CorpiusPose.Sweep:
            boss_pose = CorpiusPose.Recover;
            boss_pose_steps = recover_duration;
            break;
        case CorpiusPose.Recover:
            boss_corpius_begin_retreat();
            break;
    }
}

function boss_corpius_approach(_player) {
    if (_player == noone) {
        boss_pose = CorpiusPose.Idle;
        boss_pose_steps = 36;
        return;
    }

    var offset = (_player.bbox_left + _player.bbox_right) * 0.5 - x;
    var distance = abs(offset);
    if (distance > 8) {
        boss_direction = sign(offset);
    }

    var minimum_distance = sweep_near + 20 * boss_geometry_scale_x;
    var maximum_distance = sweep_far - 25 * boss_geometry_scale_x;
    var move_direction = 0;
    if (distance > maximum_distance) {
        move_direction = boss_direction;
    } else if (distance < minimum_distance) {
        // Make space to telegraph the attack if the player is underneath.
        move_direction = -boss_direction;
    }

    var next_x = boss_corpius_walk_target(move_direction, 1.3);
    var in_sweep_range = distance >= minimum_distance && distance <= maximum_distance;
    var backed_into_wall = move_direction == -boss_direction && next_x == x;
    if (_player.bbox_bottom >= y - 28 * boss_geometry_scale_y
        && (in_sweep_range || (backed_into_wall && distance >= sweep_near))) {
        // Facing is only updated while approaching, so the windup commits to this side.
        boss_pose = CorpiusPose.Windup;
        boss_pose_steps = windup_duration;
        audio_play_sound(snd_corpius_windup, 2, false);
        return;
    }

    // The window keeps counting while waiting for the player to land or clear an obstacle.
    boss_pose_steps--;
    if (boss_pose_steps <= 0) {
        boss_corpius_begin_retreat();
        return;
    }

    walk_distance += abs(next_x - x);
    x = next_x;
}

function boss_corpius_begin_retreat() {
    boss_pose = CorpiusPose.Retreat;
    retreat_distance = irandom_range(48, 96);
    walk_distance = 0;
}

function boss_corpius_walk_target(_direction, _distance) {
    var next_x = clamp(x + _direction * max(0, _distance), arena_left, arena_right);
    if (next_x == x) {
        return x;
    }
    var leading_edge = _direction * (_direction == boss_direction ? 146 : 20) * boss_geometry_scale_x;
    var wall_probe_y = y - 35 * boss_geometry_scale_y;
    if (collision_point(next_x, y + 1, arena_terrain, true, true) == noone
        || collision_line(x + leading_edge, wall_probe_y, next_x + leading_edge, wall_probe_y,
            arena_terrain, true, true) != noone) {
        return x;
    }
    return next_x;
}

function boss_corpius_check_sweep() {
    if (sweep_connected || player_hurt_steps > 0) {
        return;
    }

    // The wide blade reaches slightly higher than the shaft near the ground.
    var player = boss_corpius_sweep_find_player(sweep_blade_start, sweep_far, 25);
    if (player == noone) {
        player = boss_corpius_sweep_find_player(sweep_near, sweep_blade_start, 16);
    }
    if (player != noone) {
        player_hp = max(0, player_hp - 25);
        player_hurt_steps = 45;
        sweep_connected = true;
        with (player) {
            player_movement_take_hit();
        }
    }
}

function boss_corpius_sweep_find_player(_near, _far, _height) {
    _height *= boss_geometry_scale_y;
    var near_x = x + boss_direction * _near;
    var far_x = x + boss_direction * _far;
    var player = collision_rectangle(min(near_x, far_x), y - _height,
        max(near_x, far_x), y - 1, obj_player, false, true);
    return player != noone && collision_line(x, y - _height * 0.5,
        (player.bbox_left + player.bbox_right) * 0.5, y - _height * 0.5,
        arena_terrain, true, true) == noone ? player : noone;
}

function boss_corpius_update_damage_particles() {
    for (var i = array_length(damage_particles) - 1; i >= 0; i--) {
        var particle = damage_particles[i];
        var next_x = particle.x + particle.vx;
        if (collision_line(particle.x, particle.y, next_x, particle.y, arena_terrain, true, true) == noone) {
            particle.x = next_x;
        } else {
            particle.vx *= -0.5;
        }
        particle.vy = min(particle.vy + 0.12, 2.2);
        var next_y = particle.y + particle.vy;
        if (collision_line(particle.x, particle.y, particle.x, next_y, arena_terrain, true, true) == noone) {
            particle.y = next_y;
        } else {
            particle.vy *= -0.5;
            particle.vx *= 0.75;
        }

        particle.frame += sprite_get_speed(particle.sprite) * delta_time / 1000000;
        var frames = sprite_get_number(particle.sprite);
        if (particle.frame >= frames) {
            if (particle.sprite == spr_damage_inflicted_particles) {
                var extra_seconds = (particle.frame - frames) / sprite_get_speed(particle.sprite);
                particle.sprite = spr_damage_inflicted_rocks;
                particle.frame = extra_seconds * sprite_get_speed(particle.sprite);
            } else {
                array_delete(damage_particles, i, 1);
            }
        }
    }
}

function boss_corpius_projectile_hit(_hit_x, _hit_y, _damage) {
    if (!encounter_active || boss_defeated || player_hp <= 0) {
        return CorpiusProjectileHit.Miss;
    }
    if (collision_point(_hit_x, _hit_y, id, true, false) == noone) {
        return CorpiusProjectileHit.Miss;
    }

    if (boss_pose != CorpiusPose.Recover || _damage <= 0) {
        return CorpiusProjectileHit.Blocked;
    }

    damage_flash_steps = 12;
    repeat (irandom_range(2, 3)) {
        array_push(damage_particles, {
            x: _hit_x, y: _hit_y, vx: random_range(-1.2, 1.2), vy: random_range(-0.8, 0.4),
            sprite: spr_damage_inflicted_particles, frame: 0
        });
    }
    boss_hp = max(0, boss_hp - _damage);
    if (boss_hp == 0) {
        boss_defeated = true;
        victory_steps = 120;
        boss_pose = CorpiusPose.Idle;
        if (corpius_scene == CorpiusCutscene.Combat) {
            corpius_cutscene_enter(CorpiusCutscene.Defeat);
        }
        boss_corpius_update_sprite();
    }
    return CorpiusProjectileHit.Damaged;
}

function boss_corpius_attack_frame(_first, _last, _duration) {
    var progress = clamp(1 - boss_pose_steps / _duration, 0, 1);
    return min(_last, _first + floor(progress * (_last - _first + 1)));
}

function boss_corpius_update_sprite() {
    var pose_sprite = spr_corpius_idle;
    var pose_frame = floor(boss_idle_frame);
    switch (boss_pose) {
        case CorpiusPose.Walk:
        case CorpiusPose.Retreat:
            pose_sprite = boss_pose == CorpiusPose.Walk ? spr_corpius_walk_forward : spr_corpius_walk_backward;
            pose_frame = floor(walk_distance / 4) mod sprite_get_number(pose_sprite);
            break;
        case CorpiusPose.Windup:
            pose_sprite = spr_corpius_attack_tail;
            pose_frame = boss_corpius_attack_frame(0, 3, windup_duration);
            break;
        case CorpiusPose.Sweep:
            pose_sprite = spr_corpius_attack_tail;
            pose_frame = boss_corpius_attack_frame(4, 9, sweep_duration);
            break;
        case CorpiusPose.Recover:
            pose_sprite = spr_corpius_attack_tail;
            pose_frame = boss_corpius_attack_frame(10, 14, recover_duration);
            break;
    }

    // The source poses all face left.
    if (corpius_scene == CorpiusCutscene.Reveal) {
        pose_sprite = spr_corpius_intro;
        pose_frame = floor(corpius_scene_time * sprite_get_speed(pose_sprite));
    }
    sprite_index = pose_sprite;
    image_index = min(pose_frame, sprite_get_number(pose_sprite) - 1);
    image_xscale = -boss_direction * abs(image_xscale);
}

function boss_corpius_draw() {
    var tint = boss_pose == CorpiusPose.Recover ? make_colour_rgb(255, 212, 140) : c_white;
    if (boss_pose == CorpiusPose.Windup) {
        tint = merge_colour(c_white, c_aqua, 0.30);
    }
    var alpha = boss_hp > 0 ? 1 : 0.45;
    if (boss_defeated && corpius_scene != CorpiusCutscene.Disabled) {
        var visibility = corpius_scene == CorpiusCutscene.Defeat ? 1 - clamp(corpius_scene_time / 1.6, 0, 1) : 0;
        tint = merge_colour(c_black, tint, visibility);
        alpha = visibility;
    }
    var flash_white = damage_flash_steps > 0 && alpha > 0 && (damage_flash_steps - 1) mod 6 >= 3
        && corpius_scene != CorpiusCutscene.Defeat;
    if (flash_white) {
        shader_set(shd_damage_flash);
    }
    draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, image_angle, tint, alpha);
    if (flash_white) {
        shader_reset();
    }

    var previous_colour = draw_get_colour();
    for (var i = 0; i < array_length(damage_particles); i++) {
        var particle = damage_particles[i];
        var frame = min(floor(particle.frame), sprite_get_number(particle.sprite) - 1);
        draw_sprite(particle.sprite, frame, round(particle.x), round(particle.y));
    }
    draw_set_colour(previous_colour);
}

function boss_corpius_draw_hud() {
    if (corpius_cutscene_active(corpius_scene)) {
        corpius_cutscene_draw_gui();
        return;
    }
    if (!encounter_active || (boss_defeated && room != asset_get_index("rm_corpius_test") && victory_steps == 0)) {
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
        var hint = player_hp <= 0 || room == asset_get_index("rm_corpius_test")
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
