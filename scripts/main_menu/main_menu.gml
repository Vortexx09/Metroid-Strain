enum MainMenuPage {
    Home,
    Sound,
    Controls
}
function main_menu_init() {
    menu_page = MainMenuPage.Home;
    menu_selection = 0;
    menu_labels = ["Jugar", "Sonido", "Controles", "Salir"];
    previous_mouse_x = mouse_x;
    previous_mouse_y = mouse_y;

    ini_open("settings.ini");
    master_volume = clamp(ini_read_real("audio", "master", 1), 0, 1);
    ini_close();
    audio_master_gain(master_volume);
}

function main_menu_step() {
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
            if (point_in_rectangle(mouse_x, mouse_y, 84, top, 414, top + 43)) {
                hover = i;
            }
        }
        if (hover >= 0 && (mouse_moved || clicked)) {
            menu_selection = hover;
        }
        if (keyboard_check_pressed(vk_enter) || (clicked && hover >= 0)) {
            switch (menu_selection) {
                case 0: room_goto(rm_overworld); break;
                case 1: menu_page = MainMenuPage.Sound; break;
                case 2: menu_page = MainMenuPage.Controls; break;
                case 3: game_end(); break;
            }
        }
        return;
    }

    if (keyboard_check_pressed(vk_escape)
        || (clicked && point_in_rectangle(mouse_x, mouse_y, 84, 460, 238, 501))) {
        menu_page = MainMenuPage.Home;
        return;
    }

    if (menu_page == MainMenuPage.Sound) {
        var adjust = keyboard_check_pressed(vk_right) - keyboard_check_pressed(vk_left);
        var volume = clamp(master_volume + adjust * 0.1, 0, 1);
        if (clicked && point_in_rectangle(mouse_x, mouse_y, 84, 231, 560, 271)) {
            volume = round(10 * (mouse_x - 84) / 476) / 10;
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
