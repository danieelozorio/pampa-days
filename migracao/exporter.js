// Roda dentro da página do protótipo (page.evaluate). Devolve um objeto JSON com a cena.
() => {
  const G = window.__game, scene = G.scene;
  scene.updateMatrixWorld(true);
  const b64 = (ta) => { const u = new Uint8Array(ta.buffer, ta.byteOffset, ta.byteLength); let s = ''; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000)); return btoa(s); };
  const geos = {}, mats = {}, texs = {};
  const winSet = new Set(G.winMats.map(m => m.uuid));
  function tex(t) {
    if (!t) return null;
    const src = t.source; const id = src.uuid;
    if (!texs[id]) {
      const img = src.data; let url = null, file = null;
      if (img && img.tagName === 'CANVAS') url = img.toDataURL('image/png');
      else if (img && img.src) file = img.src.split('/').pop();
      texs[id] = { url, file, w: img.width, h: img.height };
    }
    return { src: id, rep: [t.repeat.x, t.repeat.y], off: [t.offset.x, t.offset.y], flipY: t.flipY, rot: t.rotation };
  }
  function mat(m) {
    if (!mats[m.uuid]) {
      mats[m.uuid] = { type: m.type, color: m.color ? m.color.getHexString() : 'ffffff', rough: m.roughness, metal: m.metalness,
        emissive: m.emissive ? m.emissive.getHexString() : '000000', emI: m.emissiveIntensity || 0,
        transparent: m.transparent, opacity: m.opacity, alphaTest: m.alphaTest, side: m.side, depthWrite: m.depthWrite,
        map: tex(m.map), win: winSet.has(m.uuid) };
    }
    return m.uuid;
  }
  function geo(g) {
    if (!geos[g.uuid]) {
      const a = g.attributes, o = { pos: b64(new Float32Array(a.position.array)) };
      if (a.normal) o.nor = b64(new Float32Array(a.normal.array));
      if (a.uv) o.uv = b64(new Float32Array(a.uv.array));
      if (g.index) o.idx = b64(new Uint32Array(g.index.array));
      o.n = a.position.count;
      geos[g.uuid] = o;
    }
    return g.uuid;
  }
  function node(o) {
    const r = { name: o.name || '', m: Array.from(o.matrix.elements), sec: o.userData.sec || '', vis: o.visible };
    if (o.isMesh) {
      r.geo = geo(o.geometry); r.mat = Array.isArray(o.material) ? mat(o.material[0]) : mat(o.material);
      r.cast = o.castShadow; r.recv = o.receiveShadow;
      if (o.isInstancedMesh) {
        r.count = o.count; r.im = b64(new Float32Array(o.instanceMatrix.array));
        if (o.instanceColor) r.ic = b64(new Float32Array(o.instanceColor.array));
      }
    } else if (o.isSprite) { r.sprite = 1; }
    else if (o.isLight) { r.light = o.type; }
    r.kids = o.children.filter(c => !skip.has(c)).map(node);
    return r;
  }
  // nomes das partes animadas
  G.wheel.name = 'RodaDagua'; G.vane.name = 'CataVentoTopo'; G.vane.userData.b.name = 'Pas';
  G.clothes.forEach((c, i) => c.name = 'Roupa' + i);
  G.sprinklers.forEach((s, i) => s.h.name = 'Aspersor' + i);
  G.riverM.name = 'Arroio'; G.riverC.name = 'ArroioCorrenteza'; G.pondM.name = 'Acude'; G.ground.name = 'Chao'; G.skirt.name = 'ChaoFora';
  G.buildings.forEach((b, i) => { b.meshes[0].name = 'Paredes'; b.meshes[1].name = 'Telhado'; b.meshes[2].name = 'Cumeeira'; });
  const nameRig = (o) => { const u = o.userData; ['lL', 'lR', 'aL', 'aR'].forEach(k => { if (u[k]) u[k].name = { lL: 'PernaE', lR: 'PernaD', aL: 'BracoE', aR: 'BracoD' }[k]; }); if (u.legs) u.legs.forEach((l, i) => l.name = 'Pata' + i); if (u.tail) u.tail.name = 'Rabo'; };
  // dinâmicos (recriados em GDScript) ficam fora do mundo estático
  const skip = new Set();
  const protos = {};
  G.an.forEach(a => { skip.add(a.o); nameRig(a.o); if (!protos[a.type]) protos[a.type] = a.o; });
  G.an.filter(a => a.type == 'galinha').forEach((a, i) => { protos['galinha' + i] = a.o; });
  nameRig(G.dog); skip.add(G.dog); protos.cao = G.dog;
  skip.add(G.gato); protos.gato = G.gato;
  G.ducks.forEach(d => skip.add(d.m)); protos.pato = G.ducks[0].m;
  nameRig(G.pl.o); skip.add(G.pl.o); protos.jogador = G.pl.o;
  G.npcs.forEach(n => { nameRig(n.o); skip.add(n.o); protos[n.kind] = n.o; if (n.bob) { skip.add(n.bob); skip.add(n.line); protos.boia = n.bob; protos.linha = n.line; } });
  G.smoke.forEach(s => skip.add(s.m)); protos.fumaca = G.smoke[0].m;
  G.leaves.forEach(l => skip.add(l.sp));
  G.flies.forEach(f => skip.add(f.g)); protos.borboleta0 = G.flies[0].g;
  G.flies.forEach((f, i) => { f.w1.name = 'AsaE'; f.w2.name = 'AsaD'; protos['borboleta' + i] = f.g; });
  G.sprinklers.forEach(s => s.drops.forEach(d => skip.add(d))); protos.gota = G.sprinklers[0].drops[0];
  scene.children.forEach(c => { if (c.isLight) skip.add(c); if (c.isDirectionalLight) skip.add(c.target); });
  const world = scene.children.filter(c => !skip.has(c)).map(node);
  const P = {}; for (const k in protos) { const o = protos[k]; const save = o.matrix.clone(); o.matrix.identity(); P[k] = node(o); o.matrix.copy(save); }
  const flies = G.flies.map(f => ({ x: f.x, z: f.z, o: f.o }));
  const buildings = G.buildings.map(b => ({ x: b.x, z: b.z, w: b.w, d: b.d, h: b.h, mats: b.mats.map(m => m.uuid) }));
  const sol = Array.from(G.sol), mask = Array.from(G.mask);
  const ground = G.gc.toDataURL('image/png');
  const animals = G.an.map(a => ({ type: a.type, b: a.b, x: a.x, z: a.z, w: a.w, ph: a.ph, face: a.face }));
  const leafTex = G.leaves[0].sp.material.map.source.data.src.split('/').pop();
  const leaves = G.leaves.map(l => ({ color: l.sp.material.color.getHexString(), idx: Math.round(l.sp.material.map.offset.x * 4), t: l.t, src: l.src, o: l.o }));
  return { geos, mats, texs, world, protos: P, buildings, sol, mask, ground, animals, flies, leaves, leafTex,
    zones: G.zones, fields: G.fields.map(f => ({ n: f.n, k: f.k, r: f.r })), bridges: G.bridges, river: G.river, pond: G.pond,
    orchardStops: G.orchardStops, leafSpots: G.leafSpots, lamps: G.lamps,
    keys: G.KEYS.map(k => [k[0], k[1].getHexString(), k[2], k[3].getHexString(), k[4].getHexString(), k[5]]),
    npcs: G.npcs.map(n => ({ n: n.n, kind: n.kind, x: n.x, z: n.z, f: n.f })), player: { x: G.pl.x, z: G.pl.z, f: G.pl.f },
    sunoff: [G.SUNOFF.x, G.SUNOFF.y, G.SUNOFF.z] };
}
