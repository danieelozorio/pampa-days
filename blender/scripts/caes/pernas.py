import bpy, sys, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
P = np.array([v.co[:] for v in bpy.data.objects['Cao'].data.vertices])
H = P[:, 2].max()
for zz in (.02, .06, .1, .14, .18, .22):
    f = P[np.abs(P[:, 2] - zz) < .012]
    out = []
    for sx in (1, -1):
        for nm, (lo, hi) in (('frente', (-.5, -.02)), ('tras', (.02, .5))):
            g = f[(np.sign(f[:, 0] - .0) == sx) & (f[:, 1] > lo) & (f[:, 1] < hi)]
            out.append(f"{nm}{'L' if sx > 0 else 'R'} {len(g)} {g[:, :2].mean(0).round(3) if len(g) else ''}")
    print(zz, ' | '.join(out))
for y in np.arange(-.35, .36, .05):
    g = P[np.abs(P[:, 1] - y) < .025]
    if len(g): print('y', round(y, 2), 'z', g[:, 2].min().round(3), g[:, 2].max().round(3))
