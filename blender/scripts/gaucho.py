# Gaúcho (jogador): chapéu de aba larga, lenço vermelho, camisa, colete,
# guaiaca, bombacha e botas. Estilo chibi suave (cabeça ≈ 1/3 da altura).
# Olha para +X (como o jogador antigo). Pernas e braços são objetos separados
# com a origem na articulação, com os mesmos nomes que o main.gd anima:
# PernaE, PernaD, BracoE, BracoD. Altura total ≈ 1,75.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SAIDA = args[0] if args else '/home/claude/blender/saida'
NOME = args[1] if len(args) > 1 else 'gaucho'
limpar()
P = PAL
# cores do personagem (pode trocar para fazer outros peões)
C = dict(pele='#E8B48A', pele_sombra='#D39A70', chapeu='#3E2C22', fita='#7A5236', lenco='#C8302A',
         camisa='#F0E6D2', colete='#5E3D2A', guaiaca='#4A3022', fivela='#D8D2C0', bombacha='#B49A72',
         bota='#4A3326', bigode='#5A3A26', olho='#2A2320', bochecha='#E58F7A')
if NOME == 'peao':
    C.update(chapeu='#8A6A42', fita='#3E2C22', lenco='#2F6FA0', camisa='#D9C9A8', colete='#7A5A3A', bombacha='#6E6A5E', bigode='#2E2A26')

def parte(nome, junta=None):
    o = finalizar(nome, escurece_base=0.06)
    if junta:
        origem_em(o, junta)
    return o

# ---- pernas (origem no quadril)
QZ = 0.66
for nome, y in (('PernaE', -0.11), ('PernaD', 0.11)):
    cilindro(C['bombacha'], 0.13, 0.3, (0, y, QZ - 0.12), lados=12, r2=0.11, var=0.03)
    esfera(C['bombacha'], 0.15, (0, y, QZ - 0.3), esc=(1, 1, 1.25), seg=12, anel=8, var=0.03)   # bombacha fofa
    cilindro(C['bombacha'], 0.09, 0.08, (0, y, 0.27), lados=12, var=0.03)                         # franzido
    cilindro(C['bota'], 0.085, 0.22, (0, y, 0.15), lados=12, var=0.03)
    caixa(C['bota'], (0.3, 0.15, 0.09), (0.06, y, 0.045), bevel=0.04, seg=2, var=0.03)
    caixa('#2E2019', (0.31, 0.16, 0.025), (0.06, y, 0.012), bevel=0.01, var=0.02)
    parte(nome, (0, y, QZ))

# ---- braços (origem no ombro)
OZ = 1.02
for nome, y in (('BracoE', -0.27), ('BracoD', 0.27)):
    sy = -1 if y < 0 else 1
    esfera(C['camisa'], 0.1, (0, y, OZ - 0.02), seg=10, anel=8, var=0.02)
    cilindro(C['camisa'], 0.085, 0.3, (0, y + sy * 0.015, OZ - 0.17), lados=10, r2=0.095, var=0.02)
    cilindro(C['camisa'], 0.1, 0.05, (0, y + sy * 0.02, OZ - 0.33), lados=10, var=0.02)     # punho
    esfera(C['pele'], 0.075, (0.01, y + sy * 0.02, OZ - 0.41), esc=(1, 0.9, 1.1), seg=10, anel=8, var=0.02)
    parte(nome, (0, y, OZ))

# ---- corpo, cabeça e chapéu
# tronco (camisa) e colete aberto na frente
esfera(C['camisa'], 0.25, (0, 0, 0.86), esc=(0.9, 1.08, 1.0), seg=16, anel=10, var=0.02)
cilindro(C['camisa'], 0.22, 0.2, (0, 0, 0.74), lados=16, r2=0.24, var=0.02)
for sy in (-1, 1):
    caixa(C['colete'], (0.08, 0.2, 0.36), (0.17, sy * 0.13, 0.85), rot=(sy * 8, 0, 0), bevel=0.03, var=0.03)
caixa(C['colete'], (0.36, 0.5, 0.36), (-0.03, 0, 0.86), bevel=0.1, seg=2, var=0.03)
for k in range(3):
    esfera('#D8C9A8', 0.017, (0.225, -0.03, 0.78 + k * 0.08), seg=6, anel=4)
# guaiaca (cinto largo com moedas)
cilindro(C['guaiaca'], 0.25, 0.11, (0, 0, 0.66), lados=18, var=0.02)
caixa(C['fivela'], (0.04, 0.12, 0.09), (0.25, 0, 0.66), bevel=0.015)
for a in (-50, -25, 25, 50):
    r = math.radians(a)
    cilindro(C['fivela'], 0.025, 0.015, (0.25 * math.cos(r), 0.25 * math.sin(r), 0.66), rot=(0, 90, a), lados=8)
# pescoço e lenço vermelho
cilindro(C['pele'], 0.08, 0.1, (0, 0, 1.05), lados=10)
cilindro(C['lenco'], 0.17, 0.1, (0, 0, 1.05), lados=16, r2=0.12, var=0.03)
malha(C['lenco'], [(0.2, -0.13, 1.05), (0.2, 0.13, 1.05), (0.27, 0.0, 0.83), (0.12, -0.11, 1.05), (0.12, 0.11, 1.05), (0.2, 0.0, 0.83)],
      [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]], var=0.03)
esfera(C['lenco'], 0.06, (0.2, 0, 1.03), seg=8, anel=6)   # nó
# cabeça
HZ = 1.31
esfera(C['pele'], 0.27, (0, 0, HZ), esc=(0.95, 1.0, 0.98), seg=20, anel=14, var=0.0)
for sy in (-1, 1):
    esfera(C['pele'], 0.06, (-0.02, sy * 0.265, HZ - 0.01), esc=(0.6, 0.5, 1), seg=8, anel=6, var=0)   # orelhas
    esfera(C['olho'], 0.035, (0.245, sy * 0.095, HZ + 0.03), esc=(0.6, 1, 1.35), seg=10, anel=8, var=0)
    esfera('#FFFFFF', 0.011, (0.262, sy * 0.095 - 0.01, HZ + 0.055), seg=6, anel=4, var=0)
    esfera(C['bochecha'], 0.045, (0.22, sy * 0.16, HZ - 0.06), esc=(0.4, 1, 0.7), seg=8, anel=6, var=0)
    # bigode
    esfera(C['bigode'], 0.075, (0.255, sy * 0.06, HZ - 0.085), esc=(0.45, 1.0, 0.45), rot=(sy * 18, 0, 0), seg=10, anel=6, var=0.02)
    # sobrancelhas
    caixa(C['bigode'], (0.03, 0.08, 0.022), (0.245, sy * 0.1, HZ + 0.1), rot=(sy * -8, 0, 0), bevel=0.008, var=0)
esfera(C['pele_sombra'], 0.04, (0.27, 0, HZ - 0.02), seg=8, anel=6, var=0)    # nariz
# cabelo na nuca
esfera(C['bigode'], 0.24, (-0.07, 0, HZ + 0.02), esc=(0.85, 1.05, 0.9), seg=14, anel=10, var=0.02)
# chapéu de aba larga (um pouco caído para trás, para o rosto aparecer de cima)
import lib
_n0 = len(lib._pecas)
cilindro(C['chapeu'], 0.38, 0.04, (0, 0, HZ + 0.2), lados=28, bevel=0.012, var=0.02)
cilindro(C['chapeu'], 0.21, 0.2, (0, 0, HZ + 0.32), lados=20, r2=0.18, bevel=0.03, var=0.02)
cilindro(C['fita'], 0.215, 0.05, (0, 0, HZ + 0.25), lados=20, var=0.02)
caixa(C['chapeu'], (0.3, 0.06, 0.04), (0, 0, HZ + 0.42), bevel=0.02, var=0.02)   # vinco da copa
from mathutils import Matrix, Vector
_piv = Vector((-0.02, 0, HZ + 0.2))
_m = Matrix.Translation(_piv + Vector((-0.04, 0, 0.03))) @ Matrix.Rotation(math.radians(-16), 4, 'Y') @ Matrix.Translation(-_piv)
for _o in lib._pecas[_n0:]:
    _o.data.transform(_m)
parte('Corpo')

render_previa(os.path.join(SAIDA, f'previa_{NOME}.png'), alvo=(0, 0, 0.85), dist=4.6, yaw=60, pitch=18, tam=(800, 900))
exportar(os.path.join(SAIDA, f'{NOME}.glb'), os.path.join(SAIDA, 'blend', f'{NOME}.blend'))
