// Steel Official Package: ui-package
// Usage: ui.panel(...), ui.bar(...), ui.button(...), ui.label(...)

func panel(x: int, y: int, w: int, h: int, title: text) = {
    draw_rect_alpha(x, y, w, h, 22, 26, 36, 230)
    draw_rect(x, y, w, 30, 42, 52, 72)
    draw_rect_lines(x, y, w, h, 90, 120, 165)
    draw_text(title, x + 10, y + 7, 16, 235, 240, 250)
}

func bar(x: int, y: int, w: int, h: int, val: float, max_val: float, r: int, g: int, b: int) = {
    var ratio: float = clamp_f(val / max_val, 0.0, 1.0)
    var fill_w: int = (w - 4) * ratio
    draw_rect(x, y, w, h, 28, 32, 42)
    if fill_w > 0 {
        draw_rect(x + 2, y + 2, fill_w, h - 4, r, g, b)
    }
    draw_rect_lines(x, y, w, h, 120, 135, 160)
}

func button(x: int, y: int, w: int, h: int, label: text) -> bool = {
    var mx: float = mouse_x() * 1.0
    var my: float = mouse_y() * 1.0
    var hover: bool = hit_point_rect(mx, my, x * 1.0, y * 1.0, w * 1.0, h * 1.0)
    if hover {
        draw_rect(x, y, w, h, 70, 130, 210)
    } else {
        draw_rect(x, y, w, h, 45, 65, 95)
    }
    draw_rect_lines(x, y, w, h, 150, 185, 235)
    var tw: int = measure_text(label, 18)
    var tx: int = x + (w - tw) / 2
    var ty: int = y + (h - 18) / 2
    draw_text(label, tx, ty, 18, 245, 248, 255)
    return hover && mouse_pressed(0)
}

func label(x: int, y: int, size: int, txt: text) = {
    draw_text(txt, x + 1, y + 1, size, 10, 12, 16)
    draw_text(txt, x, y, size, 235, 240, 248)
}
