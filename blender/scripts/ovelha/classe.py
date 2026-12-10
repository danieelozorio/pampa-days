"""Separa lã (rugosa) de pele (lisa: cara, orelhas, pernas) pela variação das normais."""
import numpy as np, collections
def classificar(me, aneis=2, suav=3):
    V = np.array([v.co[:] for v in me.vertices]); N = np.array([v.normal[:] for v in me.vertices])
    adj = collections.defaultdict(set)
    for e in me.edges:
        a, b = e.vertices; adj[a].add(b); adj[b].add(a)
    rug = np.zeros(len(V))
    for i in range(len(V)):
        viz = {i}; fr = {i}
        for _ in range(aneis):
            fr = set().union(*(adj[j] for j in fr)) - viz; viz |= fr
        viz = list(viz)
        rug[i] = 1 - (N[viz] @ N[i]).mean() if len(viz) > 1 else 0
    for _ in range(suav):
        rug = np.array([np.mean([rug[i]] + [rug[j] for j in adj[i]]) for i in range(len(V))])
    return V, N, rug, adj
