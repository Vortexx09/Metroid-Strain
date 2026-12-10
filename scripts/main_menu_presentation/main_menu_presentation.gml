function main_menu_draw() {
    var previous_colour = draw_get_colour();
    var accent = make_colour_rgb(254, 160, 77);
    var muted = make_colour_rgb(160, 184, 185);
    var panel = make_colour_rgb(21, 39, 43);
    draw_clear(make_colour_rgb(10, 22, 26));
    draw_set_colour(panel);
    draw_rectangle(46, 45, 914, 509, false);
    draw_set_colour(accent);
    draw_rectangle(46, 45, 51, 509, false);

    if (menu_page == MainMenuPage.Home) {
        draw_text_transformed(84, 98, "METROID STRAIN", 3, 3, 0);
        draw_set_colour(muted);
        draw_text(84, 488, "Flechas para elegir   /   Enter para confirmar");
        for (var i = 0; i < array_length(menu_labels); i++) {
            var top = 226 + i * 54;
            var selected = i == menu_selection;
            draw_set_colour(selected ? accent : make_colour_rgb(31, 56, 61));
            draw_rectangle(84, top, 414, top + 43, false);
            draw_set_colour(selected ? c_black : c_white);
            draw_text_transformed(103, top + 10, menu_labels[i], 1.4, 1.4, 0);
        }
    } else {
        var sound_page = menu_page == MainMenuPage.Sound;
        draw_text_transformed(84, 82, sound_page ? "Sonido" : "Controles", 2.5, 2.5, 0);
        if (sound_page) {
            draw_set_colour(c_white);
            draw_text_transformed(84, 173, "Volumen general   " + string(round(master_volume * 100)) + "%", 1.4, 1.4, 0);
            draw_set_colour(make_colour_rgb(48, 75, 78));
            draw_rectangle(84, 243, 560, 259, false);
            draw_set_colour(accent);
            draw_rectangle(84, 243, 84 + 476 * master_volume, 259, false);
            draw_set_colour(muted);
            draw_text(84, 286, "Usa las flechas izquierda y derecha o haz clic en la barra.");
        } else {
            draw_set_colour(c_white);
            draw_text(84, 148,
                "Moverse: flechas izquierda y derecha\n"
                + "Saltar: Espacio o W. Suelta antes para acortar el salto.\n"
                + "Apuntar: flechas arriba y abajo o I / K. A / S para diagonales y J / L para orientar.\n"
                + "Disparar: Z. Mantén pulsado para cargar y suelta para disparar.\n"
                + "Cambiar de arma: Q tras recoger misiles.\n"
                + "Agarrarse: mantén la dirección hacia el borde al caer. Sube con Arriba o W.\n"
                + "Saltar desde un borde: Espacio + dirección contraria.\n"
                + "Saltar desde una pared: Espacio al tocar la pared en el aire.\n"
                + "Volver al menú durante la partida: Esc.");
        }

        draw_set_colour(accent);
        draw_rectangle(84, 460, 238, 501, false);
        draw_set_colour(c_black);
        draw_text(103, 472, "Volver [Esc]");
    }

    draw_set_colour(previous_colour);
}
