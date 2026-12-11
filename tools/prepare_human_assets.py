"""Prepare the selected CC0 Quaternius meshes; never download or execute vendor code.

Pass the three extracted Standard archive roots. Heads/hair are baked into their
head-bone space for attachment to the outfit's existing humanoid skeleton.
"""
import argparse
import copy
import json
import pathlib
import shutil
import numpy as np

def accessor(document, buffers, index):
    a = document['accessors'][index]
    view = document['bufferViews'][a['bufferView']]
    dtype = {5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    width = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    stride = view.get('byteStride', np.dtype(dtype).itemsize * width)
    start = view.get('byteOffset',0) + a.get('byteOffset',0)
    return np.ndarray((a['count'],width), dtype=dtype, buffer=buffers[view['buffer']], offset=start, strides=(stride,np.dtype(dtype).itemsize)).copy()

def copy_dependencies(source, destination):
    document = json.loads(source.read_text())
    destination.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, destination/source.name)
    for entry in document.get('buffers',[]) + document.get('images',[]):
        name = entry.get('uri')
        if not name: continue
        path = source.parent/name
        if not path.exists(): path = source.parent/name.replace('_png.png','.png')
        if not path.exists(): raise FileNotFoundError(path)
        shutil.copyfile(path, destination/name)

def head_mesh(source, destination, name, face_only=False):
    document = json.loads(source.read_text())
    buffers = [(source.parent/b['uri']).read_bytes() for b in document['buffers']]
    skin = document['skins'][0]
    head = next(i for i,n in enumerate(document['nodes']) if n.get('name')=='Head')
    head_joint = skin['joints'].index(head)
    neck_joints = [i for i,n in enumerate(skin['joints']) if document['nodes'][n].get('name') in ['Head','neck_01']]
    inverse_bind = accessor(document,buffers,skin['inverseBindMatrices'])[head_joint].reshape(4,4).T
    out = copy.deepcopy(document)
    out['nodes'] = [{'name':name, 'mesh':0}]
    out['scenes'] = [{'nodes':[0]}]
    out['scene'] = 0
    out.pop('skins',None); out.pop('animations',None)
    out['accessors'] = []; out['bufferViews'] = []
    payload = bytearray()
    def put(array, kind, component=5126):
        array = np.ascontiguousarray(array,dtype='<f4' if component==5126 else '<u4')
        while len(payload)%4: payload.append(0)
        offset = len(payload); payload.extend(array.tobytes())
        out['bufferViews'].append({'buffer':0,'byteOffset':offset,'byteLength':array.nbytes})
        a = {'bufferView':len(out['bufferViews'])-1,'componentType':component,'count':len(array),'type':kind}
        if kind=='VEC3': a.update(min=array.min(axis=0).tolist(),max=array.max(axis=0).tolist())
        out['accessors'].append(a)
        return len(out['accessors'])-1
    primitives = []
    for mesh in document['meshes']:
        for primitive in mesh['primitives']:
            attrs = primitive['attributes']
            positions = accessor(document,buffers,attrs['POSITION'])
            joints = accessor(document,buffers,attrs['JOINTS_0'])
            weights = accessor(document,buffers,attrs['WEIGHTS_0'])
            indices = accessor(document,buffers,primitive['indices']).reshape(-1,3)
            if face_only:
                influence = np.where(np.isin(joints,neck_joints),weights,0).sum(axis=1)
                indices = indices[np.all(influence[indices]>.98,axis=1)]
            if not len(indices): continue
            used, remapped = np.unique(indices.ravel(),return_inverse=True)
            local = (inverse_bind @ np.column_stack([positions[used],np.ones(len(used))]).T).T[:,:3]
            normals = accessor(document,buffers,attrs['NORMAL'])[used] @ inverse_bind[:3,:3].T
            normals /= np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-8)
            new_attrs = {'POSITION':put(local,'VEC3'),'NORMAL':put(normals,'VEC3')}
            for key in ['TEXCOORD_0','TEXCOORD_1']:
                if key in attrs: new_attrs[key] = put(accessor(document,buffers,attrs[key])[used],'VEC2')
            primitives.append({'attributes':new_attrs,'indices':put(remapped,'SCALAR',5125),'material':primitive.get('material',0)})
    out['meshes'] = [{'name':name,'primitives':primitives}]
    out['buffers'] = [{'uri':name+'.bin','byteLength':len(payload)}]
    destination.mkdir(parents=True,exist_ok=True)
    (destination/(name+'.bin')).write_bytes(payload)
    for entry in out.get('images',[]):
        path = source.parent/entry['uri']
        if not path.exists():path=source.parent/entry['uri'].replace('_png.png','.png')
        shutil.copyfile(path,destination/entry['uri'])
    (destination/(name+'.gltf')).write_text(json.dumps(out,separators=(',',':'))+'\n',encoding='utf-8')
    print(name, sum(out['accessors'][p['indices']]['count']//3 for p in primitives),'triangles')

def main():
    parser=argparse.ArgumentParser()
    for argument in ['base','outfits','animations']:parser.add_argument('--'+argument,required=True,type=pathlib.Path)
    parser.add_argument('--output',type=pathlib.Path,default=pathlib.Path('assets/humans'))
    args=parser.parse_args(); target=args.output
    outfits=args.outfits/'Exports/glTF (Godot-Unreal)/Outfits'
    for name in ['Female_Peasant','Male_Peasant','Male_Ranger']:
        copy_dependencies(outfits/(name+'.gltf'),target/'outfits')
    base=args.base/'Base Characters/Godot - UE'
    for sex in ['Female','Male']:
        head_mesh(base/('Superhero_'+sex+'_FullBody.gltf'),target/'heads',sex+'_Head',True)
    hair=args.base/'Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)'
    for name in ['Hair_Long','Hair_SimpleParted','Hair_Beard']:
        head_mesh(hair/(name+'.gltf'),target/'heads',name)
    shutil.copyfile(args.base/'License_Standard.txt',target/'LICENSE-Base.txt')
    shutil.copyfile(args.outfits/'License_Standard.txt',target/'LICENSE-Outfits.txt')
    shutil.copyfile(args.animations/'License.txt',target/'LICENSE-Animations.txt')
    shutil.copyfile(args.animations/'Unreal-Godot/UAL1_Standard.glb',target/'Animations.glb')

if __name__=='__main__':main()
