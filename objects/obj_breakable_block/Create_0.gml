image_speed = 0;
var ground_layer = layer_get_id("Tiles_Ground");
cover_map = ground_layer == -1 ? -1 : layer_tilemap_get_id(ground_layer);
cover_x = (bbox_left + bbox_right) * 0.5;
cover_y = (bbox_top + bbox_bottom) * 0.5;

break_block = function() {
    if (cover_map != -1) {
        tilemap_set_at_pixel(cover_map, 0, cover_x, cover_y);
    }
    if (sprite_get_number(spr_tile_breakable) > 1) {
        instance_create_layer(x, y, layer, obj_breakable_block_fx);
    }
    instance_destroy();
};
