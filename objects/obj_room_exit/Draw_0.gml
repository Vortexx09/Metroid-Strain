var previous_colour = draw_get_colour();
draw_set_colour(c_aqua);
draw_rectangle(bbox_left, bbox_top, bbox_right, bbox_bottom, true);
draw_set_colour(previous_colour);
