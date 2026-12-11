var next_music = -1;
switch (room) {
    case rm_main_menu:
        next_music = snd_music_title;
        break;
    case rm_cutscene_intro:
        next_music = snd_music_tension;
        break;
    case rm_area_00_00:
    case rm_area_00_01:
    case rm_area_00_02:
        next_music = snd_music_area_00;
        break;
    case rm_area_00_03:
        next_music = snd_music_corpius;
        break;
}

// Una sola instancia conserva la posición de reproducción entre salas del sector.
if (next_music == music_asset) {
    return;
}
if (music_voice != -1) {
    audio_stop_sound(music_voice);
}
music_asset = next_music;
music_voice = music_asset == -1 ? -1 : audio_play_sound(music_asset, 0,
    music_asset != snd_music_tension, music_gain);
