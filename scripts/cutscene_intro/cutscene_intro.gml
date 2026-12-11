function cutscene_intro_shot(_sprite, _duration, _pan_x, _pan_y, _zoom_start, _zoom_end,
    _sound = -1, _cue = 0, _shake = 0, _flash = 0) {
    return {
        sprite: _sprite, duration: _duration, pan_x: _pan_x, pan_y: _pan_y,
        zoom_start: _zoom_start, zoom_end: _zoom_end, sound: _sound, cue: _cue,
        shake: _shake, flash: _flash
    };
}

function cutscene_intro_init() {
    // Duración en segundos, recorrido en píxeles y escala relativa al encuadre.
    intro_shots = [
        cutscene_intro_shot(spr_cutscene_intro_01, 2.25, 0, 0, 1, 1),
        cutscene_intro_shot(spr_cutscene_intro_02, 1.35, -24, 0, 1.02, 1.05, snd_intro_alarm),
        cutscene_intro_shot(spr_cutscene_intro_03, 1.20, 22, 0, 1.04, 1.04),
        cutscene_intro_shot(spr_cutscene_intro_04, 1.30, -26, 0, 1.04, 1.04, snd_corpius_windup, 0.30),
        cutscene_intro_shot(spr_cutscene_intro_05, 1.10, 0, 0, 1, 1),
        cutscene_intro_shot(spr_cutscene_intro_06, 0.32, 35, -12, 1.04, 1.04, snd_corpius_sweep, 0, 10, 0.18),
        cutscene_intro_shot(spr_cutscene_intro_07, 0.55, -16, 0, 1.03, 1.03, -1, 0, 7),
        cutscene_intro_shot(spr_cutscene_intro_08, 1.05, 0, -35, 1.03, 1.03, snd_player_land, 0.18, 9),
        cutscene_intro_shot(spr_cutscene_intro_09, 1.45, -20, 0, 1.03, 1.03),
        cutscene_intro_shot(spr_cutscene_intro_10, 2.0, 0, -26, 1.02, 1.02),
        cutscene_intro_shot(spr_cutscene_intro_11, 1.55, 0, -38, 1.04, 1.04, snd_missile_fire, 0.82, 5, 0.12),
        cutscene_intro_shot(spr_cutscene_intro_12, 0.95, 22, 0, 1.08, 1.02, snd_missile_impact, 0, 15, 0.62),
        cutscene_intro_shot(spr_cutscene_intro_13, 1.20, -24, -30, 1.03, 1.03, snd_player_jump, 0.64),
        cutscene_intro_shot(spr_cutscene_intro_14, 1.45, 22, -32, 1.04, 1.04, snd_intro_air),
        cutscene_intro_shot(spr_cutscene_intro_15, 1.45, -26, -24, 1.03, 1.03, snd_missile_impact, 0.32, 5),
        cutscene_intro_shot(spr_cutscene_intro_16, 1.15, -30, -38, 1.05, 1.05, snd_intro_air),
        cutscene_intro_shot(spr_cutscene_intro_17, 1.30, 10, -34, 1.04, 1.04, snd_player_spin_jump, 0.58),
        cutscene_intro_shot(spr_cutscene_intro_18, 1.20, 0, -42, 1.04, 1.04, snd_missile_impact, 0.62, 16, 0.40),
        cutscene_intro_shot(spr_cutscene_intro_19, 1.05, 0, -14, 1.08, 1.03),
        cutscene_intro_shot(spr_cutscene_intro_20, 1.15, 0, -10, 1.01, 1.01),
        cutscene_intro_shot(spr_cutscene_intro_21, 2.80, 0, 0, 1, 1.08)
    ];
    intro_index = 0;
    intro_time = 0;
    intro_cue_played = false;
    intro_skip_time = -1;
    intro_skip_duration = 0.30;
    intro_voices = [];
    intro_engine = audio_play_sound(snd_intro_engine, 0, true);
}

function cutscene_intro_step() {
    var elapsed = min(delta_time / 1000000, 0.1);
    if (intro_skip_time < 0 && keyboard_check_pressed(vk_escape)) {
        intro_skip_time = 0;
    }
    if (intro_skip_time >= 0) {
        if (intro_skip_time >= intro_skip_duration) {
            room_goto(rm_area_00_00);
        } else {
            intro_skip_time = min(intro_skip_duration, intro_skip_time + elapsed);
        }
        return;
    }

    var shot = intro_shots[intro_index];
    intro_time += elapsed;
    if (intro_time >= shot.duration) {
        if (intro_index == array_length(intro_shots) - 1) {
            room_goto(rm_area_00_00);
            return;
        }
        intro_time -= shot.duration;
        intro_index++;
        shot = intro_shots[intro_index];
        intro_cue_played = false;
        if (shot.sprite == spr_cutscene_intro_14) {
            audio_sound_gain(intro_engine, 0, 160);
        }
    }
    if (!intro_cue_played && intro_time >= shot.cue) {
        intro_cue_played = true;
        if (shot.sound != -1) {
            array_push(intro_voices, audio_play_sound(shot.sound, 2, false));
        }
    }
}

function cutscene_intro_stop_audio() {
    audio_stop_sound(intro_engine);
    for (var i = 0; i < array_length(intro_voices); i++) {
        audio_stop_sound(intro_voices[i]);
    }
}

function cutscene_intro_draw() {
    var shot = intro_shots[intro_index];
    var progress = clamp(intro_time / shot.duration, 0, 1);
    var eased = progress * progress * (3 - 2 * progress);
    var width = sprite_get_width(shot.sprite);
    var height = sprite_get_height(shot.sprite);
    var scale = min((room_width - 64) / width, (room_height - 72) / height)
        * lerp(shot.zoom_start, shot.zoom_end, eased);
    var cue_time = intro_time - shot.cue;
    var impact = cue_time < 0 ? 0 : max(0, 1 - cue_time / 0.29);
    var shake_x = sin(cue_time * 93) * shot.shake * impact;
    var shake_y = sin(cue_time * 137) * shot.shake * impact * 0.65;
    var draw_x = (room_width - width * scale) * 0.5 + (eased - 0.5) * shot.pan_x + shake_x;
    var draw_y = (room_height - height * scale) * 0.5 + (eased - 0.5) * shot.pan_y + shake_y;

    var previous_colour = draw_get_colour();
    var previous_alpha = draw_get_alpha();
    draw_set_alpha(1);
    draw_sprite_stretched(shot.sprite, 0, draw_x, draw_y, width * scale, height * scale);

    if (shot.flash > 0 && cue_time >= 0 && cue_time < 0.16) {
        cutscene_intro_overlay(c_white, shot.flash * (1 - cue_time / 0.16));
    }
    var fade = 0;
    if (intro_index == 0) {
        fade = 1 - clamp(intro_time / 0.55, 0, 1);
    } else if (intro_index == array_length(intro_shots) - 1) {
        fade = 1 - clamp((shot.duration - intro_time - 0.12) / 0.65, 0, 1);
    }
    if (intro_skip_time >= 0) {
        fade = max(fade, intro_skip_time / intro_skip_duration);
    }
    cutscene_intro_overlay(c_black, fade);
    draw_set_alpha(previous_alpha);
    draw_set_colour(previous_colour);
}

function cutscene_intro_overlay(_colour, _alpha) {
    if (_alpha > 0) {
        draw_set_colour(_colour);
        draw_set_alpha(_alpha);
        draw_rectangle(0, 0, room_width, room_height, false);
    }
}
