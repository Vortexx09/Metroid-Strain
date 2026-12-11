function beam_projectile_init() {
    beam_speed = is_missile ? 16 : 12;
    beam_dx = lengthdir_x(1, direction);
    beam_dy = lengthdir_y(1, direction);
    beam_life = 60;
    beam_steps_travelled = 0;
    power_beam = !is_missile;
    beam_trail_effects = [];
    impacting = false;
    impact_frame = 0;
    if (power_beam) {
        var diagonal = beam_animator_is_diagonal(direction);
        if (is_charged) {
            sprite_index = diagonal ? spr_beam_powercharged_b : spr_beam_powercharged_a;
        } else {
            // En los sprites del rayo normal, _a es diagonal y _b es horizontal.
            sprite_index = diagonal ? spr_beam_power_a : spr_beam_power_b;
        }
        image_angle = direction - (diagonal ? 45 : 0);
        image_speed = 1;
        if (impact_on_spawn) {
            beam_projectile_impact(x, y);
        }
    }
}

function beam_projectile_impact(_x, _y, _blocked = false) {
    beam_sound_impact(is_missile);
    if (!power_beam) {
        instance_destroy();
        return;
    }
    x = _x;
    y = _y;
    impacting = true;
    sprite_index = _blocked ? spr_beam_nullimpact : spr_beam_power_impact;
    image_angle = 0;
    image_speed = 0;
    image_index = 0;
}

function beam_projectile_hits_terrain(_x, _y, _next_x, _next_y, _terrain) {
    var hit = collision_line(_x, _y, _next_x, _next_y, _terrain, true, true);
    if (hit == noone) {
        return false;
    }

    var block = collision_line(_x, _y, _next_x, _next_y, obj_breakable_block, false, true);
    if (block == hit) {
        block.break_block();
    }
    return true;
}

function beam_projectile_step() {
    beam_trail_effects = beam_animator_update_effects(beam_trail_effects);
    if (impacting) {
        impact_frame += sprite_get_speed(sprite_index) * delta_time / 1000000;
        if (impact_frame >= sprite_get_number(sprite_index)) {
            if (array_length(beam_trail_effects) == 0) {
                instance_destroy();
            }
        } else {
            image_index = floor(impact_frame);
        }
        return;
    }
    beam_life--;
    if (beam_life <= 0) {
        instance_destroy();
        return;
    }

    var boss = instance_find(obj_boss_corpius, 0);
    // Resolve nearby impacts in travel order so the first obstacle stops the shot.
    repeat (beam_speed) {
        var next_x = x + beam_dx;
        var next_y = y + beam_dy;
        if (next_x < 0 || next_x >= room_width || next_y < 0 || next_y >= room_height) {
            instance_destroy();
            return;
        }

        if (beam_projectile_hits_terrain(x, y, next_x, next_y, terrain)) {
            beam_projectile_impact(next_x, next_y);
            return;
        }

        if (boss != noone) {
            var hit_boss = CorpiusProjectileHit.Miss;
            with (boss) {
                hit_boss = boss_corpius_projectile_hit(next_x, next_y, other.shot_damage);
            }
            if (hit_boss != CorpiusProjectileHit.Miss) {
                beam_projectile_impact(next_x, next_y, hit_boss == CorpiusProjectileHit.Blocked);
                return;
            }
        }

        x = next_x;
        y = next_y;
        beam_steps_travelled++;
        if (power_beam && is_charged && beam_steps_travelled mod 24 == 0) {
            array_push(beam_trail_effects, beam_animator_effect(spr_beam_powercharged_trail, x, y));
        }
    }
}

function beam_projectile_draw() {
    if (power_beam) {
        beam_animator_draw_effects(beam_trail_effects);
        if (!impacting || impact_frame < sprite_get_number(sprite_index)) {
            draw_self();
        }
        return;
    }
    var previous_colour = draw_get_colour();
    draw_set_colour(is_charged ? c_yellow : (is_missile ? c_orange : c_aqua));
    var trail_width = is_charged ? 7 : (is_missile ? 5 : 3);
    if (beam_steps_travelled == 0) {
        draw_circle(x, y, trail_width * 0.5, false);
    } else {
        var trail_length = min(beam_steps_travelled, beam_speed * (is_charged ? 1 : 0.6));
        draw_line_width(x, y, x - beam_dx * trail_length, y - beam_dy * trail_length, trail_width);
    }
    draw_set_colour(previous_colour);
}
