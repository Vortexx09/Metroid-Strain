function player_controller_init() {
    animator = new PlayerAnimator(id);
    animator.update(0, false, true, false, false);
    player_movement_init();
    arrival_cutscene_time = room == rm_area_00_00 ? 0 : -1;
    arrival_fade_duration = 0.65;
    arrival_sprite = spr_samus_standing_r;
    player_shooting_init();
    wall_aiming = false;
    wall_last_aim = undefined;
    pending_shot = undefined;
    player_audio_init();
    beam_sound_init();
}

function player_controller_step() {
    if (arrival_cutscene_time >= 0) {
        arrival_cutscene_time += delta_time / 1000000;
        var standing_duration = sprite_get_number(arrival_sprite) / sprite_get_speed(arrival_sprite);
        if (arrival_cutscene_time < arrival_fade_duration + standing_duration) {
            return;
        }
        arrival_cutscene_time = -1;
        animator.update(1, false, true, false, false);
    }

    if (keyboard_check_pressed(vk_escape)) {
        room_goto(rm_main_menu);
        return;
    }

    hurt_flash_steps = max(0, hurt_flash_steps - 1);
    var input_blocked = boss_corpius_blocks_player_input();
    if (input_blocked) {
        beam_charge_steps = 0;
        missile_charge_steps = 0;
        image_speed = 0;
        beam_sound_charge_update(false);
    }

    if (hurt_knockback_steps > 0 || (input_blocked && hurt_knockback_airborne)) {
        hurt_knockback_steps = max(0, hurt_knockback_steps - 1);
        var recoil = player_movement_step(false, true);
        hurt_knockback_airborne = !recoil.grounded;
        animator.update(facing_right ? 1 : -1, false, recoil.grounded, false,
            false, PlayerIdleAim.Forward, false, recoil.jump_progress, false, false, recoil.landed);
        player_audio_step(recoil);
        return;
    }
    if (input_blocked) {
        return;
    }
    hurt_knockback_airborne = false;

    player_shooting_step();
    var fire_pressed = keyboard_check_pressed(ord("Z"));
    if (hanging && !climbing) {
        if (wall_aiming) {
            if (keyboard_check_pressed(facing_right ? vk_right : vk_left)) {
                wall_aiming = false;
                pending_shot = undefined;
            }
        } else if (fire_pressed) {
            wall_aiming = true;
            wall_jump_ready = false;
            shoot_pose_steps = 0;
        }
    }
    var movement = player_movement_step(fire_pressed);
    // Actualiza la carga también durante el agarre y la escalada.
    var can_shoot = !is_undefined(movement) || wall_aiming;
    var shot = player_shooting_prepare(fire_pressed && can_shoot && is_undefined(pending_shot));
    if (!is_undefined(shot)) {
        pending_shot = shot;
    }
    beam_sound_charge_update(missile_charge_steps >= 8 || beam_charge_steps > beam_charge_delay);

    if (hanging && !climbing && !is_undefined(pending_shot)) {
        wall_aiming = true;
        wall_jump_ready = false;
    }
    if (wall_aiming) {
        var wall_aim = player_shooting_aim(false);
        var away_from_wall = facing_right ? -1 : 1;
        var away_key = facing_right ? vk_left : vk_right;
        var diagonal_input = keyboard_check(away_key)
            && (keyboard_check(vk_up) || keyboard_check(vk_down));
        var horizontal_input = wall_aim.y == 0 && keyboard_check_pressed(away_key);
        // Los sufijos de pared identifican el lado del agarre. El cañón apunta hacia el lado libre.
        if (diagonal_input || horizontal_input || wall_aim.x != 0) {
            wall_aim.x = away_from_wall;
        }
        if (wall_aim.x != 0 || wall_aim.y != 0) {
            wall_last_aim = wall_aim;
        } else if (is_undefined(wall_last_aim)) {
            wall_last_aim = { x: away_from_wall, y: 0 };
        }
        wall_aim = wall_last_aim;
        beam_visual_aim = wall_aim;
        var aim_ready = animator.aim_on_wall(!facing_right, player_controller_aim_style(wall_aim),
            !is_undefined(pending_shot) || shoot_pose_steps > 0);
        if (aim_ready && !is_undefined(pending_shot)) {
            player_shooting_fire(terrain_collision_get(), wall_aim, pending_shot);
            pending_shot = undefined;
            shoot_pose_steps = shoot_pose_duration;
        }
        player_audio_step(movement);
        return;
    }
    wall_last_aim = undefined;
    if (is_undefined(movement)) {
        beam_visual_aim = { x: 0, y: 0 };
        if (climbing) {
            if (animator.climb(!facing_right)) {
                if (player_movement_finish_climb()) {
                    animator.update(facing_right ? 1 : -1, false, true, false, false);
                } else {
                    animator.hang(!facing_right, false);
                }
            }
        } else if (hanging) {
            shoot_pose_steps = 0;
            animator.hang(!facing_right, wall_jump_ready);
        } else {
            animator.update(facing_right ? 1 : -1, false, true, false, false);
        }
        player_audio_step(movement);
        return;
    }

    var charged_shot = undefined;
    if (movement.jump_kind != PlayerJumpKind.Grab) {
        charged_shot = pending_shot;
        pending_shot = undefined;
    }
    var firing_now = !is_undefined(charged_shot);
    if (firing_now) {
        shoot_pose_steps = shoot_pose_duration;
    }
    if (movement.grounded) {
        spin_jump = false;
        wall_jump_steps = 0;
    } else if (firing_now && spin_jump) {
        spin_jump = false;
        wall_jump_steps = 0;
        horizontal_remainder = 0;
    }

    var aim = player_shooting_aim(movement.grounded && movement.moving, !movement.grounded && !spin_jump);
    if (crouching && aim.x == 0) {
        aim.x = facing_right ? 1 : -1;
    }
    beam_visual_aim = aim;
    var look_direction = facing_right ? 1 : -1;
    if (!spin_jump && aim.x != 0) {
        look_direction = aim.x;
        facing_right = aim.x > 0;
    }
    if (crouching) {
        animator.crouch(look_direction, aim.y, shoot_pose_steps > 0, firing_now);
    } else if ((movement.jump_kind == PlayerJumpKind.Wall || movement.jump_kind == PlayerJumpKind.Grab)
        && spin_jump && !movement.grounded) {
        animator.begin_wall_jump(wall_jump_direction, movement.jump_kind == PlayerJumpKind.Grab);
    } else {
        animator.update(look_direction, movement.moving, movement.grounded, shoot_pose_steps > 0,
            false, player_controller_aim_style(aim), spin_jump, movement.jump_progress, fire_pressed, firing_now,
            movement.landed, !missile_selected && beam_charge_steps > beam_charge_delay);
    }
    if (firing_now) {
        player_shooting_fire(movement.terrain, aim, charged_shot);
    }
    player_audio_step(movement);
}

function player_controller_aim_style(_aim) {
    if (_aim.y < 0) {
        return _aim.x == 0 ? PlayerIdleAim.Up : PlayerIdleAim.DiagonalUp;
    }
    if (_aim.y > 0) {
        return _aim.x == 0 ? PlayerIdleAim.Down : PlayerIdleAim.DiagonalDown;
    }
    return PlayerIdleAim.Forward;
}
