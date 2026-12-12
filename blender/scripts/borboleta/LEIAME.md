# Borboleta-monarca (Tripo → jogo)

Original: "borboleta de prato 3d modelo.glb" (Tripo, 5 milhões de triângulos, com cor).
No jogo ela vira 3 peças leves (~210 triângulos no total):

- **Corpo**: cabeça, tórax, abdômen e antenas feitos em bmesh, cor escura.
- **AsaE / AsaD**: um retângulo cada (2 triângulos) com a pintura da asa esquerda
  do modelo original, recortada no alpha. A asa direita é a esquerda espelhada.
  O eixo da dobradiça é o eixo X (o corpo aponta para +X).

Passos (pasta de trabalho /tmp/borb; rodar com o `bpy` do PyPI):

1. `1_reduzir.py <glb>`: importa, reduz para olhar e salva dec.blend + vistas.
2. `2_eixo.py`: acha o eixo do corpo (PCA dos vértices perto do tórax) e o ângulo das duas asas.
3. `3_local.py`: põe o modelo no espaço do corpo (X frente, Z para cima entre as asas).
4. `4_asas.py`: abre as asas na horizontal girando cada lado no eixo do corpo, tira o corpo
   e renderiza de cima (Cycles, emissão, fundo transparente) a pintura da asa esquerda.
   Usa a malha ORIGINAL: a reduzida estraga a textura (costuras viram pontinhos brancos).
5. `5_limpar_textura.py`: limpa e reduz a textura (512 × 388).
6. `6_montar.py`: monta corpo + asas, exporta borboleta.glb (sem material; o jogo veste
   mat_borboleta_asa.tres e mat_borboleta_corpo.tres) e uma prévia.

No Godot: scripts/borboletas.gd bate as asas girando AsaE/AsaD em X.
