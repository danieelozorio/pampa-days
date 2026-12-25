"""Enxada e regador do Juca (modelados direto no Blender, no estilo da KayKit/prancha).
Mesmas convenções das outras ferramentas na mão: o punho fica na origem, o cabo vai no Z
(enxada, lâmina para -X como o machado) e o regador pende ao longo de +X (como o balde).
uso: python3 enxada_regador.py -- <pasta_saida>
sai enxada.glb e regador.glb (vão para projeto/assets/modelos/ferramentas/)."""
import bpy, sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import lib

SAIDA = sys.argv[sys.argv.index('--') + 1]
os.makedirs(SAIDA, exist_ok=True)
P = math.pi
C = lib.PAL

def sair(nome):
    o = lib.finalizar(nome)
    lib.exportar(os.path.join(SAIDA, nome.lower() + '.glb'), None, [o])
    print('ok', nome, len(o.data.polygons))

lib.limpar()
# ---------------------------------------------------------------- enxada
lib.cilindro(C['madeira'], .022, .66, (0, 0, .14), lados=10)                       # cabo de -0.19 a 0.47
lib.cilindro(C['madeira_sombra'], .02, .14, (0, 0, .47), rot=(P / 2, 0, 0), lados=8)  # punho em T
lib.caixa(C['metal_escuro'], (.05, .05, .07), (-.025, 0, -.2), bevel=.01)          # encaixe da lâmina
lib.caixa(C['metal_escuro'], (.17, .04, .03), (-.09, 0, -.235), rot=(0, .35, 0), bevel=.008)  # pescoço
lib.caixa(C['metal'], (.16, .15, .022), (-.19, 0, -.29), rot=(0, -.5, 0), bevel=.008)         # lâmina larga
sair('Enxada')

lib.limpar(); lib._mats.clear()
# ---------------------------------------------------------------- regador
# corpo de lata pendendo de +X, alça de arco por cima (o punho está na origem), bico para -Z
lib.cilindro(C['metal_luz'], .105, .24, (.2, 0, 0), rot=(0, P / 2, 0), lados=14, bevel=.004)
lib.cilindro(C['metal_sombra'], .108, .02, (.1, 0, 0), rot=(0, P / 2, 0), lados=14)           # aro de cima
lib.cilindro(C['metal_sombra'], .108, .02, (.31, 0, 0), rot=(0, P / 2, 0), lados=14)          # aro de baixo
lib.cilindro(C['madeira'], .016, .12, (.04, 0, 0), rot=(0, P / 2, 0), lados=8)                # pegada
lib.cilindro(C['metal'], .01, .16, (.1, 0, .13), rot=(0, 0, 0), lados=6)                      # haste da alça
lib.cilindro(C['metal'], .01, .16, (.1, 0, -.13), rot=(0, 0, 0), lados=6)
lib.cilindro(C['metal'], .13, .02, (.34, 0, -.2), rot=(0, P / 2 + .5, 0), lados=3)            # (suporte do bico)
lib.cilindro(C['metal_luz'], .022, .26, (.24, 0, -.2), rot=(0, P / 2 - .55, 0), lados=8)      # bico comprido
lib.cilindro(C['metal_sombra'], .045, .03, (.37, 0, -.31), rot=(0, P / 2 - .55, 0), lados=10, r2=.03)  # chuveiro
sair('Regador')
