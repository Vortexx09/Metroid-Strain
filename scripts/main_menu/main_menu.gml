enum MainMenuPage {
    Home,
    Settings
}
function main_menu_init() {
    main_menu_presentation_init();
    menu_page = MainMenuPage.Home;
    menu_selection = 0;
    menu_content_y = (room_height - 544) * 0.5;
    menu_starting = false;
    menu_fade_alpha = 0;
    menu_fade_duration = 0.45;
    menu_labels = ["Jugar", "Configuración", "Salir"];
    menu_back_box = { x: 130, y: 465, width: 168, height: 40 };
    menu_volume_box = { x: 284, y: 145, width: 414, height: 40 };
    previous_mouse_x = mouse_x;
    previous_mouse_y = mouse_y;

    ini_open("settings.ini");
    master_volume = clamp(ini_read_real("audio", "master", 1), 0, 1);
    ini_close();
    audio_master_gain(master_volume);
}

function main_menu_step() {
    if (menu_starting) {
        if (menu_fade_alpha >= 1) {
            room_goto(rm_cutscene_intro);
        } else {
            menu_fade_alpha = min(1, menu_fade_alpha + delta_time / 1000000 / menu_fade_duration);
        }
        return;
    }

    var clicked = mouse_check_button_pressed(mb_left);
    var mouse_moved = mouse_x != previous_mouse_x || mouse_y != previous_mouse_y;
    previous_mouse_x = mouse_x;
    previous_mouse_y = mouse_y;

    if (menu_page == MainMenuPage.Home) {
        var rows = array_length(menu_labels);
        var move = keyboard_check_pressed(vk_down) - keyboard_check_pressed(vk_up);
        menu_selection = (menu_selection + move + rows) mod rows;

        var hover = -1;
        for (var i = 0; i < rows; i++) {
            var top = 226 + i * 54;
            if (point_in_rectangle(mouse_x, mouse_y - menu_content_y, 84, top, 414, top + 43)) {
                hover = i;
            }
        }
        if (hover >= 0 && (mouse_moved || clicked)) {
            menu_selection = hover;
        }
        if (keyboard_check_pressed(vk_enter) || (clicked && hover >= 0)) {
            switch (menu_selection) {
                case 0: menu_starting = true; break;
                case 1: menu_page = MainMenuPage.Settings; break;
                case 2: game_end(); break;
            }
        }
        return;
    }

    if (keyboard_check_pressed(vk_escape)
        || (clicked && main_menu_mouse_over(menu_back_box))) {
        menu_page = MainMenuPage.Home;
        return;
    }

    if (menu_page == MainMenuPage.Settings) {
        var adjust = keyboard_check_pressed(vk_right) - keyboard_check_pressed(vk_left);
        var volume = clamp(master_volume + adjust * 0.1, 0, 1);
        if (clicked && main_menu_mouse_over(menu_volume_box)) {
            var bar_fraction = (mouse_x - menu_volume_box.x) / menu_volume_box.width;
            volume = clamp(round(10 * (bar_fraction - 0.057) / 0.886) / 10, 0, 1);
        }
        if (volume != master_volume) {
            master_volume = volume;
            audio_master_gain(master_volume);
            ini_open("settings.ini");
            ini_write_real("audio", "master", master_volume);
            ini_close();
        }
    }
}

function main_menu_mouse_over(_box) {
    return point_in_rectangle(mouse_x, mouse_y - menu_content_y,
        _box.x, _box.y, _box.x + _box.width, _box.y + _box.height);
}
