import json
import os
import re
import sys

REPO = os.path.dirname(os.path.abspath(__file__))

# Both boards share one matrix, so a .vil exported from either fits both.
BOARDS = {
    '2key': ('imprint_function_row_2key_bottom_row', 'LAYOUT_fun'),
    '5key': ('imprint_function_row_5key_bottom_row', 'LAYOUT_fun_full_bottom_row'),
}
if len(sys.argv) > 2 or (len(sys.argv) == 2 and sys.argv[1] not in BOARDS):
    sys.exit('usage: vil2keymap.py [' + '|'.join(BOARDS) + ']')
BOARD, MACRO = BOARDS[sys.argv[1] if len(sys.argv) == 2 else '2key']
KEYBOARD = os.path.join(REPO, 'keyboards/cyboard/imprint', BOARD)

VIL = os.path.join(REPO, 'cyboard-imprint-custom.vil')
INFO = os.path.join(KEYBOARD, 'info.json')
OUT = os.path.join(KEYBOARD, 'keymaps/vial/keymap.c')

ALIASES = {
    'KC_BSLASH': 'KC_BSLS',
    'KC_BSPACE': 'KC_BSPC',
    'KC_COMMA': 'KC_COMM',
    'KC_DELETE': 'KC_DEL',
    'KC_ENTER': 'KC_ENT',
    'KC_EQUAL': 'KC_EQL',
    'KC_ESCAPE': 'KC_ESC',
    'KC_GRAVE': 'KC_GRV',
    'KC_LBRACKET': 'KC_LBRC',
    'KC_LCTRL': 'KC_LCTL',
    'KC_LSHIFT': 'KC_LSFT',
    'KC_MINUS': 'KC_MINS',
    'KC_QUOTE': 'KC_QUOT',
    'KC_RBRACKET': 'KC_RBRC',
    'KC_RSHIFT': 'KC_RSFT',
    'KC_SCOLON': 'KC_SCLN',
    'KC_SLASH': 'KC_SLSH',
    'KC_SPACE': 'KC_SPC',
    'KC_TRNS': '_______',
}

# USERnn indices follow the enum order in keyboards/cyboard/cyboard.h.
USER = [
    'LEFT_POINTER_DEFAULT_DPI_FORWARD',
    'LEFT_POINTER_DEFAULT_DPI_REVERSE',
    'LEFT_POINTER_SNIPING_DPI_FORWARD',
    'LEFT_POINTER_SNIPING_DPI_REVERSE',
    'LEFT_SNIPING_MODE',
    'LEFT_SNIPING_MODE_TOGGLE',
    'LEFT_DRAGSCROLL_MODE',
    'LEFT_DRAGSCROLL_MODE_TOGGLE',
    'RIGHT_POINTER_DEFAULT_DPI_FORWARD',
    'RIGHT_POINTER_DEFAULT_DPI_REVERSE',
    'RIGHT_POINTER_SNIPING_DPI_FORWARD',
    'RIGHT_POINTER_SNIPING_DPI_REVERSE',
    'RIGHT_SNIPING_MODE',
    'RIGHT_SNIPING_MODE_TOGGLE',
    'RIGHT_DRAGSCROLL_MODE',
    'RIGHT_DRAGSCROLL_MODE_TOGGLE',
]


def translate(name):
    if name in ALIASES:
        return ALIASES[name]
    m = re.fullmatch(r'USER(\d+)', name)
    if m:
        index = int(m.group(1))
        if index >= len(USER):
            sys.exit('unmapped custom keycode: ' + name)
        return USER[index]
    inner = re.fullmatch(r'([A-Z_0-9]+)\((.+)\)', name)
    if inner:
        return inner.group(1) + '(' + translate(inner.group(2)) + ')'
    if re.fullmatch(r'\d+', name):
        return name
    if not re.fullmatch(r'[A-Z][A-Z_0-9]*', name):
        sys.exit('unexpected keycode: ' + name)
    return name


vil = json.load(open(VIL))
layout = json.load(open(INFO))['layouts'][MACRO]['layout']

layers = vil['layout']
positions = [(key['matrix'][0], key['matrix'][1], key['y'], key['x']) for key in layout]

used = {(r, c) for r, c, _, _ in positions}
lost = []
for index, layer in enumerate(layers):
    for r, row in enumerate(layer):
        for c, code in enumerate(row):
            if isinstance(code, str) and code not in ('KC_NO', 'KC_TRNS') and (r, c) not in used:
                lost.append((index, r, c, code))
if lost:
    sys.exit('keys outside the layout macro: ' + repr(lost[:10]))

body = []
for index, layer in enumerate(layers):
    # Emit strictly in macro argument order, breaking lines where the physical
    # row changes.
    lines = []
    current = []
    last_y = None
    for r, c, y, x in positions:
        code = layer[r][c]
        if last_y is not None and y != last_y:
            lines.append('        ' + ', '.join('%-8s' % k for k in current).rstrip())
            current = []
        current.append(translate(code) if isinstance(code, str) else 'KC_NO')
        last_y = y
    lines.append('        ' + ', '.join('%-8s' % k for k in current).rstrip())
    body.append('    [%d] = %s(\n%s\n    )' % (index, MACRO, ',\n'.join(lines)))

with open(OUT, 'w') as out:
    out.write('/* Copyright 2023 Cyboard LLC (@Cyboard-DigitalTailor)\n')
    out.write(' * SPDX-License-Identifier: GPL-2.0-or-later\n')
    out.write(' */\n\n')
    out.write('// Generated from cyboard-imprint-custom.vil.\n\n')
    out.write('#include QMK_KEYBOARD_H\n')
    out.write('#include <cyboard.h>\n\n')
    out.write('const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {\n\n')
    out.write(',\n\n'.join(body))
    out.write('\n};\n')

print(BOARD, 'layers:', len(layers), 'keys per layer:', len(positions))
