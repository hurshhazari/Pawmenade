"""Draws the things pets play with. Run it to update Resources/sprites/toys."""
from sprites import Layer, stack, write

SIZE = 16

PALETTE = {
    "O": "#4A2C20",  # outline
    "B": "#D99A54",  # biscuit
    "L": "#F0BE7C",  # biscuit, lit
    "D": "#2F6B3A",  # ball outline
    "G": "#B7DB3F",  # ball
    "Y": "#DDF07A",  # ball, lit
    "W": "#FFFFFF",  # ball seam
    "N": "#27435F",  # mug outline
    "M": "#4F8FC4",  # mug
    "H": "#8CC0E6",  # mug, lit
    "C": "#5A3420",  # coffee
}

TREAT = Layer(1, 8, """
.OO........OO.
OLLO......OLLO
OLLLOOOOOOLLBO
.OLLLLLLLLLBO.
.OLBBBBBBBBBO.
OLBBOOOOOOBBBO
OBBO......OBBO
.OO........OO.
""")

BALL = Layer(1, 2, """
....DDDDDD....
..DDYYYYGGDD..
.DYYYYYGGGWGD.
.DWYYYGGGWGGD.
DYYWYGGGWGGGGD
DYYYWGGGWGGGGD
DYYGWGGGWGGGGD
DYGGWGGGWGGGGD
DGGGWGGGWGGGGD
DGGWGGGGGWGGGD
.DWGGGGGGGWGD.
.DGGGGGGGGGWD.
..DDGGGGGGDD..
....DDDDDD....
""")

MUG = Layer(1, 3, """
.NNNNNNNNN....
NCCCCCCCCCN...
NNNNNNNNNNNNN.
NHHMMMMMMMN.NN
NHHMMMMMMMN..N
NHHMMMMMMMN..N
NHHMMMMMMMN..N
NHHMMMMMMMN.NN
NHHMMMMMMMNNN.
NHMMMMMMMMN...
NHMMMMMMMMN...
.NMMMMMMMN....
..NNNNNNN.....
""")

BROKEN_MUG = Layer(0, 9, """
...N........N...
..NHN..NN..NMN..
.NHHMN.NMN.NMMN.
.NHMMNNMMMNNMN..
NHMMNNMMMMMNNNNN
NNNNCCNNNNNCCNMN
.CCCCCCCCCCCCCC.
""")

SHEETS = {
    "treat": [stack([TREAT], SIZE)],
    "ball": [stack([BALL], SIZE)],
    "mug": [stack([MUG], SIZE), stack([BROKEN_MUG], SIZE)],
}


if __name__ == "__main__":
    write("toys", SHEETS, PALETTE)
