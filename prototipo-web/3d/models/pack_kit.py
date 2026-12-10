import json,struct,base64,glob,os,sys
D=sys.argv[1];out={}
CT={5126:('f',4),5123:('H',2),5125:('I',4),5121:('B',1)};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(d,bin_,i):
    a=d['accessors'][i];bv=d['bufferViews'][a['bufferView']];fmt,sz=CT[a['componentType']];n=NC[a['type']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0);stride=bv.get('byteStride',sz*n);vals=bytearray()
    for k in range(a['count']):vals+=bin_[off+k*stride:off+k*stride+sz*n]
    t={'f':'f32','H':'u16','I':'u32','B':'u8'}[fmt]
    return {'t':t,'n':n,'b':base64.b64encode(bytes(vals)).decode()}
def load(path):
    if path.endswith('.glb'):
        b=open(path,'rb').read();L=struct.unpack('<I',b[12:16])[0];d=json.loads(b[20:20+L]);o=20+L;BL=struct.unpack('<I',b[o:o+4])[0];return d,b[o+8:o+8+BL]
    d=json.load(open(path));return d,open(os.path.join(os.path.dirname(path),d['buffers'][0]['uri']),'rb').read()
for path in sorted(glob.glob(D+'/q/*.gltf')+glob.glob(D+'/k/*.glb')):
    name=os.path.basename(path).rsplit('.',1)[0];d,bin_=load(path);parts=[]
    for node in d['nodes']:
        if 'mesh' not in node:continue
        for p in d['meshes'][node['mesh']]['primitives']:
            m=d['materials'][p['material']] if 'material' in p else {};pb=m.get('pbrMetallicRoughness',{})
            tex=None
            if 'baseColorTexture' in pb:tex=d['images'][d['textures'][pb['baseColorTexture']['index']]['source']]['uri']
            parts.append({'pos':acc(d,bin_,p['attributes']['POSITION']),'nor':acc(d,bin_,p['attributes']['NORMAL']) if 'NORMAL' in p['attributes'] else None,
              'uv':acc(d,bin_,p['attributes']['TEXCOORD_0']) if 'TEXCOORD_0' in p['attributes'] else None,'idx':acc(d,bin_,p['indices']) if 'indices' in p else None,
              'mat':{'name':m.get('name',''),'tex':tex,'color':pb.get('baseColorFactor',[1,1,1,1]),'alpha':m.get('alphaMode','OPAQUE'),'cut':m.get('alphaCutoff',.5),'ds':m.get('doubleSided',False)},
              'trs':[node.get('translation',[0,0,0]),node.get('rotation',[0,0,0,1]),node.get('scale',[1,1,1])]})
    out[name]=parts
json.dump(out,open(D+'/kit.json','w'),separators=(',',':'))
print(len(out),os.path.getsize(D+'/kit.json'))
