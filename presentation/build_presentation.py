# -*- coding: utf-8 -*-
"""Build the Finhell grant presentation (16:9, Russian)."""

from pathlib import Path

from PIL import Image
from pptx import Presentation
from pptx.chart.data import ChartData
from pptx.dml.color import RGBColor
from pptx.enum.chart import XL_CHART_TYPE, XL_LEGEND_POSITION
from pptx.enum.shapes import MSO_CONNECTOR, MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN
from pptx.oxml.ns import qn
from pptx.util import Emu, Inches, Pt
from pptx.oxml.xmlchemy import OxmlElement

ROOT = Path(__file__).resolve().parent
ASSETS = ROOT / "assets"
OUT = ROOT / "Finhell_grant_2026.pptx"

# ---------------------------------------------------------------------------
# Palette / typography
# ---------------------------------------------------------------------------
INK = RGBColor(0x0E, 0x17, 0x12)
INK2 = RGBColor(0x16, 0x25, 0x1C)
INK3 = RGBColor(0x1D, 0x30, 0x24)
GREEN = RGBColor(0x21, 0xA0, 0x38)
GREEN_DARK = RGBColor(0x14, 0x6B, 0x2A)
GREEN_LIGHT = RGBColor(0x8F, 0xE3, 0x9A)
MINT = RGBColor(0xE6, 0xF5, 0xE9)
MINT2 = RGBColor(0xF0, 0xF9, 0xF2)
PAPER = RGBColor(0xF5, 0xF7, 0xF3)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
GRAY = RGBColor(0x6B, 0x78, 0x70)
GRAY2 = RGBColor(0x8A, 0x97, 0x8E)
GRAY_LIGHT = RGBColor(0xDD, 0xE7, 0xDF)
GOLD = RGBColor(0xD9, 0xA4, 0x3C)
RED = RGBColor(0xC9, 0x5B, 0x4B)
BLUE = RGBColor(0x4A, 0x7F, 0xB8)

FONT = "Segoe UI"
FONT_BOLD = "Segoe UI"

SW, SH = 13.333, 7.5


# ---------------------------------------------------------------------------
# Low-level helpers
# ---------------------------------------------------------------------------
def rgb(hex_value: str) -> RGBColor:
    hex_value = hex_value.lstrip("#")
    return RGBColor(int(hex_value[0:2], 16), int(hex_value[2:4], 16), int(hex_value[4:6], 16))


def set_bg(slide, color):
    fill = slide.background.fill
    fill.solid()
    fill.fore_color.rgb = color


def _set_run(run, size=14, color=INK, bold=False, italic=False, font=FONT, spc=None):
    run.font.name = font
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = color
    if spc is not None:
        run.font._rPr.set("spc", str(spc))


def add_text(
    slide,
    x,
    y,
    w,
    h,
    text,
    size=14,
    color=INK,
    bold=False,
    italic=False,
    font=FONT,
    align=PP_ALIGN.LEFT,
    valign=MSO_ANCHOR.TOP,
    line=1.0,
    margins=(0, 0, 0, 0),
    spc=None,
):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(margins[0])
    tf.margin_right = Inches(margins[1])
    tf.margin_top = Inches(margins[2])
    tf.margin_bottom = Inches(margins[3])
    tf.vertical_anchor = valign
    tf.auto_size = None
    lines = str(text).split("\n")
    for i, line_text in enumerate(lines):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.alignment = align
        p.line_spacing = line
        run = p.add_run()
        run.text = line_text
        _set_run(run, size, color, bold, italic, font, spc)
    return box


def add_rich_text(
    slide,
    x,
    y,
    w,
    h,
    parts,
    align=PP_ALIGN.LEFT,
    valign=MSO_ANCHOR.TOP,
    line=1.0,
    margins=(0, 0, 0, 0),
):
    """parts: list of dicts with text/size/color/bold/italic/font/spc/newline."""
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(margins[0])
    tf.margin_right = Inches(margins[1])
    tf.margin_top = Inches(margins[2])
    tf.margin_bottom = Inches(margins[3])
    tf.vertical_anchor = valign
    tf.auto_size = None
    p = tf.paragraphs[0]
    p.alignment = align
    p.line_spacing = line
    for part in parts:
        if part.get("newline"):
            p = tf.add_paragraph()
            p.alignment = part.get("align", align)
            p.line_spacing = line
        run = p.add_run()
        run.text = part.get("text", "")
        _set_run(
            run,
            part.get("size", 14),
            part.get("color", INK),
            part.get("bold", False),
            part.get("italic", False),
            part.get("font", FONT),
            part.get("spc"),
        )
    return box


def add_rect(
    slide,
    x,
    y,
    w,
    h,
    fill=WHITE,
    line=None,
    line_width=1.0,
    radius=0.08,
    shape_type=MSO_SHAPE.ROUNDED_RECTANGLE,
):
    shape = slide.shapes.add_shape(shape_type, Inches(x), Inches(y), Inches(w), Inches(h))
    if fill is None:
        shape.fill.background()
    else:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill
    if line is None:
        shape.line.fill.background()
    else:
        shape.line.color.rgb = line
        shape.line.width = Pt(line_width)
    shape.shadow.inherit = False
    if shape_type == MSO_SHAPE.ROUNDED_RECTANGLE:
        try:
            shape.adjustments[0] = radius
        except Exception:
            pass
    return shape


def add_circle(slide, x, y, d, fill=GREEN, line=None, line_width=1.0):
    shape = slide.shapes.add_shape(MSO_SHAPE.OVAL, Inches(x), Inches(y), Inches(d), Inches(d))
    if fill is None:
        shape.fill.background()
    else:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill
    if line is None:
        shape.line.fill.background()
    else:
        shape.line.color.rgb = line
        shape.line.width = Pt(line_width)
    shape.shadow.inherit = False
    return shape


def add_line(slide, x1, y1, x2, y2, color=GREEN, width=1.2, dash=None):
    line = slide.shapes.add_connector(
        MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1), Inches(x2), Inches(y2)
    )
    line.line.color.rgb = color
    line.line.width = Pt(width)
    if dash is not None:
        line.line.dash_style = dash
    return line


def add_pic_fit(slide, path, x, y, w, h, align="center"):
    path = str(path)
    iw, ih = Image.open(path).size
    scale = min(w / iw, h / ih)
    nw, nh = iw * scale, ih * scale
    nx = x + (w - nw) / 2 if align == "center" else x
    ny = y + (h - nh) / 2 if align == "center" else y
    return slide.shapes.add_picture(path, Inches(nx), Inches(ny), Inches(nw), Inches(nh))


def add_pic(slide, path, x, y, w=None, h=None):
    kwargs = {}
    if w is not None:
        kwargs["width"] = Inches(w)
    if h is not None:
        kwargs["height"] = Inches(h)
    return slide.shapes.add_picture(str(path), Inches(x), Inches(y), **kwargs)


def add_bullets(
    slide,
    x,
    y,
    w,
    h,
    items,
    size=12,
    color=INK,
    bullet_color=GREEN,
    gap=6,
    line=1.08,
    bullet="•",
):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    tf.margin_left = 0
    tf.margin_right = 0
    tf.margin_top = 0
    tf.margin_bottom = 0
    tf.auto_size = None
    for i, item in enumerate(items):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.space_after = Pt(gap)
        p.line_spacing = line
        pPr = p._p.get_or_add_pPr()
        pPr.set("marL", str(Emu(Inches(0.22))))
        pPr.set("indent", str(-Emu(Inches(0.22))))
        buClr = OxmlElement("a:buClr")
        srgb = OxmlElement("a:srgbClr")
        srgb.set("val", str(bullet_color))
        buClr.append(srgb)
        pPr.append(buClr)
        buFont = OxmlElement("a:buFont")
        buFont.set("typeface", "Arial")
        pPr.append(buFont)
        buChar = OxmlElement("a:buChar")
        buChar.set("char", bullet)
        pPr.append(buChar)
        run = p.add_run()
        run.text = item
        _set_run(run, size, color)
    return box


def add_checklist(slide, x, y, w, h, items, size=12, color=INK, gap=7):
    return add_bullets(
        slide, x, y, w, h, items, size=size, color=color, bullet_color=GREEN, gap=gap, bullet="✓"
    )


def add_kicker(slide, text, dark=False, x=0.62, y=0.33):
    color = GREEN_LIGHT if dark else GREEN
    add_text(slide, x, y, 6.0, 0.3, text, 9.5, color, True, spc=120)


def add_title(slide, title, dark=False, x=0.62, y=0.62, w=12.1, size=31):
    color = WHITE if dark else INK
    add_text(slide, x, y, w, 0.7, title, size, color, True, line=0.98)


def add_subtitle(slide, text, dark=False, x=0.62, y=1.33, w=11.8, size=13):
    color = GREEN_LIGHT if dark else GRAY
    add_text(slide, x, y, w, 0.55, text, size, color, line=1.18)


def add_footer(slide, number, dark=False):
    color = RGBColor(0x6F, 0x8A, 0x77) if dark else GRAY2
    add_text(slide, 0.62, 7.12, 6.0, 0.2, "ФинХелл · грантовая заявка 2026", 8, color)
    add_text(slide, 11.9, 7.12, 0.8, 0.2, f"{number:02d}", 8, color, align=PP_ALIGN.RIGHT)


def add_logo(slide, x, y, size=0.34, dark=False):
    add_rect(slide, x, y, size, size, GREEN, None, radius=0.28)
    add_text(
        slide,
        x,
        y + 0.005,
        size,
        size,
        "Ф",
        size * 34,
        WHITE,
        True,
        align=PP_ALIGN.CENTER,
        valign=MSO_ANCHOR.MIDDLE,
    )
    add_text(
        slide,
        x + size + 0.12,
        y + 0.02,
        size * 3.0,
        size,
        "ФинХелл",
        size * 30,
        WHITE if dark else INK,
        True,
        valign=MSO_ANCHOR.MIDDLE,
    )


def add_notes(slide, text):
    slide.notes_slide.notes_text_frame.text = text


def add_number(slide, x, y, d, number, fill=GREEN, color=WHITE, size=12):
    add_circle(slide, x, y, d, fill)
    add_text(
        slide,
        x,
        y,
        d,
        d,
        str(number),
        size,
        color,
        True,
        align=PP_ALIGN.CENTER,
        valign=MSO_ANCHOR.MIDDLE,
    )


def add_pill(slide, x, y, w, h, text, fill=MINT, color=GREEN_DARK, size=9, bold=True):
    add_rect(slide, x, y, w, h, fill, None, radius=0.5)
    add_text(
        slide,
        x,
        y,
        w,
        h,
        text,
        size,
        color,
        bold,
        align=PP_ALIGN.CENTER,
        valign=MSO_ANCHOR.MIDDLE,
    )


# ---------------------------------------------------------------------------
# Presentation
# ---------------------------------------------------------------------------
prs = Presentation()
prs.slide_width = Inches(SW)
prs.slide_height = Inches(SH)
blank = prs.slide_layouts[6]


def slide(dark=False):
    s = prs.slides.add_slide(blank)
    set_bg(s, INK if dark else PAPER)
    return s


# ===========================================================================
# 1. TITLE
# ===========================================================================
s = slide(dark=True)
# ambient shapes
add_circle(s, 9.0, 0.7, 5.2, INK2)
add_circle(s, 10.1, 1.5, 3.6, INK3)
add_line(s, 0.62, 0.9, 0.62, 6.55, GREEN, 2.5)

add_logo(s, 0.95, 0.62, 0.42, dark=True)
add_text(s, 0.95, 1.25, 7.2, 0.3, "ГРАНТОВАЯ ЗАЯВКА · 2026", 10, GREEN_LIGHT, True, spc=150)

add_text(s, 0.95, 1.78, 7.4, 1.05, "ФинХелл", 62, WHITE, True, line=0.9)
add_text(
    s,
    0.95,
    2.82,
    7.1,
    1.5,
    "финансовый планировщик,\nкоторый показывает риск,\nа не обещает доходность",
    25,
    GREEN_LIGHT,
    True,
    line=1.02,
)
add_text(
    s,
    0.95,
    4.55,
    6.6,
    0.95,
    "Монте-Карло, макроданные ЦБ РФ и MOEX,\nAI-объяснение без выдуманных цифр. Web + Android.",
    13,
    RGBColor(0xC7, 0xD8, 0xCC),
    line=1.3,
)

chips = [("10 000 путей", 1.55), ("7 калькуляторов", 1.75), ("86 тестов", 1.15), ("от 0 ₽", 0.95)]
chip_x = 0.95
for label, chip_w in chips:
    add_pill(s, chip_x, 5.78, chip_w, 0.38, label, INK2, GREEN_LIGHT, 9)
    chip_x += chip_w + 0.2

add_text(s, 0.95, 6.55, 6.5, 0.3, "MVP · Android v0.6.0 · github.com/user569name/finhell", 9, RGBColor(0x8F, 0xA8, 0x96))

add_pic_fit(s, ASSETS / "fan_hero.png", 7.55, 1.05, 5.35, 4.45)
add_text(s, 8.0, 5.62, 4.6, 0.3, "10 000 траекторий капитала", 9, GREEN_LIGHT, True, align=PP_ALIGN.RIGHT)
add_text(s, 8.0, 5.9, 4.6, 0.3, "P5–P95 · медиана · три уровня риска", 8.5, RGBColor(0x8F, 0xA8, 0x96), align=PP_ALIGN.RIGHT)
add_notes(
    s,
    "Здравствуйте. ФинХелл — финансовый планировщик для частных инвесторов России. "
    "Мы не обещаем доходность: мы показываем диапазон исходов, просадку и вероятность достичь цели. "
    "Продукт уже работает как web-сервис и Android-приложение, а монетизация встроена в расчёты.",
)

# ===========================================================================
# 2. PROBLEM
# ===========================================================================
s = slide()
add_kicker(s, "01 / ПРОБЛЕМА")
add_title(s, "Капитал есть. Плана — нет.")
add_subtitle(
    s,
    "Частный инвестор выбирает между вкладом, ОФЗ, облигациями, недвижимостью и ипотекой — но не видит, чем рискует.",
)

problems = [
    ("01", "Одна цифра вместо диапазона", "Калькуляторы показывают доходность, но молчат о просадке, налогах и вероятности достичь цели."),
    ("02", "Совет дорогой и непрозрачный", "Персональный финансовый план стоит десятки тысяч рублей и доступен не каждому."),
    ("03", "Инструменты разрознены", "Вклад, облигации, ипотека и недвижимость считаются в разных приложениях и таблицах."),
]
badges = ["1 цифра", "30 000 ₽+", "5+ сервисов"]
for i, (num, title, body) in enumerate(problems):
    y = 1.95 + i * 1.42
    add_rect(s, 0.62, y, 7.15, 1.18, WHITE, GRAY_LIGHT, 0.8, radius=0.12)
    add_number(s, 0.88, y + 0.3, 0.48, num, GREEN, WHITE, 10)
    add_text(s, 1.55, y + 0.18, 4.75, 0.3, title, 14, INK, True)
    add_text(s, 1.55, y + 0.55, 5.85, 0.5, body, 10.5, GRAY, line=1.18)
    add_pill(s, 6.5, y + 0.2, 1.05, 0.28, badges[i], MINT, GREEN_DARK, 7.5)

# right stat panel
add_rect(s, 8.08, 1.95, 4.6, 4.18, INK, None, radius=0.08)
add_text(s, 8.4, 2.16, 3.9, 0.25, "РЫНОК УЖЕ ЗДЕСЬ", 8.5, GREEN_LIGHT, True, spc=120)
stats = [
    ("30+ млн", "брокерских счетов\nчастных инвесторов", "Мосбиржа, 2025"),
    ("14+ млн", "уникальных клиентов\nна рынке", "Мосбиржа, 2025"),
    ("10 000", "путей, чтобы увидеть риск,\nа не одну цифру", "ядро ФинХелл"),
]
for i, (big, label, source) in enumerate(stats):
    y = 2.52 + i * 1.25
    add_text(s, 8.4, y, 2.1, 0.42, big, 22, GREEN_LIGHT, True)
    add_text(s, 8.4, y + 0.4, 3.9, 0.42, label, 9.2, WHITE, line=1.12)
    add_text(s, 8.4, y + 0.85, 3.9, 0.2, source, 7.5, RGBColor(0x8F, 0xA8, 0x96))
    if i < 2:
        add_line(s, 8.4, y + 1.12, 12.35, y + 1.12, INK3, 0.75)

add_rect(s, 0.62, 6.28, 12.06, 0.58, MINT, None, radius=0.15)
add_text(
    s,
    0.9,
    6.28,
    11.5,
    0.58,
    "Нужен не прогноз, а диапазон исходов и цена ошибки.",
    13,
    GREEN_DARK,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_text(s, 0.62, 6.95, 11.5, 0.2, "Источник: ПАО «Московская Биржа», статистика по частным инвесторам, 2025.", 7.5, GRAY2)
add_footer(s, 2)
add_notes(
    s,
    "Проблема не в отсутствии информации, а в отсутствии понятного плана. "
    "Банковские калькуляторы обычно показывают одну цифру и не учитывают риск, налоги и просадку. "
    "Персональный совет стоит дорого, а таблицы в Excel слишком сложны для массового пользователя.",
)

# ===========================================================================
# 3. SOLUTION
# ===========================================================================
s = slide()
add_kicker(s, "02 / РЕШЕНИЕ")
add_title(s, "Один сервис: от калькулятора до плана капитала.")
add_subtitle(s, "Три уровня глубины — чтобы бесплатно попробовать, разобраться и заплатить за полный сценарий.")

cards = [
    ("01", "Калькуляторы", "7 бесплатных расчётов", "Ипотека, кредит, вклад, ОФЗ, облигации, недвижимость, инфляция. Без регистрации и токенов.", "0 ₽"),
    ("02", "Симулятор v1", "Пошаговый план", "Резерв, долги, вклады, облигации, акции, недвижимость. Понятный первый сценарий.", "Free"),
    ("03", "Оптимизатор v2", "Глубокий анализ", "3 уровня риска, 10–18 сценариев × 10 000 путей, стресс-тесты, налоги, AI.", "1 токен"),
]
card_audience = [
    "Для первого знакомства с расчётами",
    "Для первого плана на 3–10 лет",
    "Для глубокого анализа риска",
]
for i, (num, title, sub, body, price) in enumerate(cards):
    x = 0.62 + i * 4.08
    add_rect(s, x, 1.95, 3.82, 4.05, WHITE, GRAY_LIGHT, 0.8, radius=0.1)
    add_number(s, x + 0.28, 2.18, 0.45, num, GREEN if i < 2 else GOLD, WHITE, 9.5)
    add_text(s, x + 0.28, 2.82, 3.25, 0.3, title, 16, INK, True)
    add_text(s, x + 0.28, 3.16, 3.25, 0.3, sub, 10, GREEN_DARK, True)
    add_text(s, x + 0.28, 3.58, 3.22, 0.95, body, 10, GRAY, line=1.2)
    add_line(s, x + 0.28, 4.55, x + 3.5, 4.55, GRAY_LIGHT, 0.75)
    add_text(s, x + 0.28, 4.66, 3.2, 0.18, "ДЛЯ КОГО", 6.5, GREEN_DARK, True, spc=80)
    add_text(s, x + 0.28, 4.86, 3.2, 0.3, card_audience[i], 8.5, GRAY, line=1.1)
    add_pill(s, x + 0.28, 5.25, 1.2, 0.34, price, MINT if i < 2 else RGBColor(0xFB, 0xF1, 0xD9), GREEN_DARK if i < 2 else GOLD, 9)

add_rect(s, 0.62, 6.25, 12.06, 0.62, INK, None, radius=0.15)
add_text(
    s,
    0.9,
    6.25,
    11.6,
    0.62,
    "Не «куда вложить», а «что будет с капиталом при разных рисках».",
    13,
    GREEN_LIGHT,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_footer(s, 3)
add_notes(
    s,
    "Мы выстроили продукт как воронку. Бесплатные калькуляторы дают ценность сразу и не требуют регистрации. "
    "Симулятор v1 помогает собрать первый план. Оптимизатор v2 — это платный глубокий расчёт с Монте-Карло, "
    "стресс-тестами и AI-объяснением.",
)

# ===========================================================================
# 4. HOW IT WORKS
# ===========================================================================
s = slide(dark=True)
add_kicker(s, "03 / ПРОДУКТ", dark=True)
add_title(s, "От параметров до объяснения — один расчёт.", dark=True)
add_subtitle(
    s,
    "Детерминированное ядро считает, AI объясняет. Числа не покидают модель.",
    dark=True,
)

steps = [
    ("01", "Параметры", "Капитал, взнос, горизонт, цель, риск, ликвидность."),
    ("02", "Данные", "ЦБ РФ и MOEX ISS: ставки, инфляция, ОФЗ, ипотека."),
    ("03", "Модель", "10–18 сценариев × 10 000 путей Монте-Карло."),
    ("04", "Метрики", "P5–P95, VaR/CVaR, Sharpe, просадка, вероятность цели."),
    ("05", "Объяснение", "AI по JSON-контексту; валидатор блокирует выдуманные числа."),
]
step_tags = [
    ("ВХОД", "капитал · цель · риск"),
    ("ИСТОЧНИК", "ЦБ РФ · MOEX ISS"),
    ("ЯДРО", "Monte Carlo · 10k"),
    ("ВЫХОД", "P5–P95 · VaR · Sharpe"),
    ("ТЕКСТ", "JSON → AI → проверка"),
]
for i, (num, title, body) in enumerate(steps):
    x = 0.62 + i * 2.47
    add_rect(s, x, 2.0, 2.22, 3.2, INK2, INK3, 1.0, radius=0.12)
    add_number(s, x + 0.22, 2.22, 0.42, num, GREEN, WHITE, 9)
    add_text(s, x + 0.22, 2.82, 1.8, 0.3, title, 14, WHITE, True)
    add_text(s, x + 0.22, 3.2, 1.78, 1.25, body, 9.5, RGBColor(0xB8, 0xCB, 0xBD), line=1.2)
    add_line(s, x + 0.22, 4.55, x + 2.0, 4.55, INK3, 0.75)
    tag, tag_value = step_tags[i]
    add_text(s, x + 0.22, 4.68, 1.8, 0.2, tag, 7, GREEN_LIGHT, True, spc=80)
    add_text(s, x + 0.22, 4.9, 1.8, 0.3, tag_value, 7.8, RGBColor(0x8F, 0xA8, 0x96), line=1.05)
    if i < 4:
        add_text(s, x + 2.22, 3.35, 0.25, 0.3, "→", 16, GREEN, True, align=PP_ALIGN.CENTER)

add_pill(s, 0.62, 5.72, 2.1, 0.4, "10–60 секунд", INK2, GREEN_LIGHT, 9)
add_pill(s, 2.9, 5.72, 2.2, 0.4, "3 уровня риска", INK2, GREEN_LIGHT, 9)
add_pill(s, 5.28, 5.72, 3.3, 0.4, "AI не считает — объясняет", INK2, GREEN_LIGHT, 9)
add_text(s, 0.62, 6.45, 11.5, 0.4, "Один и тот же расчёт доступен на сайте и в Android-приложении.", 10, RGBColor(0x8F, 0xA8, 0x96))
add_footer(s, 4, dark=True)
add_notes(
    s,
    "Ключевая архитектурная идея: сначала детерминированный расчёт, потом объяснение. "
    "AI не генерирует цифры и не заменяет модель. Он получает готовый JSON и объясняет его человеческим языком. "
    "Валидатор сверяет числа, поэтому пользователь не увидит выдуманную доходность.",
)

# ===========================================================================
# 5. OPTIMIZER SCREENSHOT
# ===========================================================================
s = slide()
add_kicker(s, "04 / ИНТЕРФЕЙС")
add_title(s, "Результат, который можно объяснить.")
add_subtitle(s, "Не одна «красивая» цифра, а три уровня риска, диапазон P5–P95 и стресс-тесты.")

# screenshot card
add_rect(s, 0.62, 1.9, 8.1, 4.95, WHITE, GRAY_LIGHT, 0.8, radius=0.08)
add_pic_fit(s, ASSETS / "optimizer_clean_rounded.png", 0.72, 2.0, 7.9, 4.72)
add_text(s, 0.62, 6.92, 8.0, 0.2, "Реальный расчёт: 1 000 000 ₽ + 30 000 ₽/мес, горизонт 10 лет.", 7.5, GRAY2)

callouts = [
    ("Три уровня риска", "Консервативный, умеренный и агрессивный — рядом, на одних данных."),
    ("Честный диапазон", "P5–P95 и медиана. Видно не только «сколько», но и «насколько может просесть»."),
    ("AI-объяснение", "Модель объясняет готовый расчёт и сверяет каждое число с JSON."),
]
for i, (title, body) in enumerate(callouts):
    y = 1.9 + i * 1.55
    add_rect(s, 9.0, y, 3.72, 1.35, WHITE, GRAY_LIGHT, 0.8, radius=0.1)
    add_circle(s, 9.22, y + 0.2, 0.28, GREEN)
    add_text(s, 9.22, y + 0.2, 0.28, 0.28, "✓", 9, WHITE, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
    add_text(s, 9.62, y + 0.17, 2.9, 0.28, title, 11.5, INK, True)
    add_text(s, 9.62, y + 0.5, 2.85, 0.72, body, 8.8, GRAY, line=1.16)

add_footer(s, 5)
add_notes(
    s,
    "На экране — реальный расчёт: миллион рублей, тридцать тысяч в месяц, десять лет. "
    "Пользователь видит три уровня риска, вероятность достижения цели, просадку и коридор капитала. "
    "Это не прогноз одной цифры, а карта возможных исходов.",
)

# ===========================================================================
# 6. CALCULATORS + ANDROID
# ===========================================================================
s = slide()
add_kicker(s, "05 / ДИСТРИБУЦИЯ")
add_title(s, "Бесплатный вход и мобильный клиент.")
add_subtitle(s, "Калькуляторы снимают барьер входа. Android возвращает пользователя в продукт.")

add_rect(s, 0.62, 1.9, 7.15, 4.52, WHITE, GRAY_LIGHT, 0.8, radius=0.08)
add_pic_fit(s, ASSETS / "calculators_hero_rounded.png", 0.72, 2.0, 6.95, 4.3)

add_pill(s, 0.62, 6.52, 1.9, 0.32, "7 калькуляторов · 0 ₽", MINT, GREEN_DARK, 8.5)
add_pill(s, 2.65, 6.52, 2.2, 0.32, "светлая / тёмная тема", MINT, GREEN_DARK, 8.5)
add_pill(s, 5.0, 6.52, 1.8, 0.32, "без регистрации", MINT, GREEN_DARK, 8.5)

# phone mock
px, py = 8.22, 1.55
add_rect(s, px, py, 2.38, 4.95, INK, None, radius=0.12)
add_rect(s, px + 0.1, py + 0.16, 2.18, 4.62, INK2, None, radius=0.1)
add_circle(s, px + 0.24, py + 0.32, 0.26, GREEN)
add_text(s, px + 0.24, py + 0.32, 0.26, 0.26, "Ф", 7, WHITE, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
add_text(s, px + 0.57, py + 0.31, 1.0, 0.25, "ФинХелл", 8, WHITE, True)
add_pill(s, px + 1.55, py + 0.31, 0.5, 0.22, "48", INK3, GREEN_LIGHT, 6.5)
add_text(s, px + 0.24, py + 0.78, 1.8, 0.45, "Оптимизатор\nкапитала", 11, WHITE, True, line=0.95)
add_rect(s, px + 0.2, py + 1.38, 1.98, 0.9, GREEN, None, radius=0.1)
add_text(s, px + 0.34, py + 1.47, 1.7, 0.18, "P50 КАПИТАЛ", 5.5, WHITE, True, spc=40)
add_text(s, px + 0.34, py + 1.65, 1.7, 0.3, "10,5 млн ₽", 13, WHITE, True)
add_text(s, px + 0.34, py + 1.98, 1.7, 0.18, "цель 5 млн ₽ · 100%", 5.5, WHITE)

rows = [("Низкий", "15,0%", 0.62), ("Средний", "15,3%", 0.76), ("Высокий", "15,4%", 0.9)]
for i, (label, value, frac) in enumerate(rows):
    y = py + 2.48 + i * 0.43
    add_text(s, px + 0.24, y, 0.85, 0.18, label, 5.5, RGBColor(0xB8, 0xCB, 0xBD))
    add_text(s, px + 1.55, y - 0.01, 0.6, 0.2, value, 6.5, GREEN_LIGHT, True, align=PP_ALIGN.RIGHT)
    add_rect(s, px + 0.24, y + 0.18, 1.9, 0.06, INK3, None, radius=0.5)
    add_rect(s, px + 0.24, y + 0.18, 1.9 * frac, 0.06, GREEN, None, radius=0.5)
add_rect(s, px + 0.2, py + 3.95, 1.98, 0.36, GREEN, None, radius=0.12)
add_text(s, px + 0.2, py + 3.95, 1.98, 0.36, "Рассчитать план", 7, WHITE, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
add_text(s, px + 0.2, py + 4.45, 1.98, 0.2, "Оптимизатор   ·   Калькуляторы", 4.8, RGBColor(0x8F, 0xA8, 0x96), align=PP_ALIGN.CENTER)
add_text(s, px + 0.02, py + 5.05, 2.35, 0.2, "Android · v0.6.0", 7.5, GRAY, True, align=PP_ALIGN.CENTER)

add_footer(s, 6)
add_notes(
    s,
    "Бесплатные калькуляторы — это наш канал привлечения. Ими можно пользоваться без регистрации. "
    "Android-приложение уже собрано и опубликовано: v0.6.0, 54 мегабайта, тот же API и та же логика. "
    "Пользователь может начать с калькулятора, а затем перейти к полному расчёту.",
)

# ===========================================================================
# 7. TECHNOLOGY
# ===========================================================================
s = slide(dark=True)
add_kicker(s, "06 / ТЕХНОЛОГИЯ", dark=True)
add_title(s, "Инженерная база, а не прототип.", dark=True)
add_subtitle(s, "Один API для web и Android, детерминированное ядро и платежи с проверкой на сервере.", dark=True)

cols = [
    ("КЛИЕНТЫ", ["Web · Sber-style UI", "Android · Flutter", "светлая / тёмная тема"]),
    ("API", ["FastAPI · 34 endpoint", "auth · jobs · billing", "AI · SSE · webhooks"]),
    ("ЯДРО", ["Monte Carlo · 10k путей", "18 сценариев · 3 риска", "налоги · NPV/IRR"]),
    ("ДАННЫЕ", ["ЦБ РФ · MOEX ISS", "кэш · fallback", "SQLite · журналы"]),
]
for i, (head, items) in enumerate(cols):
    x = 0.62 + i * 2.28
    add_rect(s, x, 1.98, 2.02, 3.35, INK2, INK3, 1.0, radius=0.1)
    add_text(s, x + 0.2, 2.16, 1.65, 0.25, head, 8, GREEN_LIGHT, True, spc=100)
    for j, item in enumerate(items):
        add_text(s, x + 0.2, 2.6 + j * 0.66, 1.65, 0.55, item, 8.5, WHITE, line=1.1)
    if i < 3:
        add_text(s, x + 2.02, 3.35, 0.25, 0.3, "→", 14, GREEN, True, align=PP_ALIGN.CENTER)

metrics = [("31k", "строк кода"), ("34", "API endpoint"), ("86", "автотестов"), ("10k", "путей на сценарий")]
for i, (big, label) in enumerate(metrics):
    x = 9.85
    y = 1.98 + i * 0.86
    add_text(s, x, y, 1.1, 0.35, big, 20, GREEN_LIGHT, True)
    add_text(s, x + 1.05, y + 0.06, 1.9, 0.25, label, 8, RGBColor(0xB8, 0xCB, 0xBD))

add_rect(s, 0.62, 5.62, 12.06, 0.62, INK2, INK3, 0.8, radius=0.12)
add_text(
    s,
    0.88,
    5.62,
    11.55,
    0.62,
    "PBKDF2 210k  ·  HMAC-токены  ·  идемпотентные платежи  ·  проверка webhook  ·  секреты в env",
    9.5,
    GREEN_LIGHT,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_text(s, 0.62, 6.55, 11.5, 0.3, "Стек выбран под быстрый запуск и низкую стоимость инфраструктуры: Python + SQLite + Flutter.", 9, RGBColor(0x8F, 0xA8, 0x96))
add_footer(s, 7, dark=True)
add_notes(
    s,
    "Технологически это не ноутбучный прототип. У нас 31 тысяча строк кода, 34 endpoint, 86 автотестов. "
    "Ядро на чистом Python считает 10 тысяч путей на сценарий. Платежи идут через ЮKassa с повторной проверкой "
    "статуса и идемпотентностью. Всё это уже работает в web и Android.",
)

# ===========================================================================
# 8. TRACTION
# ===========================================================================
s = slide()
add_kicker(s, "07 / ГОТОВНОСТЬ")
add_title(s, "MVP уже работает. Нужен масштаб.")
add_subtitle(s, "Продукт, платежи и мобильный клиент собраны. Следующий шаг — пилот и рост.")

kpis = [
    ("7", "калькуляторов"),
    ("10 000", "путей на сценарий"),
    ("18", "сценариев"),
    ("34", "API endpoint"),
    ("86", "автотестов"),
    ("v0.6.0", "Android APK"),
]
for i, (big, label) in enumerate(kpis):
    x = 0.62 + (i % 3) * 2.42
    y = 1.95 + (i // 3) * 1.58
    add_rect(s, x, y, 2.2, 1.42, WHITE, GRAY_LIGHT, 0.8, radius=0.1)
    add_text(s, x + 0.2, y + 0.18, 1.8, 0.45, big, 24, GREEN_DARK, True)
    add_text(s, x + 0.2, y + 0.82, 1.8, 0.3, label, 8.5, GRAY)

add_rect(s, 0.62, 5.1, 7.04, 0.85, INK, None, radius=0.1)
add_text(s, 0.85, 5.2, 6.5, 0.2, "СЛЕДУЮЩИЙ ШАГ", 7.5, GREEN_LIGHT, True, spc=80)
add_text(
    s,
    0.85,
    5.42,
    6.55,
    0.35,
    "Пилот 1 000 пользователей  ·  production-платежи  ·  iOS/PWA",
    9.5,
    WHITE,
    True,
)

add_rect(s, 8.15, 1.95, 4.53, 4.05, INK, None, radius=0.08)
add_text(s, 8.45, 2.15, 3.9, 0.25, "ЧТО УЖЕ СДЕЛАНО", 8, GREEN_LIGHT, True, spc=100)
add_checklist(
    s,
    8.45,
    2.55,
    3.9,
    2.1,
    [
        "Web-версия и 7 калькуляторов",
        "Авторизация, токены, Premium",
        "ЮKassa + демо-оплата и вебхуки",
        "Android APK и CI-сборка",
        "AI-объяснение с валидатором",
        "Документация и 86 тестов",
    ],
    size=8.8,
    color=WHITE,
    gap=8,
)
add_line(s, 8.45, 4.42, 12.35, 4.42, INK3, 0.75)
add_text(s, 8.45, 4.55, 3.9, 0.2, "ЦЕЛЬ НА 12 МЕСЯЦЕВ", 7.5, GREEN_LIGHT, True, spc=80)
add_text(s, 8.45, 4.82, 3.9, 0.25, "30 000 MAU · 2 000 платящих", 9.2, WHITE, True)
add_text(s, 8.45, 5.12, 3.9, 0.25, "6 млн ₽ ARR · 3 партнёрства", 8.6, RGBColor(0xB8, 0xCB, 0xBD))
add_text(s, 8.45, 5.42, 3.9, 0.25, "99,9% uptime · пилот с банком", 8.6, RGBColor(0xB8, 0xCB, 0xBD))

add_rect(s, 0.62, 6.15, 12.06, 0.62, MINT, None, radius=0.15)
add_text(
    s,
    0.9,
    6.15,
    11.6,
    0.62,
    "Статус: выручки пока нет. Продукт готов к пилоту и платёжному запуску.",
    12,
    GREEN_DARK,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_footer(s, 8)
add_notes(
    s,
    "Мы честно находимся на этапе до выручки. Но продукт уже не концепт: есть web, Android, платежи, "
    "подписка, рекламные слоты и 86 тестов. Грант нужен, чтобы превратить готовый MVP в устойчивый бизнес.",
)

# ===========================================================================
# 9. MARKET
# ===========================================================================
s = slide()
add_kicker(s, "08 / РЫНОК")
add_title(s, "Большой рынок, которому не хватает глубины.")
add_subtitle(s, "Считаем не «весь финтех», а пользователей, которым нужен план капитала.")

market = [
    ("TAM", "14+ млн", "частных инвесторов", "25 млрд ₽/год", 1.0),
    ("SAM", "3,5 млн", "планируют горизонт 3+ года", "6,3 млрд ₽/год", 0.55),
    ("SOM", "150 тыс.", "MAU к 2028 году", "42 млн ₽/год", 0.28),
]
for i, (label, big, desc, money, frac) in enumerate(market):
    y = 2.0 + i * 1.38
    add_text(s, 0.62, y, 0.7, 0.25, label, 8.5, GREEN, True, spc=80)
    add_text(s, 1.35, y - 0.08, 2.3, 0.4, big, 21, INK, True)
    add_text(s, 3.9, y + 0.02, 2.0, 0.25, desc, 8.5, GRAY)
    add_text(s, 6.1, y - 0.02, 1.9, 0.3, money, 11, GREEN_DARK, True)
    add_rect(s, 1.35, y + 0.52, 5.55, 0.16, GRAY_LIGHT, None, radius=0.5)
    add_rect(s, 1.35, y + 0.52, 5.55 * frac, 0.16, GREEN, None, radius=0.5)

add_rect(s, 8.2, 1.98, 4.48, 4.28, INK, None, radius=0.08)
add_text(s, 8.5, 2.18, 3.9, 0.25, "ЧТО ДВИЖЕТ РЫНОК", 8, GREEN_LIGHT, True, spc=100)
drivers = [
    ("30+ млн", "брокерских счетов — массовый розничный инвестор"),
    ("Ставки снижаются", "переток из вкладов в облигации и долгосрочные стратегии"),
    ("Импортозамещение", "зарубежные планировщики недоступны"),
    ("AI удешевляет", "объяснение, но требует проверки чисел"),
]
for i, (head, body) in enumerate(drivers):
    y = 2.58 + i * 0.92
    add_text(s, 8.5, y, 3.9, 0.22, head, 9.2, GREEN_LIGHT, True)
    add_text(s, 8.5, y + 0.22, 3.85, 0.42, body, 7.6, RGBColor(0xB8, 0xCB, 0xBD), line=1.12)
    if i < 3:
        add_line(s, 8.5, y + 0.76, 12.35, y + 0.76, INK3, 0.75)

add_text(
    s,
    0.62,
    6.72,
    12.0,
    0.3,
    "Оценка Finhell: TAM = 14 млн × 1 800 ₽/год; SAM = 3,5 млн × 1 800 ₽/год; SOM = 150 тыс. MAU × 10% × 2 400 ₽ + реклама. База — данные Мосбиржи, 2025.",
    6.8,
    GRAY2,
)
add_footer(s, 9)
add_notes(
    s,
    "Мы не говорим, что весь финтех — наш рынок. TAM — частные инвесторы, SAM — те, кто планирует горизонт от трёх лет, "
    "SOM — реалистичная доля к 2028 году. Даже консервативный сценарий даёт десятки миллионов рублей выручки.",
)

# ===========================================================================
# 10. BUSINESS MODEL
# ===========================================================================
s = slide(dark=True)
add_kicker(s, "09 / МОНЕТИЗАЦИЯ", dark=True)
add_title(s, "Пользователь платит за глубину, а не за доступ.", dark=True)
add_subtitle(s, "Бесплатные калькуляторы приводят пользователя, токены и Premium монетизируют расчёты.", dark=True)

models = [
    ("ТОКЕНЫ", "149 / 349 / 990 ₽", "50 / 150 / 500 токенов. 1 токен за расчёт. Rewarded-реклама +5 токенов."),
    ("PREMIUM", "399 ₽/мес · 2 990 ₽/год", "Расчёты без токенов, без рекламы и партнёрских блоков. AI включён."),
    ("РЕКЛАМА И ПАРТНЁРЫ", "AdSense / AdMob", "Банки и брокеры в офферах. Только для бесплатного режима."),
]
model_tags = ["Для точечных расчётов", "Для регулярного планирования", "Для бесплатной аудитории"]
for i, (title, price, body) in enumerate(models):
    x = 0.62 + i * 4.08
    add_rect(s, x, 1.98, 3.82, 2.72, INK2, INK3, 1.0, radius=0.1)
    add_text(s, x + 0.26, 2.18, 3.2, 0.22, title, 8, GREEN_LIGHT, True, spc=100)
    add_text(s, x + 0.26, 2.52, 3.3, 0.5, price, 17, WHITE, True)
    add_text(s, x + 0.26, 3.15, 3.25, 0.85, body, 9.2, RGBColor(0xB8, 0xCB, 0xBD), line=1.2)
    add_line(s, x + 0.26, 4.02, x + 3.5, 4.02, INK3, 0.75)
    add_pill(s, x + 0.26, 4.15, 2.55, 0.3, model_tags[i], INK3, GREEN_LIGHT, 7.5)

add_rect(s, 0.62, 5.02, 12.06, 0.55, INK2, INK3, 0.8, radius=0.12)
funnel = ["Калькуляторы", "Регистрация", "Первый расчёт", "Пакет / Premium"]
for i, item in enumerate(funnel):
    x = 0.9 + i * 3.0
    add_text(s, x, 5.02, 2.4, 0.55, item, 9.5, GREEN_LIGHT, True, valign=MSO_ANCHOR.MIDDLE)
    if i < 3:
        add_text(s, x + 2.45, 5.02, 0.4, 0.55, "→", 12, GREEN, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)

add_text(s, 0.62, 5.92, 11.5, 0.25, "ЦЕЛЕВАЯ ЭКОНОМИКА", 8, GREEN_LIGHT, True, spc=100)
econ = [("2 400 ₽", "ARPPU / год"), ("10%", "платящих"), ("300 ₽", "CAC"), ("1 800 ₽", "LTV"), ("6x", "LTV / CAC")]
for i, (big, label) in enumerate(econ):
    x = 0.62 + i * 2.42
    add_text(s, x, 6.22, 1.5, 0.35, big, 18, WHITE, True)
    add_text(s, x, 6.62, 1.8, 0.22, label, 7.5, RGBColor(0x8F, 0xA8, 0x96))
add_footer(s, 10, dark=True)
add_notes(
    s,
    "Модель простая: бесплатные калькуляторы, платные глубокие расчёты и подписка. "
    "Токены позволяют платить по факту, Premium — для тех, кто планирует вдолгую. "
    "Реклама и партнёрские офферы работают только в бесплатном режиме и не мешают платящим пользователям.",
)

# ===========================================================================
# 11. COMPETITION
# ===========================================================================
s = slide()
add_kicker(s, "10 / КОНКУРЕНЦИЯ")
add_title(s, "Глубина там, где банки упрощают.")
add_subtitle(s, "Мы не конкурируем за брокерский счёт. Мы объясняем, что с ним будет.")

headers = ["Продукт", "Сценарии", "Риск", "Данные РФ", "AI", "Цена"]
widths = [3.15, 2.2, 1.35, 1.65, 1.75, 1.3]
xs = [0.62]
for w in widths[:-1]:
    xs.append(xs[-1] + w)
add_rect(s, 0.62, 1.95, 11.4, 0.46, INK, None, radius=0.06)
for x, w, h in zip(xs, widths, headers):
    add_text(s, x + 0.1, 1.95, w - 0.15, 0.46, h, 8.2, WHITE, True, valign=MSO_ANCHOR.MIDDLE)

rows = [
    ("Банковские приложения", "Простые калькуляторы", "—", "Данные банка", "Чат", "0 ₽"),
    ("Робо-эдвайзеры", "Портфель", "Ограниченно", "Рыночные", "—", "от 50 000 ₽"),
    ("Excel / шаблоны", "Гибко", "Вручную", "—", "—", "0 ₽"),
    ("Финсоветник", "Индивидуально", "Глубоко", "Да", "—", "от 30 000 ₽"),
    ("ФинХелл", "10–18 × 10 000 путей", "3 уровня", "ЦБ / MOEX", "AI + валидатор", "от 149 ₽"),
]
for r, row in enumerate(rows):
    y = 2.47 + r * 0.7
    is_last = r == len(rows) - 1
    fill = GREEN if is_last else (WHITE if r % 2 == 0 else MINT2)
    add_rect(s, 0.62, y, 11.4, 0.64, fill, None, radius=0.04)
    for c, (x, w, value) in enumerate(zip(xs, widths, row)):
        color = WHITE if is_last else (INK if c == 0 else GRAY)
        add_text(
            s,
            x + 0.1,
            y,
            w - 0.15,
            0.64,
            value,
            8.2 if c == 0 else 7.8,
            color,
            c == 0,
            valign=MSO_ANCHOR.MIDDLE,
        )

add_text(
    s,
    0.62,
    6.55,
    11.8,
    0.35,
    "Наше преимущество — не доступ к рынку, а объяснение риска. Это дополняет банк, а не заменяет его.",
    9,
    GRAY,
)
add_footer(s, 11)
add_notes(
    s,
    "Банковские приложения дают простые калькуляторы, робо-эдвайзеры — портфель, консультанты — индивидуальный совет. "
    "Мы находимся между ними: глубже калькулятора, дешевле консультанта, прозрачнее чёрного ящика. "
    "Наш продукт дополняет банк, а не конкурирует с ним за брокерский счёт.",
)

# ===========================================================================
# 12. TEAM
# ===========================================================================
s = slide()
add_kicker(s, "11 / КОМАНДА")
add_title(s, "Ядро собрано. Усилим его на грант.")
add_subtitle(s, "Продукт, финансовая экспертиза и рост — три роли, которые закрывают ключевые риски.")

team = [
    ("Продукт и разработка", "Full-stack", "FastAPI, Python, Flutter, web. MVP, 86 тестов, CI и Android-релиз."),
    ("Финансы и риск", "Консультант", "Валидация моделей, сценариев, налогов и стресс-тестов."),
    ("Рост и партнёрства", "Советник", "Каналы, банки и брокеры, контент, работа с ранними пользователями."),
]
team_outcomes = [
    ["Релизы каждые 2 недели", "Стабильность 99,9%"],
    ["Валидация модели", "Налоги и стресс-тесты"],
    ["3 партнёрства", "30 000 MAU"],
]
for i, (role, tag, body) in enumerate(team):
    x = 0.62 + i * 4.08
    add_rect(s, x, 1.98, 3.82, 3.25, WHITE, GRAY_LIGHT, 0.8, radius=0.1)
    add_circle(s, x + 0.28, 2.2, 0.52, GREEN if i == 0 else MINT)
    add_text(s, x + 0.28, 2.2, 0.52, 0.52, str(i + 1), 13, WHITE if i == 0 else GREEN_DARK, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
    add_text(s, x + 0.28, 2.9, 3.2, 0.5, role, 14, INK, True, line=1.0)
    add_pill(s, x + 0.28, 3.48, 1.45, 0.3, tag, MINT, GREEN_DARK, 7.5)
    add_text(s, x + 0.28, 3.95, 3.25, 0.55, body, 9.5, GRAY, line=1.2)
    add_line(s, x + 0.28, 4.55, x + 3.5, 4.55, GRAY_LIGHT, 0.75)
    add_checklist(s, x + 0.28, 4.65, 3.25, 0.45, team_outcomes[i], size=7.8, color=GREEN_DARK, gap=3)

add_rect(s, 0.62, 5.55, 12.06, 0.62, INK, None, radius=0.15)
add_text(
    s,
    0.9,
    5.55,
    11.5,
    0.62,
    "На грант: backend-разработчик  ·  growth-маркетолог  ·  QA/DevOps (part-time)",
    11,
    GREEN_LIGHT,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_text(s, 0.62, 6.45, 11.5, 0.35, "Ключевые компетенции уже внутри: продукт, код, финансовая модель и понимание российского рынка.", 9, GRAY)
add_footer(s, 12)
add_notes(
    s,
    "Команда небольшая, но ядро уже собрано: продукт и разработка, финансовая экспертиза и рост. "
    "Грант позволит нанять backend-разработчика, growth-маркетолога и part-time QA/DevOps, "
    "чтобы ускорить запуск и не потерять качество.",
)

# ===========================================================================
# 13. ROADMAP
# ===========================================================================
s = slide(dark=True)
add_kicker(s, "12 / ПЛАН", dark=True)
add_title(s, "12 месяцев до устойчивого продукта.", dark=True)
add_subtitle(s, "Четыре квартала от production-платежей до 30 000 MAU.", dark=True)

phases = [
    ("M1–M3", "Запуск", "Production-платежи, юридические документы, security-аудит, 1 000 бета-пользователей."),
    ("M4–M6", "Расширение", "iOS/PWA, B2B API, 5 000 MAU, первые партнёрства."),
    ("M7–M9", "Рост", "Контент и SEO, 3 партнёрства, 15 000 MAU."),
    ("M10–M12", "Экономика", "30 000 MAU, 2 000 платящих, 6 млн ₽ ARR."),
]
phase_results = [
    "Платежи в проде · 1 000 бета",
    "iOS/PWA · B2B API · 5 000 MAU",
    "3 партнёрства · 15 000 MAU",
    "30 000 MAU · 6 млн ₽ ARR",
]
add_line(s, 1.0, 2.55, 12.3, 2.55, INK3, 3)
for i, (period, title, body) in enumerate(phases):
    x = 0.62 + i * 3.1
    add_circle(s, x + 0.1, 2.38, 0.34, GREEN if i < 3 else GOLD)
    add_text(s, x + 0.1, 2.38, 0.34, 0.34, str(i + 1), 8, WHITE, True, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
    add_rect(s, x, 2.9, 2.8, 2.15, INK2, INK3, 0.8, radius=0.1)
    add_text(s, x + 0.2, 3.05, 2.4, 0.25, period, 8, GREEN_LIGHT, True, spc=80)
    add_text(s, x + 0.2, 3.32, 2.4, 0.35, title, 14, WHITE, True)
    add_text(s, x + 0.2, 3.72, 2.42, 0.6, body, 8.8, RGBColor(0xB8, 0xCB, 0xBD), line=1.18)
    add_line(s, x + 0.2, 4.38, x + 2.6, 4.38, INK3, 0.75)
    add_text(s, x + 0.2, 4.48, 2.4, 0.18, "РЕЗУЛЬТАТ", 6.5, GREEN_LIGHT, True, spc=80)
    add_text(s, x + 0.2, 4.64, 2.42, 0.35, phase_results[i], 8, RGBColor(0xB8, 0xCB, 0xBD), line=1.1)

add_rect(s, 0.62, 5.35, 12.06, 0.62, INK2, INK3, 0.8, radius=0.12)
add_text(
    s,
    0.9,
    5.35,
    11.5,
    0.62,
    "KPI гранта: 30k MAU  ·  2k платящих  ·  6M ₽ ARR  ·  3 партнёрства  ·  99,9% uptime",
    10.5,
    GREEN_LIGHT,
    True,
    valign=MSO_ANCHOR.MIDDLE,
)
add_text(s, 0.62, 6.35, 11.5, 0.35, "Каждый квартал заканчивается измеримым результатом, а не только релизом.", 9, RGBColor(0x8F, 0xA8, 0x96))
add_footer(s, 13, dark=True)
add_notes(
    s,
    "План на 12 месяцев разбит на четыре измеримых квартала. Сначала production-платежи и юридическая упаковка, "
    "затем iOS/PWA и B2B API, потом партнёрства и рост, в конце — экономика и 30 тысяч MAU. "
    "KPI привязаны к гранту и проверяются поквартально.",
)

# ===========================================================================
# 14. GRANT REQUEST
# ===========================================================================
s = slide()
add_kicker(s, "13 / ЗАПРОС")
add_title(s, "4 млн ₽ на 12 месяцев.")
add_subtitle(s, "Грант закрывает разработку, запуск платежей и выход на первых 30 000 пользователей.")

# donut chart
chart_data = ChartData()
chart_data.categories = ["Команда", "Маркетинг", "Инфраструктура", "Юридика", "Резерв"]
chart_data.add_series("Бюджет", (2.0, 0.7, 0.5, 0.3, 0.5))
chart = s.shapes.add_chart(
    XL_CHART_TYPE.DOUGHNUT, Inches(0.62), Inches(1.95), Inches(5.3), Inches(4.35), chart_data
).chart
chart.has_title = False
chart.has_legend = False
chart.font.name = FONT
chart.font.size = Pt(8)
plot = chart.plots[0]
plot.has_data_labels = False
try:
    plot.donut_hole_size = 58
except Exception:
    pass
colors = [GREEN, GREEN_LIGHT, GOLD, BLUE, GRAY_LIGHT]
for i, point in enumerate(plot.series[0].points):
    point.format.fill.solid()
    point.format.fill.fore_color.rgb = colors[i]
    point.format.line.color.rgb = PAPER
    point.format.line.width = Pt(2)
add_text(s, 2.2, 3.55, 2.15, 0.45, "4,0", 32, INK, True, align=PP_ALIGN.CENTER)
add_text(s, 2.2, 4.0, 2.15, 0.3, "млн ₽", 12, GRAY, align=PP_ALIGN.CENTER)

budget = [
    ("Команда", "2 000 000 ₽", "50%", GREEN),
    ("Маркетинг", "700 000 ₽", "17,5%", GREEN_LIGHT),
    ("Инфраструктура и безопасность", "500 000 ₽", "12,5%", GOLD),
    ("Юридика и бухгалтерия", "300 000 ₽", "7,5%", BLUE),
    ("Резерв", "500 000 ₽", "12,5%", GRAY_LIGHT),
]
for i, (label, amount, pct, color) in enumerate(budget):
    y = 2.02 + i * 0.62
    add_circle(s, 6.15, y + 0.08, 0.16, color)
    add_text(s, 6.45, y, 2.9, 0.22, label, 8.2, INK, True)
    add_text(s, 9.45, y, 1.1, 0.22, amount, 8.2, INK, True, align=PP_ALIGN.RIGHT)
    add_text(s, 10.65, y, 0.75, 0.22, pct, 8.2, GRAY, align=PP_ALIGN.RIGHT)

add_rect(s, 6.15, 5.25, 5.95, 1.18, INK, None, radius=0.1)
add_text(s, 6.4, 5.4, 5.4, 0.22, "ЧТО ПОЛУЧИТ ГРАНТ", 7.5, GREEN_LIGHT, True, spc=80)
add_text(
    s,
    6.4,
    5.66,
    5.45,
    0.7,
    "Production-платежи  ·  iOS/PWA и B2B API\n30k MAU и 2k платящих  ·  3 партнёрства  ·  6M ₽ ARR",
    8.4,
    WHITE,
    True,
    line=1.25,
)
add_text(s, 0.62, 6.75, 11.5, 0.3, "Формат: грант на развитие продукта и выход на рынок. Бюджет — целевая раскладка на 12 месяцев.", 7.5, GRAY2)
add_footer(s, 14)
add_notes(
    s,
    "Мы запрашиваем 4 миллиона рублей на 12 месяцев. Половина бюджета — команда, которая ускорит разработку. "
    "Остальное — маркетинг, инфраструктура, юридическая упаковка и резерв. "
    "Результат гранта: production-платежи, 30 тысяч MAU, 2 тысячи платящих и 6 миллионов ARR.",
)

# ===========================================================================
# 15. RISKS
# ===========================================================================
s = slide()
add_kicker(s, "14 / РИСКИ")
add_title(s, "Риски понятны и управляемы.")
add_subtitle(s, "Каждый риск закрыт продуктовым или инженерным решением.")

risks = [
    ("Регулирование", "Не инвестиционная рекомендация. Дисклеймеры, без брокерской лицензии и приёма средств."),
    ("Данные", "Кэш и fallback. У каждой цифры — источник, время и пометка демо/fallback."),
    ("AI-галлюцинации", "AI только объясняет. Валидатор сверяет числа с детерминированным JSON."),
    ("Платежи", "ЮKassa, проверка webhook, идемпотентность, демо-режим для тестов."),
    ("Конкуренция", "Ниша глубины: сценарии, стресс-тесты, российские налоги и данные."),
    ("Безопасность", "PBKDF2 210k, HMAC-токены, секреты в env, 86 автотестов."),
]
for i, (risk, mitigation) in enumerate(risks):
    y = 1.92 + i * 0.78
    add_rect(s, 0.62, y, 12.06, 0.68, WHITE, GRAY_LIGHT, 0.8, radius=0.08)
    add_number(s, 0.82, y + 0.16, 0.36, str(i + 1), MINT if i % 2 else GREEN, GREEN_DARK if i % 2 else WHITE, 8)
    add_text(s, 1.38, y, 2.25, 0.68, risk, 10.5, INK, True, valign=MSO_ANCHOR.MIDDLE)
    add_text(s, 3.75, y, 8.65, 0.68, mitigation, 8.8, GRAY, valign=MSO_ANCHOR.MIDDLE, line=1.1)

add_text(s, 0.62, 6.75, 11.5, 0.25, "Отдельный контур: демо-режим платежей, fallback макроданных и шаблонный AI-режим без ключей.", 7.5, GRAY2)
add_footer(s, 15)
add_notes(
    s,
    "Мы не делаем вид, что рисков нет. Регулирование закрыто дисклеймерами и отсутствием брокерской лицензии. "
    "Данные — кэшем и fallback. AI — валидатором. Платежи — проверкой webhook и идемпотентностью. "
    "Безопасность — PBKDF2, HMAC и тестами.",
)

# ===========================================================================
# 16. FINAL
# ===========================================================================
s = slide(dark=True)
add_circle(s, 9.1, 1.0, 4.9, INK2)
add_circle(s, 10.0, 1.9, 3.1, INK3)
add_logo(s, 0.62, 0.55, 0.36, dark=True)
add_kicker(s, "ФИНХЕЛЛ · 2026", dark=True, y=1.25)
add_text(s, 0.62, 1.72, 8.2, 0.9, "Делаем риск видимым.", 42, WHITE, True, line=0.95)
add_text(
    s,
    0.62,
    2.68,
    7.7,
    0.85,
    "ФинХелл — финансовый планировщик для частных инвесторов России.",
    15,
    GREEN_LIGHT,
    True,
    line=1.2,
)
add_text(
    s,
    0.62,
    3.85,
    6.7,
    0.8,
    "Готовы к пилоту, партнёрствам и обсуждению гранта.",
    11,
    RGBColor(0xC7, 0xD8, 0xCC),
)

contact = [
    ("GitHub", "github.com/user569name/finhell"),
    ("Android", "APK v0.6.0 · 54 МБ"),
    ("Демо", "стенд по запросу"),
]
for i, (label, value) in enumerate(contact):
    y = 4.55 + i * 0.55
    add_text(s, 0.62, y, 0.9, 0.25, label, 7.5, GREEN_LIGHT, True, spc=60)
    add_text(s, 1.55, y - 0.02, 4.7, 0.28, value, 9.5, WHITE)

add_rect(s, 9.7, 4.15, 2.1, 2.1, WHITE, None, radius=0.08)
add_pic_fit(s, ASSETS / "qr_github.png", 9.83, 4.28, 1.84, 1.84)
add_text(s, 9.55, 6.3, 2.4, 0.22, "Открыть репозиторий", 7.5, GREEN_LIGHT, True, align=PP_ALIGN.CENTER)

add_text(s, 0.62, 6.85, 7.0, 0.25, "Спасибо. Готовы к вопросам.", 8.5, RGBColor(0x8F, 0xA8, 0x96))
add_footer(s, 16, dark=True)
add_notes(
    s,
    "Спасибо за внимание. ФинХелл уже работает, и нам нужен грант, чтобы ускорить запуск платежей, "
    "мобильную экспансию и выход на первых 30 тысяч пользователей. Готовы показать демо и ответить на вопросы.",
)

# ===========================================================================
# 17. APPENDIX
# ===========================================================================
s = slide()
add_kicker(s, "ПРИЛОЖЕНИЕ")
add_title(s, "Допущения и источники.")
add_subtitle(s, "Чтобы каждая цифра в презентации можно было проверить и пересчитать.")

col1 = [
    ("Рынок", ["TAM = 14 млн × 1 800 ₽/год = 25,2 млрд ₽", "SAM = 3,5 млн × 1 800 ₽/год = 6,3 млрд ₽", "SOM = 150 тыс. MAU × 10% × 2 400 ₽ + 6 млн ₽ рекламы = 42 млн ₽/год"]),
    ("Экономика", ["ARPPU 2 400 ₽/год", "CAC 300 ₽ · LTV 1 800 ₽ · LTV/CAC 6x — на платящего", "Целевая доля платящих — 10%"]),
]
for i, (head, items) in enumerate(col1):
    x = 0.62 + i * 6.15
    add_text(s, x, 1.95, 5.5, 0.25, head.upper(), 8, GREEN, True, spc=100)
    for j, item in enumerate(items):
        add_text(s, x, 2.35 + j * 0.72, 5.45, 0.65, "— " + item, 9.2, INK, line=1.15)

add_text(s, 0.62, 4.55, 5.5, 0.25, "ИСТОЧНИКИ", 8, GREEN, True, spc=100)
sources = [
    "ПАО «Московская Биржа», статистика по частным инвесторам, 2025.",
    "Банк России: ключевая ставка, инфляция, статистика финансового рынка.",
    "Внутренние метрики проекта: 86 тестов, 34 endpoint, 31k строк кода.",
    "Оценки рынка — расчёт Finhell, а не внешний прогноз.",
]
for j, item in enumerate(sources):
    add_text(s, 0.62, 4.92 + j * 0.42, 11.8, 0.35, "— " + item, 8.6, GRAY, line=1.1)

add_rect(s, 0.62, 6.65, 12.06, 0.35, MINT, None, radius=0.3)
add_text(s, 0.85, 6.65, 11.6, 0.35, "Финансовая модель — целевые показатели, а не гарантия доходности.", 8, GREEN_DARK, True, valign=MSO_ANCHOR.MIDDLE)
add_footer(s, 17)
add_notes(
    s,
    "В приложении — все допущения, которые мы использовали. Рынок считаем снизу вверх, от количества инвесторов и ARPU. "
    "Экономика — целевая, а не фактическая. Источники — Мосбиржа, Банк России и внутренние метрики проекта.",
)

prs.save(OUT)
print("saved", OUT)
print("slides", len(prs.slides))
