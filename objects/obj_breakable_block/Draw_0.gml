if (cover_map != -1) {
    var cover = tilemap_get_at_pixel(cover_map, cover_x, cover_y);
    if (cover != -1 && tile_get_index(cover) != 0) {
        exit;
    }
}
if (sprite_get_number(sprite_index) > 1) {
    draw_self();
} else {
    draw_sprite(spr_breakable_block, 0, x, y);
}
