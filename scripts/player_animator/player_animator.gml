
enum PlayerAnimationState {
    Idle,
    Run,
    IdleJump,
    RunJump,
    IdleShoot,
    RunShoot,
    WallGrab,
    WallClimb,
    WallJumpReady,
    WallJump,
    WallAim,
    Crouch,
    GrabJump,
    Land
}

enum PlayerIdleAim {
    Forward,
    Up,
    DiagonalUp,
    DiagonalDown,
    Down
}

function PlayerAnimator(_player) constructor {
    player = _player;
    facing_left = false;
    state = PlayerAnimationState.Idle;
    run_shoot_direction = 0;
    was_shooting = false;
    turn_time = 0;
    turn_sprite = undefined;
    wall_frame = 0;
    crouch_frame = 0;
    land_frame = 0;

    // Las filas siguen el orden de PlayerAnimationState. Cada par es izquierda/derecha.
    static sprites = [
        [spr_samus_idle_l, spr_samus_idle_r],
        [spr_samus_run_l, spr_samus_run_r],
        [spr_samus_idlejump_l, spr_samus_idlejump_r],
        [spr_samus_runjump_l, spr_samus_runjump_r],
        [spr_samus_idleshoot_l, spr_samus_idleshoot_r],
        [spr_samus_runshoot_l, spr_samus_runshoot_r]
    ];

    static idle_aim_sprites = [
        [spr_samus_idle_l, spr_samus_idle_r],
        [spr_samus_idle_u_l, spr_samus_idle_u_r],
        [spr_samus_idle_du_l, spr_samus_idle_du_r],
        [spr_samus_idle_dd_l, spr_samus_idle_dd_r],
        [spr_samus_idle_d_l, spr_samus_idle_d_r]
    ];

    static land_aim_sprites = [
        [spr_samus_land_l, spr_samus_land_r],
        [spr_samus_land_u_l, spr_samus_land_u_r],
        [spr_samus_land_du_l, spr_samus_land_du_r],
        [spr_samus_land_dd_l, spr_samus_land_dd_r],
        [spr_samus_land_d_l, spr_samus_land_d_r]
    ];

    static idle_jump_aim_sprites = [
        [spr_samus_idlejump_l, spr_samus_idlejump_r],
        [spr_samus_idlejump_u_l, spr_samus_idlejump_u_r],
        [spr_samus_idlejump_du_l, spr_samus_idlejump_du_r],
        [spr_samus_idlejump_dd_l, spr_samus_idlejump_dd_r],
        [spr_samus_idlejump_d_l, spr_samus_idlejump_d_r]
    ];

    static idle_shoot_aim_sprites = [
        [spr_samus_idleshoot_l, spr_samus_idleshoot_r],
        [spr_samus_idleshoot_u_l, spr_samus_idleshoot_u_r],
        [spr_samus_idleshoot_du_l, spr_samus_idleshoot_du_r],
        [spr_samus_idleshoot_dd_l, spr_samus_idleshoot_dd_r],
        [spr_samus_idleshoot_d_l, spr_samus_idleshoot_d_r]
    ];

    static run_shoot_up_sprites = [spr_samus_runshoot_du_l, spr_samus_runshoot_du_r];
    static run_shoot_down_sprites = [spr_samus_runshoot_dd_l, spr_samus_runshoot_dd_r];
    static wall_aim_sprites = [
        [spr_samus_wallidle_l, spr_samus_wallidle_r],
        [spr_samus_wallidle_u_l, spr_samus_wallidle_u_r],
        [spr_samus_wallidle_du_l, spr_samus_wallidle_du_r],
        [spr_samus_wallidle_dd_l, spr_samus_wallidle_dd_r],
        [spr_samus_wallidle_d_l, spr_samus_wallidle_d_r]
    ];
    static wall_shoot_sprites = [
        [spr_samus_wallshoot_l, spr_samus_wallshoot_r],
        [spr_samus_wallshoot_u_l, spr_samus_wallshoot_u_r],
        [spr_samus_wallshoot_du_l, spr_samus_wallshoot_du_r],
        [spr_samus_wallshoot_dd_l, spr_samus_wallshoot_dd_r],
        [spr_samus_wallshoot_d_l, spr_samus_wallshoot_d_r]
    ];

    static crouch_idle_sprites = [
        [spr_samus_crouchidle_l, spr_samus_crouchidle_r],
        [spr_samus_crouchidle_du_l, spr_samus_crouchidle_du_r],
        [spr_samus_crouchidle_dd_l, spr_samus_crouchidle_dd_r]
    ];
    static crouch_shoot_sprites = [
        [spr_samus_crouchshoot_l, spr_samus_crouchshoot_r],
        [spr_samus_crouchshoot_du_l, spr_samus_crouchshoot_du_r],
        [spr_samus_crouchshoot_dd_l, spr_samus_crouchshoot_dd_r]
    ];

    static play = function(_sprite, _frame, _manual = false) {
        player.sprite_index = _sprite;
        player.image_speed = _manual ? 0 : 1;
        player.image_index = _frame;
    };

    static crouch = function(_direction, _aim_y, _shooting, _firing_now) {
        var _turned = state == PlayerAnimationState.Crouch && facing_left != (_direction < 0);
        facing_left = _direction < 0;
        turn_time = 0;
        was_shooting = _shooting;
        run_shoot_direction = 0;
        var _aim = _aim_y < 0 ? 1 : (_aim_y > 0 ? 2 : 0);
        var _side = facing_left ? 0 : 1;
        var _sprite = crouch_idle_sprites[_aim][_side];
        var _last_frame = sprite_get_number(_sprite) - 1;
        if (state != PlayerAnimationState.Crouch) {
            state = PlayerAnimationState.Crouch;
            crouch_frame = 2;
        } else if (_turned) {
            crouch_frame = 0;
        } else if (!_firing_now) {
            crouch_frame = min(2, crouch_frame + sprite_get_speed(_sprite) * delta_time / 1000000);
        }
        if (_firing_now || (_shooting && crouch_frame >= _last_frame)) {
            play(crouch_shoot_sprites[_aim][_side], 0, true);
        } else {
            play(_sprite, min(floor(crouch_frame), _last_frame), true);
        }
    };

    static hang = function(_facing_left, _preparing_jump) {
        facing_left = _facing_left;
        turn_time = 0;
        if (_preparing_jump) {
            state = PlayerAnimationState.WallJumpReady;
            play(facing_left ? spr_samus_walljump_l : spr_samus_walljump_r, 0, true);
            return;
        }

        var _sprite = facing_left ? spr_samus_wallgrab_l : spr_samus_wallgrab_r;
        if (state != PlayerAnimationState.WallGrab) {
            wall_frame = state == PlayerAnimationState.WallJumpReady ? 1 : 0;
            state = PlayerAnimationState.WallGrab;
        } else {
            var _first_frame = wall_frame < 1;
            wall_frame += sprite_get_speed(_sprite) * delta_time / 1000000;
            // El fotograma de entrada dura un cuarto de un fotograma normal.
            if (_first_frame && wall_frame >= 0.25) {
                wall_frame += 0.75;
            }
            var _frames = sprite_get_number(_sprite);
            if (wall_frame >= _frames) {
                var _loop_length = _frames - 1;
                wall_frame = 1 + frac((wall_frame - 1) / _loop_length) * _loop_length;
            }
        }
        play(_sprite, floor(wall_frame), true);
    };

    static aim_on_wall = function(_facing_left, _aim_style, _shooting) {
        facing_left = _facing_left;
        var _side = facing_left ? 0 : 1;
        var _sprite = wall_aim_sprites[_aim_style][_side];
        if (state != PlayerAnimationState.WallAim) {
            state = PlayerAnimationState.WallAim;
            wall_frame = 0;
        } else {
            wall_frame = min(2, wall_frame + sprite_get_speed(_sprite) * delta_time / 1000000);
        }
        var _ready = wall_frame >= 2;
        if (_ready && _shooting) {
            play(wall_shoot_sprites[_aim_style][_side], 0, true);
        } else {
            play(_sprite, _ready ? sprite_get_number(_sprite) - 1 : floor(wall_frame), true);
        }
        return _ready;
    };

    static climb = function(_facing_left) {
        facing_left = _facing_left;
        var _sprite = facing_left ? spr_samus_wallclimb_l : spr_samus_wallclimb_r;
        if (state != PlayerAnimationState.WallClimb) {
            state = PlayerAnimationState.WallClimb;
            wall_frame = 0;
        } else {
            wall_frame += sprite_get_speed(_sprite) * delta_time / 1000000;
        }
        if (wall_frame >= sprite_get_number(_sprite)) {
            return true;
        }
        play(_sprite, floor(wall_frame), true);
        return false;
    };

    static begin_wall_jump = function(_direction, _from_grab) {
        state = _from_grab ? PlayerAnimationState.GrabJump : PlayerAnimationState.WallJump;
        facing_left = _direction < 0;
        wall_frame = 1;
        // El nombre del sprite indica el lado de la pared, opuesto al impulso.
        play(facing_left ? spr_samus_walljump_r : spr_samus_walljump_l, 1, true);
    };

    static update = function(_direction, _moving, _grounded, _shooting, _jump_pressed,
        _idle_aim = PlayerIdleAim.Forward, _spin_jump = undefined, _jump_progress = 0,
        _fire_pressed = false, _firing_now = false, _landed = false, _charging_beam = false) {
        var _previous_facing_left = facing_left;
        var _previous_state = state;
        if ((state == PlayerAnimationState.WallJump || state == PlayerAnimationState.GrabJump)
            && !_grounded && _spin_jump) {
            var _wall_sprite = player.sprite_index;
            wall_frame += sprite_get_speed(_wall_sprite) * delta_time / 1000000;
            if (wall_frame < sprite_get_number(_wall_sprite)) {
                player.image_index = floor(wall_frame);
                return;
            }
        }
        var _shoot_pressed = _shooting && !was_shooting;
        was_shooting = _shooting;
        var _aim_up = _idle_aim == PlayerIdleAim.Up || _idle_aim == PlayerIdleAim.DiagonalUp;
        var _aim_down = _idle_aim == PlayerIdleAim.Down || _idle_aim == PlayerIdleAim.DiagonalDown;

        if (_direction != 0) {
            facing_left = _direction < 0;
        }

        if (!_grounded || !_moving || _direction != run_shoot_direction) {
            run_shoot_direction = 0;
        }
        if (_grounded && _moving && (_fire_pressed || _shoot_pressed)) {
            run_shoot_direction = _direction;
        }

        var _was_jumping = _previous_state == PlayerAnimationState.IdleJump
            || _previous_state == PlayerAnimationState.RunJump;
        var _was_airborne = _was_jumping || _previous_state == PlayerAnimationState.WallJump
            || _previous_state == PlayerAnimationState.GrabJump;
        if (_grounded && !_fire_pressed && !_firing_now
            && ((_landed && _was_airborne) || _previous_state == PlayerAnimationState.Land)) {
            var _land_sprite = land_aim_sprites[_idle_aim][facing_left ? 0 : 1];
            if (_previous_state != PlayerAnimationState.Land) {
                land_frame = 0;
            } else {
                land_frame += sprite_get_speed(_land_sprite) * delta_time / 1000000;
            }
            if (land_frame < sprite_get_number(_land_sprite)) {
                state = PlayerAnimationState.Land;
                turn_time = 0;
                play(_land_sprite, floor(land_frame), true);
                return;
            }
        }
        if (!_grounded) {
            if (!is_undefined(_spin_jump)) {
                state = _spin_jump ? PlayerAnimationState.RunJump : PlayerAnimationState.IdleJump;
            } else if (!_was_jumping) {
                state = _moving ? PlayerAnimationState.RunJump : PlayerAnimationState.IdleJump;
            } else if (_previous_state == PlayerAnimationState.RunJump && (_shoot_pressed || _jump_pressed)) {
                state = PlayerAnimationState.IdleJump;
            }
        } else if (_moving) {
            state = (run_shoot_direction != 0 || _aim_up || _aim_down || _charging_beam)
                ? PlayerAnimationState.RunShoot : PlayerAnimationState.Run;
        } else {
            state = _shooting ? PlayerAnimationState.IdleShoot : PlayerAnimationState.Idle;
        }

        var _facing_index = facing_left ? 0 : 1;
        var _is_idle = state == PlayerAnimationState.Idle;
        var _is_idle_jump = state == PlayerAnimationState.IdleJump;
        var _sprite = sprites[state][_facing_index];
        if (_is_idle) {
            _sprite = idle_aim_sprites[_idle_aim][_facing_index];
        } else if (_is_idle_jump) {
            _sprite = idle_jump_aim_sprites[_idle_aim][_facing_index];
        } else if (state == PlayerAnimationState.IdleShoot) {
            _sprite = idle_shoot_aim_sprites[_idle_aim][_facing_index];
        } else if (state == PlayerAnimationState.RunShoot) {
            if (_aim_up) {
                _sprite = run_shoot_up_sprites[_facing_index];
            } else if (_aim_down) {
                _sprite = run_shoot_down_sprites[_facing_index];
            }
        }
        var _was_running = _previous_state == PlayerAnimationState.Run
            || _previous_state == PlayerAnimationState.RunShoot;
        var _is_running = state == PlayerAnimationState.Run || state == PlayerAnimationState.RunShoot;
        var _ground_turn = (_is_idle || state == PlayerAnimationState.IdleShoot || _is_running)
            && (_previous_state == PlayerAnimationState.Idle
                || _previous_state == PlayerAnimationState.IdleShoot || _was_running);
        var _air_turn = _is_idle_jump && _previous_state == PlayerAnimationState.IdleJump;
        var _idle_loop_start = 2;
        var _turn_frame_time = 1 / 20;

        // Los giros activos terminan aunque cambie el input. El sprite final sigue la última dirección.
        if (!_ground_turn && !_air_turn) {
            turn_time = 0;
        } else if (turn_time > 0) {
            if (!_firing_now) {
                turn_time = max(0, turn_time - delta_time / 1000000);
                if (turn_time > 0) {
                    play(turn_sprite, turn_time > _turn_frame_time ? 0 : 1, true);
                    return;
                }
            }
            if (turn_time == 0 && !_air_turn) {
                play(_sprite, _is_idle ? _idle_loop_start : 0, _is_idle);
                return;
            }
        } else if (_previous_facing_left != facing_left) {
            turn_time = 2 * _turn_frame_time;
            if (_air_turn) {
                turn_sprite = _sprite;
            } else {
                var _turn_aim = _idle_aim;
                if (_is_running) {
                    if (_aim_up) {
                        _turn_aim = PlayerIdleAim.DiagonalUp;
                    } else if (_aim_down) {
                        _turn_aim = PlayerIdleAim.DiagonalDown;
                    }
                }
                turn_sprite = idle_aim_sprites[_turn_aim][_facing_index];
            }
            if (!_firing_now) {
                play(turn_sprite, 0, true);
                return;
            }
        }

        if (_is_idle) {
            // Los fotogramas 0 y 1 se reservan para el giro.
            if (player.sprite_index != _sprite || player.image_index < _idle_loop_start) {
                play(_sprite, _idle_loop_start, true);
            } else {
                var _advance = sprite_get_speed(_sprite) * delta_time / 1000000;
                var _loop_length = sprite_get_number(_sprite) - _idle_loop_start;
                var _loop_progress = (player.image_index - _idle_loop_start + _advance) / _loop_length;
                player.image_index = _idle_loop_start + frac(_loop_progress) * _loop_length;
            }
        } else if (_is_idle_jump) {
            // Los fotogramas 0 y 1 son de giro. La fase del salto empieza en el 2.
            var _sprite_frames = sprite_get_number(_sprite);
            var _phase_frame = 4;
            if (_jump_progress < 0) {
                _phase_frame = floor(lerp(2, 5, 1 + _jump_progress));
            } else if (_jump_progress > 0) {
                _phase_frame = min(8, floor(lerp(5, 9, _jump_progress)));
            }
            var _frame = min(_phase_frame, _sprite_frames - 1);
            if (player.sprite_index != _sprite) {
                play(_sprite, _frame, true);
            } else {
                player.image_index = _frame;
            }
        } else if (player.sprite_index != _sprite) {
            // Carrera y carrera con disparo comparten el mismo ciclo de diez fotogramas.
            var _continue_run = _was_running && _is_running && _previous_facing_left == facing_left;
            var _turn_during_jump = _was_jumping && state == _previous_state;
            var _frame = (_continue_run || _turn_during_jump) ? player.image_index : 0;
            play(_sprite, _frame);
        }
    };
}
