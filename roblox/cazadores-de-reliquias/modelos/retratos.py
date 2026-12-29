# Retratos de pixel art para el cuadro de diálogo: el viejo cazador (misiones) y la herrera (mejoras).
# Cada personaje es un dibujo base de 64 x 64 escrito con letras (una letra = un color de PALETA, '.' = nada)
# y parches chicos para sus gestos: calma (la base), habla, parpadea y contento.
# Se corre:  python retratos.py [carpeta]  ->  Retratos.png (4 x 4 casillas de 64, guardada al doble: 512 x 512, fondo transparente;
#            renglón 1 cazador, renglón 2 herrera, 3 y 4 vacíos) y vista.png (los ocho cuadros x6 y, a un lado, a 128 sobre #1B1630).
import os, sys
import numpy as np
from PIL import Image

T = 64
GESTOS = ['calma', 'habla', 'parpadea', 'contento']
ORDEN = ['cazador', 'herrera']
PALETA = {
    'k': '1d1426',
    'a': '0a3a48',
    'b': '10585d',
    'c': '1c7f78',
    'd': '3aa892',
    'e': '86dcb8',
    'f': '8f4a1c',
    'g': 'd98f27',
    'h': 'f8cb4a',
    'i': 'fff4b0',
    'm': '7a3f3a',
    'n': 'a8623f',
    'o': 'cf8a55',
    'p': 'eab07a',
    'q': 'ffd8a8',
    'r': '5a5e80',
    's': '8e94b0',
    't': 'c4c8d8',
    'u': 'eef0f6',
    'w': 'ffffff',
    'x': 'f08a8a',
    'y': 'e0705a',
    'z': '5a1a24',
    'v': 'd85a5a',
    'A': '8a7260',
    'B': 'c8b08a',
    'C': 'ecdcb4',
    'D': 'fff6d8',
    'E': '4a2a22',
    'F': '80492c',
    'G': 'b06f3c',
    'H': 'd89a5a',
    'S': '1fb0ae',
    'T': '62e8d8',
    'U': 'd2fff6',
    'I': '3a2418',
    'M': '5a2a2a',
    'N': '8a4a32',
    'O': 'b06a42',
    'P': 'd08a58',
    'Q': 'eeb080',
    '1': '9a3a14',
    '2': 'd8601c',
    '3': 'f89030',
    '4': 'ffc060',
    '5': '3a2a46',
    '6': '5c476c',
    '7': '8a769c',
    '8': '1c5a68',
    '9': '2e8a94',
    '0': '8ad8d8',
    'j': '503038',
}

BASE = {}
PARCHES = {}

BASE['cazador'] = [
    '................................................................',
    '..kkkkkkk.............................k.........................',
    '.kiiiiiigk......................kkkkkkdkkkk.....................',
    '.kihhhhhgk...............kkkkkkkddddddddddbkkkkk................',
    '.kihUUShgk.............kkdddddddddddeddddddddddbk...............',
    '.kihSSShgk............kddddddddeeeeeedcdddddddddbk..............',
    '.kihSSShgk..........kkddddeeeeeeeecccccccccddddddbkk............',
    '.kihhhhhgk........kkddddeeeeeeekkkkkkkkkkkkkccccdddbk...........',
    '.khggggggk.......kdddddeeeeeckkiiiiiiiiiiiigkkkccdddbk..........',
    '..kkkkkkk.......kddddeeeeeckkiihhhhhhhhhhhhhiigkkkdddbk.........',
    '..kFGGFEk.......kddeeeeeekkiihhfffffffffffffhhhiigkbdSk.........',
    '...kFFFFEk.....kdddeeeeckiihhffuuuuuuuuuuuuufffhhhgkbdSk........',
    '...kFFGGEk.....kddbbeeckihhffstttssstttssstttssffhhgkbSk........',
    '...kGGFFEk....kdddbeeckihhfnnntttnnntttnnntttnnnsfhgkbSk........',
    '....kFFFGEk...kddebeeckihfxxxnsssnnnsssnnnsssnnnssfhgkbSk.......',
    '....kFGGFEk..kdddebeckihfnnxxnnnnnnnnnnnunnnnnnnnnnfggkSk.......',
    '....kGFFFEk..kddeebekihfoooxxoooooooooootuuuuuuuuunfggkaSk......',
    '....kFFFGGEk.kddeebckihfooooxxooouoooooottttttttttnfggkaSk......',
    '.....kGGFFEk.kdeeebckihfuuuuxxuuutpppppossssssssstnfggkaSk......',
    '.....kFFFFEk.kdddebckihfttttxxttttpppppommmmmmmmmsnfggkaSk......',
    '.....kFFGGFEkkdddcbckihftssssxxssspppppoooooooonnmnfggkaSk......',
    '......kGFFFEkkdddccckihfsmmmmxxmmmpppppoooooooonnnnnfggkSk......',
    '.kkkk.kFFFGEkdddbbckihfokkkkkkkkkopppppokkkkkkkkknnnfggkSk......',
    'khhhfkkFGGFEkdddbcckihfoktttIIIIkopppppoktttIIIIknnnfggkSk......',
    'khgiifkkFFFFkdddbcckihfoowwwwwIIoopppppoowwwwwIInnnnfggkaSk.....',
    'khggighfkFGGkdddbcckihfoowwwwwkkoopppppoowwwwwkknnnnfggkaSk.....',
    'kgggggggfkFFkdddbcckihfoowwwIkkkoopppppoowwwIkkknnnnfggkaSk.....',
    '.kgggggggfkkkdddbcckihfoowwwIkkkoooppppppwwwIkkknnnnfggkaSk.....',
    '..kggggggghfkdddbcckihfuuwwwIkkIoooqqqppnwwwIkkInsssfggkaSk.....',
    '...kffggggggkdddbcckihfuuwwwIIGIoooqqqppnwwwIIGInsssfggkaSk.....',
    '....kkggggggkdddbcckihfuunnnnnnnpooqqqppnnnnnnnnnsssfggkaSk.....',
    '......kgggggkdddbcckihfuutpppppppoopppppnppppppnnsssfggkaSk.....',
    '.......kffggkdddbcckihfuutyyyppppoopppppnpppppyyysssfggkaSk.....',
    '........kkggkdddbcckihfuutyyypppooopnnnnnpppppyyysssfggkaSk.....',
    '........kCkfkdddbcckihfuutoopoouuuuuuuuuuuuuuoonnsssfggkaSk.....',
    '........kCBkkdddbcckihfuutooouuuuuuuuttuuuuuuutnnsssfggkaSk.....',
    '........kCBBkdddbcckihfuutuuuuuuuuuuuoouuuuuuuttttssfggkaSk.....',
    '........kCBBkdddbcckihfuusuuuuuuuutttsstttuzuuttttssfggkaSk.....',
    '........kBBBkdddbcckihfusuuuuuutttsssttssszttutttttsfggkaSk.....',
    '.........kCBkdddbcckihfusttttttszsttttttzzsssttttttsfggkSk......',
    '.........kCBkdddbcckihfuussssssttzzzzzzztttttsssssssfggkSk......',
    '.........kCBkdddbcckihfuutssssssssssssssssssssssssssfggkSk......',
    '.........kBBkcddbcckgggffkkkkkkkkkkkkkkkkkkkkkkkkkffgggkSk......',
    '..........kCBkddbcckggggkuuuuuutttttttttttttsssssskggggkSk......',
    '..........kCBkbbbbbkggggkuuuuuutttttttttttttsssssskggggkSk......',
    '..........kCBkbbbbbbkkkkkkuuuuutttttttttttttssssskkkkkkbSk......',
    '..........kBBkaaaaaaaaaaakuuuuutttttssstttttssssskaaaaaaak......',
    '...........kkkaaaaaaaaaaakuuuuutttttssstttttssssskaaaaaaak......',
    '........kkkdddkkkkkkkkkkkkkuuuutttttssstttttsssskkkkkkkkkbkk....',
    '......kkdddddccccccccahhgAkuuuutttttsrstttttsssskahhgccbbbbbk...',
    '.....kdddddccaaccccccahhgAAkkuutttttsrstttttsskkEahhgccbbbbbbk..',
    '....kdddcccccacccccccahhgAAAAkktttttsrstttttkkEEEahhgbbbbbbbbk..',
    '...kddcccccccacccccccahhgAAAAAkkkkkkkkkkkkkkkAEEEahhgbbbbabbbbk.',
    '...kddcaaccccacccccccahhgAAAAkhihhhhhkhihhhhhkEEEahhgbkkkkkkbbk.',
    '..kddccacccccacccccccahhgBBBBkhhhhhhhkhhhhhhhkEEEahhgkiiiiigkbk.',
    '.kddcccacccccacccccccahhgBBBBAkkkkkkkBkkkkkkkAEEEahhgkiUUTTgkbbk',
    'kddcccaaccccaacccccccahhgBBBBAkuuttskBksttuukAEEEahhgkiUTTTgkbbk',
    'kddcccacccccaccccccccahhgBBBBAkruuutkBktuuurkAEEEahhgkiTTTTgkbbk',
    'kddcccacccccaccccccccahhgBBBBAksruuukFkuuurskAEEEahhgkiTTTSgkbbk',
    'kddcccacccccaccccccccahhgBBBBAkutsrrkFkrrstukAEEEahhgkhgggggkbbk',
    'kddccaccccccaccccccccahhgBBBBAkuuttskFksttuukAEEEahhgbkkkkkkbbbk',
    'kddccaccccccaccccccccahhgBBBBAkruuutkBktuuurkAEEEahhgbbbbbabbbbk',
    'kddbbabbbbbbabbbbbbbbahhgBBBBAksruuukBkuuurskAEEEahhgbbbbbabbbbk',
    'kccbbabbbbbbabbbbbbbbahhgBBBBAkutsrrkBkrrstukAEEEahhgbbbbbbabbbk',
]
# parches: (columna, renglón, renglones que se pintan encima)
PARCHES['cazador'] = {
    'habla': [
        (32, 38, [
            'tzwwwwwwwwz',
            'szzzzzzzzzz',
            'tzzzzzzzzzt',
            'szzvvvvvzzs',
            'kkzvvvvvzzk',
            'tttvvvvvttt',
        ]),
        (26, 48, [
            'uuuuutttttssstttttsssss',
            'kuuuutttttssstttttssssk',
            'kuuuutttttsrstttttssssk',
            'AkkuutttttsrstttttsskkE',
            'AAAkktttttsrstttttkkEEE',
            'AAAAkkkkkkkkkkkkkkkAEEE',
            'BBBkhihhhhhkhihhhhhkEEE',
            'BBBkhhhhhhhkhhhhhhhkEEE',
            'BBBAkkkkkkkBkkkkkkkAEEE',
            'BBBAkuuttskBksttuukAEEE',
            'BBBAkruuutkBktuuurkAEEE',
            'BBBAksruuukBkuuurskAEEE',
            'BBBAkutsrrkFkrrstukAEEE',
            'BBBAkuuttskFksttuukAEEE',
            'BBBAkruuutkBktuuurkAEEE',
            'BBBAksruuukBkuuurskAEEE',
        ]),
    ],
    'parpadea': [
        (24, 22, [
            'oooooooooopppppooooooooonn',
            'oooooooooopppppooooooooonn',
            'oooooooooopppppooooooooonn',
            'oooooooooopppppooooooooonn',
            'knnnnnnnkopppppoknnnnnnnnn',
            'kkkkkkkkkoopppppkkkkkkkknn',
            'kkkkkkkkkooqqqppkkkkkkkknn',
            'oooooooooooqqqppoooooooonn',
            'oooooooooooqqqppoooooooonn',
            'utpppppppoopppppnppppppnnn',
        ]),
    ],
    'contento': [
        (24, 14, [
            'hfxxxnsssnnnsssnunsssnnnss',
            'fnnxxnnnnnnnnnnntuuuuuuuuu',
            'oooxxoooouooooootttttttttt',
            'uuuuxxuuutoooooossssssssst',
            'ttttxxttttpppppommmmmmmmms',
            'tsssxxsssspppppoooooooonnm',
            'smmmmxxmmmpppppoooooooonnn',
            'mooooxxooopppppoooooooonnn',
            'oooooooooopppppooooooooonn',
            'ooonnnoooopppppoooonnnoonn',
            'oookkkoooopppppooookkkoonn',
            'ookkkkkooopppppoookkkkkonn',
            'okkoookkoopppppookkoookknn',
            'kkoooookkoopppppkkoooooknn',
            'koooooookooqqqppkooooooonn',
            'oooooooooooqqqppoooooooonn',
            'oooooooooooqqqppoooooooonn',
            'utpppppppoopppppnppppppnnn',
        ]),
        (30, 36, [
            'uuuuuuuoouuuuuuz',
            'zuuutttsstttuuzu',
            'uzwwwwwwwwwwwwzu',
            'tzwwwwwwwwwwwwst',
            'stzzzzzzzzzzzzts',
            'sszzzzzzzzzzzzss',
            'kkkkzvvvvvvzkkkk',
            'uttttvvvvvvtttss',
        ]),
    ],
}

BASE['herrera'] = [
    '...................................kkkkkkkkkkkkkkkkkkk..........',
    '.................................kk5555555555555555555k.........',
    '................................k567777666655555666655k.........',
    '.............................kkk6666666666666555555555k.........',
    '............................k5555566666666655555555555k.........',
    '............................k555555555555555kkk55555kk..........',
    '............................k555555555555555kkk5555k............',
    '.................kkkkkkkkkkkk555555iiiiiiiiiiiiig55k............',
    '................kiiiiiiiiiiiiig555ihhffffffffffhhgk.............',
    '...............kihhffffffffffhhgkkihf9999999999fhgkkkk..........',
    '...............kihf9999999999fhgkkihf9000009999fhgk44Skkk...k...',
    '............kkkkihf9000009999fhgkkihf90U9999999fhgk22222SkkkSk..',
    '...........k444kihf90U9999999fhkigkhf9099999999fhgk22222Sk33Sk..',
    '...........k444kihf9099999999fhkigkhf9099999998fhgkEEEEEE322Sk..',
    '...........kEEEkihf9099999998fhkigkhf9999999988fhgkEEEEEE2222Sk.',
    '...........kEEEkihf9999999988fhkhgkhf9999999888fhgkEEEEEE2221Sk.',
    '...........kEEEkihf9999999888fhgkkihf9999998888fhgk22222k311Sk..',
    '...........k443kihf9999998888fhgkkhhhffffffffffhggk2222k3kSkk...',
    '...........k443khhhffffffffffhggk3kggggggggggggggk22222k3Skk....',
    '...........k4423kggggggggggggggk333kkkkkkkkkkkkkk322222k323Sk...',
    '...........k22222kkkkkkkkkkkkkk222222222222222222222222k3222Sk..',
    '............kkk111111111111111111111111111111111111112kk2222Sk..',
    '............k55kkk1111111111111111111111111111111111kk55k221Sk..',
    '............k5566kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk66555k3Sk...',
    '............k5566kkkkkOOO66665OPPPPPOO566666666kkkk566555k2Sk...',
    '............k5566kkkk666655555OPPPPPOO555555555kkkk566555SkSk...',
    '............k5566kkkk55555OOOOOPPPPPOOOOOOOOOO5Nkkk566555Skk....',
    '............k5566kkkkkkkkkkkkkOPPPPPOkkkkkkkkkONkkk566555Sk.....',
    '............k5566kkkkktttIIIIkOPPPPPOktttIIIIkONkkk566555Sk.....',
    '............k5566kkkkOwwwwwIIOOPPPPPOOwwwwwIIOONNkk5665555Sk....',
    '............k556kkkkkOwwwwwkkOOPPPPPOOwwwwwkkOOONkkk665555Sk....',
    '............k556kkkkkOwwwIkkkOOPPPPPOOwwwIkkkOOONkkk665555Sk....',
    '............k556kkkkkOwwwIkkkOOPPPPPPOwwwIkkkOOONkkk665555Sk....',
    '............k556kkkkOOwwwIkkkOOQQQPPNOwwwIkkkOOONkkk665555Sk....',
    '............k556kkkkOPwwwIkkIOOQQQPPNOwwwIkkIOOONkkk665555Sk....',
    '............k556kkkkPPwwwIIGIOOQQQPPNOwwwIIGIOOONkkk665555Sk....',
    '............k556kkkkPPNNNNNNNOOPPPPPNONNNNNNNOOONkkk665555Sk....',
    '............k555kkkPPPPPPPPPOOOPPPPPNOOOOOOOOOOONkkk665555Sk....',
    '............k555kkkOyyyPPPPOOOOPMNNMNOOOOOOOyyyONkkk665555Sk....',
    '.............k555kkPyyyPPNPOOOOOOOOOOOOOONOOyyyNNkk5665555Sk....',
    '.............k555kkPOPPPPPzOOOOOOOOOOOOOzOOjjjOjNkk5665555Sk....',
    '.............k555kPPPOOPOOOzOOOOOOOOOOOzOOOjjjNNNk55555555Sk....',
    '.............k555kPPPOOOOOOOzOOOOOOOOOzOOOOOjjjjNk55555555Sk....',
    '.............k5555kNPPOOOOOOOzzzzzzzzzOOOOOOONNNNk55555555Sk....',
    '.............k5555kNNNOOOOOOOOONNNNNOOOOOOOOONNNNk55555555Sk....',
    '.............k55555kNNNNNOOOOOOOOOOOOOOOOOOONNNNk555556555Sk....',
    '.............k555555kkNNNNNOOOOOOOOOOOOOOONNNNkk5556556555Sk....',
    '..............kkkkk555kkkNNNNNNNNNNNNNNNNNNNkk55555655655Sk.....',
    '...................kkkk55kkNNNNNNNNNNNNNNNkk5555555655565Sk.....',
    '.......................kkkkkkkkkkkkkkkkkkkM5555555565555Sk......',
    '..........................kMMMMMMMMMMMMMMMM5555555565555Sk......',
    '....................kkkkkkkAAAAAAAAAAAAAAAAAAkkkkk55555Sk.......',
    '...............kkkkkDDDAGFFFANNNNNNNNNNNNAGFFADDDBkkk55Sk.......',
    '..........kkkkkDDDDDDDAGFFFFANNNNNNNNNNNNAGFFFADDDDDBkSk........',
    '.....kkkkkDDDDDDDDDDCCAGFFFAAOOOOOOOOOOOOAGFFFACCCDDDDDSkkk.....',
    '....kDDDDDDDDDDCCCCCCCAGFFFACAOOOOOOOOOOAAGFFFACCCCCCDDDDDSk....',
    '...kDDDDDDCCCCCCCCCCCAGFFFACCCAAOOOOOOOACCAGFFFACCCCCCCCDBBSk...',
    '..kDDCCCCBBCCCCCCCCCCAGFFFACCCCCAOOOOOACCCAGFFFACCCCCCCBCBBBSk..',
    '..kDDCCCCBCCCCCCCCCCCAkkkkkkkkkkkkkkkkkkkkkkkkkkCCCCCCCBCBBBSk..',
    '.kDDCCCCCBCCCCCCCCCCCkHHHHHHHHHHHHHHHHHHHHHHHHHFkCBBBBBBBBBBBSk.',
    'kDDCCCCCCBCCCCCCCCCCCkHGhGGGGGGGGGGGGGGGGGGGGhGFkCBBBBBBBBBBBBSk',
    'kDDCCCCCBCCCCCCCCCCCCkFFFFFFFFFFFFFFFFFFFFFFFFFFkCBBBBBBBBBBBBSk',
    'kDDCCCCCBCCCCCCCCCCCCkHGGGGGGGttssGGGGGhhhhGGGGFkCBBBBBBBBBBBBSk',
    'kDDCCCCCBCCCCCCCCCCCkHGGGGGGGGttssGGGGGhTThGGGGGFkBBBBBBBBBBBBSk',
]
# parches: (columna, renglón, renglones que se pintan encima)
PARCHES['herrera'] = {
    'habla': [
        (19, 39, [
            'PyyyPPPPOOOOOOOOOOOOOOOOOyyyNN',
            'POPPPPPOOOOOOOOOOOOOOOOOjjjOjN',
            'PPOOPOOOOzwwwwwwwwwwzOOOjjjNNN',
            'PPOOOOOOOzwwwwwwwwwwzOOOOjjjjN',
            'NPPOOOOOOOzzzzzzzzzzOOOOOONNNN',
            'NPPOOOOOOOzzzzzzzzzzOOOOOONNNN',
            'kNNPOOOOOOzzvvvvvvzzOOOOONNNNk',
            'kNNNNNOOOOOOvvvvvvOOOOOOONNNNk',
            '5kkNNNNNOOOOOOOOOOOOOOONNNNkk5',
            'kkkkkkNNNNNNNNNNNNNNNNNNNkk555',
            '....kkkkNNNNNNNNNNNNNNNkk55555',
            '.......kkkkkkkkkkkkkkkkM555555',
        ]),
    ],
    'parpadea': [
        (21, 27, [
            'OOOOOOOOOOPPPPPOOOOOOOOOO',
            'OOOOOOOOOOPPPPPOOOOOOOOOO',
            'OOOOOOOOOOPPPPPOOOOOOOOOO',
            'OOOOOOOOOOPPPPPOOOOOOOOOO',
            'OOOOOOOOOOPPPPPOOOOOOOOOO',
            'kNNNNNNNkOPPPPPPkNNNNNNNk',
            'kkkkkkkkkOQQQPPNkkkkkkkkk',
            'kkkkkkkkkOQQQPPNkkkkkkkkk',
            'OOOOOOOOOOQQQPPNOOOOOOOOO',
            'OOOOOOOOOOPPPPPNOOOOOOOOO',
        ]),
    ],
    'contento': [
        (21, 24, [
            '666655555OPPPPPOO555555555',
            '55555OOOOOPPPPPOOOOOOOOOO5',
            '5OOOOOOOOOPPPPPOOOOOOOOOOO',
            'OOOOOOOOOOPPPPPOOOOOOOOOOO',
            'OOONNNOOOOPPPPPOOOONNNOOOO',
            'OOOkkkOOOOPPPPPOOOOkkkOOOO',
            'OOkkkkkOOOPPPPPOOOkkkkkOOO',
            'OkkOOOkkOOPPPPPOOkkOOOkkOO',
            'kkOOOOOkkOPPPPPPkkOOOOOkkO',
            'kOOOOOOOkOQQQPPNkOOOOOOOkO',
            'OOOOOOOOOOQQQPPNOOOOOOOOOO',
            'OOOOOOOOOOQQQPPNOOOOOOOOOO',
            'OOOOOOOOOOPPPPPNOOOOOOOOOO',
        ]),
        (24, 39, [
            'zPPOOOOOOOOOOOOOOOOz',
            'Pzwwwwwwwwwwwwwwwwzj',
            'OOwwwwwwwwwwwwwwwwOj',
            'OOwwwwwwwwwwwwwwwwOO',
            'OOOzzzzzzzzzzzzzzOOO',
            'OOOzzzzzzzzzzzzzzOOO',
            'NOOOOzzvvvvvvzzOOOOO',
            'NNNOOOzvvvvvvzOOOONN',
        ]),
    ],
}

def color(letra):
    h = PALETA[letra]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def cuadro(quien, gesto):
    """la casilla de 64 x 64 (RGBA) de un personaje con un gesto"""
    filas = [list(r) for r in BASE[quien]]
    assert len(filas) == T and all(len(r) == T for r in filas), quien
    for x, y, parche in PARCHES[quien].get(gesto, []):
        for j, ren in enumerate(parche):
            filas[y + j][x:x + len(ren)] = list(ren)
    a = np.zeros((T, T, 4), np.uint8)
    for y, ren in enumerate(filas):
        for x, c in enumerate(ren):
            if c != '.':
                a[y, x] = color(c)
    return a

def principal(carpeta):
    os.makedirs(carpeta, exist_ok=True)
    lam = np.zeros((4 * T, 4 * T, 4), np.uint8)
    for r, quien in enumerate(ORDEN):
        for c, gesto in enumerate(GESTOS):
            lam[r * T:(r + 1) * T, c * T:(c + 1) * T] = cuadro(quien, gesto)
    assert set(np.unique(lam[..., 3])) <= {0, 255}
    Image.fromarray(lam).resize((8 * T, 8 * T), Image.NEAREST).save(os.path.join(carpeta, 'Retratos.png'))
    # la vista: ampliados x6 y, a la derecha, como salen en el celular (128)
    Z, M = 6, 8
    fondo = (0x1B, 0x16, 0x30, 255)
    ancho = 4 * (T * Z + M) + M + 4 * (128 + M)
    vista = Image.new('RGBA', (ancho, len(ORDEN) * (T * Z + M) + M), fondo)
    for r in range(len(ORDEN)):
        for c in range(4):
            im = Image.fromarray(lam[r * T:(r + 1) * T, c * T:(c + 1) * T])
            vista.alpha_composite(im.resize((T * Z, T * Z), Image.NEAREST), (M + c * (T * Z + M), M + r * (T * Z + M)))
            vista.alpha_composite(im.resize((128, 128), Image.NEAREST), (4 * (T * Z + M) + M + c * (128 + M), M + r * (T * Z + M)))
    vista.convert('RGB').save(os.path.join(carpeta, 'vista.png'))
    print('retratos:', len(ORDEN), 'personajes x', len(GESTOS), 'gestos ->', os.path.join(carpeta, 'Retratos.png'))

if __name__ == '__main__':
    principal(sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__)))
