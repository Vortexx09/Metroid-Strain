var previous_colour = draw_get_colour();
draw_set_colour(c_yellow);
draw_circle(x, y, 8, true);
draw_line(x - 3, y, x + 3, y);
draw_line(x, y - 3, x, y + 3);
draw_set_colour(previous_colour);
