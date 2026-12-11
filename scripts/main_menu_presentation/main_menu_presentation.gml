function main_menu_presentation_init() {
    menu_font = font_add("Bahnschrift", 12, false, false, 32, 255);
}

function main_menu_presentation_cleanup() {
    if (menu_font != -1) {
        font_delete(menu_font);
    }
}

function main_menu_draw_art(_sprite, _x, _y, _width, _height) {
    var source_x = sprite_get_bbox_left(_sprite);
    var source_y = sprite_get_bbox_top(_sprite);
    var source_width = sprite_get_bbox_right(_sprite) - source_x + 1;
    var source_height = sprite_get_bbox_bottom(_sprite) - source_y + 1;
    draw_sprite_part_ext(_sprite, 0, source_x, source_y, source_width, source_height,
        _x, _y, _width / source_width, _height / source_height, c_white, 1);
}

function main_menu_draw_volume(_box, _volume) {
    main_menu_draw_art(spr_menu_volume_empty, _box.x, _box.y, _box.width, _box.height);
    var filled_segments = round(_volume * 10);
    if (filled_segments <= 0) {
        return;
    }

    // Original sheet coordinates at the inner edge of each segment.
    var segment_ends = [162, 358, 546, 728, 910, 1093, 1273, 1456, 1636, 1821, 2008];
    var left = sprite_get_bbox_left(spr_menu_volume_full);
    var top = sprite_get_bbox_top(spr_menu_volume_full);
    var scale_x = _box.width / (sprite_get_bbox_right(spr_menu_volume_full) - left + 1);
    var scale_y = _box.height / (sprite_get_bbox_bottom(spr_menu_volume_full) - top + 1);
    var fill_x = segment_ends[0];
    var fill_y = 301;
    draw_sprite_part_ext(spr_menu_volume_full, 0, fill_x, fill_y,
        segment_ends[filled_segments] - fill_x, 113,
        _box.x + (fill_x - left) * scale_x, _box.y + (fill_y - top) * scale_y,
        scale_x, scale_y, c_white, 1);
}

function main_menu_draw() {
    var previous_colour = draw_get_colour();
    var previous_alpha = draw_get_alpha();
    var previous_font = draw_get_font();
    var previous_world = matrix_get(matrix_world);
    var accent = make_colour_rgb(153, 208, 255);
    var muted = make_colour_rgb(194, 201, 235);

    if (menu_font != -1) {
        draw_set_font(menu_font);
    }

    main_menu_draw_background(menu_page == MainMenuPage.Home ? spr_menu_nebula : spr_menu_settings_background);
    matrix_set(matrix_world, matrix_multiply(matrix_build(0, menu_content_y, 0, 0, 0, 0, 1, 1, 1), previous_world));

    if (menu_page == MainMenuPage.Home) {
        var logo_left = sprite_get_bbox_left(spr_menu_logo);
        var logo_top = sprite_get_bbox_top(spr_menu_logo);
        var logo_width = sprite_get_bbox_right(spr_menu_logo) - logo_left + 1;
        var logo_scale = 330 / logo_width;
        draw_sprite_ext(spr_menu_logo, 0, 84 - logo_left * logo_scale,
            24 - logo_top * logo_scale, logo_scale, logo_scale, 0, c_white, 1);
        draw_set_colour(accent);
        draw_rectangle(84, 203, 414, 204, false);

        for (var i = 0; i < array_length(menu_labels); i++) {
            var top = 226 + i * 54;
            var button_art = i == menu_selection ? spr_menu_button_selected : spr_menu_button;
            main_menu_draw_art(button_art, 84, top, 330, 43);
            draw_set_colour(c_white);
            draw_text_transformed(121, top + 10, menu_labels[i], 1.2, 1.2, 0);
        }
        draw_set_colour(muted);
        draw_text(84, 488, "Flechas para elegir  /  Enter para confirmar");
    } else {
        draw_set_colour(c_white);
        draw_text_transformed(130, 43, "Configuración", 2.6, 2.6, 0);
        draw_set_colour(accent);
        draw_rectangle(130, 89, 247, 92, false);
        draw_line(248, 92, 800, 92);

        draw_text_transformed(130, 109, "SONIDO", 1.15, 1.15, 0);
        draw_set_colour(c_white);
        draw_text(130, 155, "Volumen general");
        main_menu_draw_volume(menu_volume_box, master_volume);
        draw_text_transformed(720, 150, string(round(master_volume * 100)) + "%", 1.45, 1.45, 0);
        draw_set_colour(muted);
        draw_text(284, 186, "Flechas izquierda / derecha o clic en la barra");

        draw_set_colour(accent);
        draw_line(130, 212, 800, 212);
        draw_text_transformed(130, 221, "CONTROLES", 1.15, 1.15, 0);
        var controls = [
            ["Moverse", "Flechas izquierda y derecha"],
            ["Saltar", "Espacio o W. Suelta antes para acortar el salto."],
            ["Apuntar", "Arriba / Abajo o I / K, A / S para diagonales, J / L para orientar."],
            ["Disparar", "Z. Mantén para cargar y suelta para disparar."],
            ["Cambiar de arma", "Q después de recoger misiles."],
            ["Agarrarse y subir", "Mantén la dirección hacia el borde al caer. Arriba o W para subir."],
            ["Saltar desde un borde", "Espacio + dirección contraria."],
            ["Saltar desde una pared", "Espacio al tocar la pared en el aire."],
            ["Volver al menú", "Esc durante la partida."]
        ];
        for (var i = 0; i < array_length(controls); i++) {
            var row_y = 246 + i * 23;
            draw_set_colour(accent);
            draw_set_alpha(0.22);
            draw_line(130, row_y + 20, 800, row_y + 20);
            draw_set_alpha(1);
            draw_set_colour(accent);
            draw_text(130, row_y, controls[i][0]);
            draw_set_colour(c_white);
            draw_text(319, row_y, controls[i][1]);
        }

        draw_set_colour(accent);
        draw_line(130, 456, 800, 456);
        var back = menu_back_box;
        var back_art = main_menu_mouse_over(back) ? spr_menu_button_selected : spr_menu_button;
        main_menu_draw_art(back_art, back.x, back.y, back.width, back.height);
        draw_set_colour(c_white);
        draw_text(back.x + 24, back.y + 10, "Volver [Esc]");
    }

    matrix_set(matrix_world, previous_world);
    if (menu_fade_alpha > 0) {
        draw_set_colour(c_black);
        draw_set_alpha(menu_fade_alpha);
        draw_rectangle(0, 0, room_width, room_height, false);
    }
    draw_set_font(previous_font);
    draw_set_alpha(previous_alpha);
    draw_set_colour(previous_colour);
}


function main_menu_draw_background(_sprite) {
    var source_width = sprite_get_width(_sprite);
    var source_height = sprite_get_height(_sprite);
    var scale = max(room_width / source_width, room_height / source_height);
    var width = source_width * scale;
    var height = source_height * scale;
    draw_sprite_stretched(_sprite, 0, (room_width - width) / 2, (room_height - height) / 2, width, height);
}
