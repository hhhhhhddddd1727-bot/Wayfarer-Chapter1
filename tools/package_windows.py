"""Package an already-tested embedded-PCK Windows build with license notices."""
import argparse,hashlib,json,subprocess,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--exe',type=Path,required=True);ap.add_argument('--output',type=Path,required=True);args=ap.parse_args()
 exe=args.exe.resolve();output=args.output.resolve()
 if output.exists():raise SystemExit('Refusing to overwrite existing release archive')
 if not exe.is_file():raise SystemExit('Missing executable')
 if subprocess.check_output(['git','-C',str(ROOT),'status','--porcelain']).strip():raise SystemExit('Commit source before packaging')
 commit=subprocess.check_output(['git','-C',str(ROOT),'rev-parse','HEAD']).decode().strip()
 files={exe.name:exe.read_bytes()}
 for name in ['GODOT-LICENSE.txt','GODOT-COPYRIGHT.txt','LICENSES.md','kaykit/LICENSE.txt','monsters/CC0-1.0.txt','monsters/KayKit-LICENSE.txt','fonts/OFL.txt','audio/cinematic/PROVENANCE.md','humans/PROVENANCE.md','humans/LICENSE-Base.txt','humans/LICENSE-Outfits.txt','humans/LICENSE-Animations.txt','humans/LICENSE-Actions.txt']:
  files['licenses/'+name]=(ROOT/'assets'/name).read_bytes()
 files['RELEASE_NOTES.md']=(ROOT/'CINEMATIC_RELEASE.md').read_bytes()
 files['Run-Compatibility.cmd']=('@echo off\r\n"%~dp0'+exe.name+'" --rendering-method gl_compatibility\r\n').encode()
 hashes={name:hashlib.sha256(data).hexdigest() for name,data in files.items()}
 files['RELEASE_MANIFEST.json']=(json.dumps({'source_commit':commit,'executable':exe.name,'files_sha256':hashes},indent=2)+'\n').encode()
 prefix='Wayfarer-GrandOpening/'
 output.parent.mkdir(parents=True,exist_ok=True)
 with zipfile.ZipFile(output,'x',compression=zipfile.ZIP_DEFLATED) as z:
  for name,data in files.items():z.writestr(prefix+name,data)
  if z.testzip():raise SystemExit('ZIP CRC failure')
 digest=hashlib.sha256(output.read_bytes()).hexdigest()
 output.with_suffix('.zip.sha256').write_text(digest+'  '+output.name+'\n')
 print('WINDOWS_PACKAGE:',output,'\nCOMMIT:',commit,'\nFILES:',len(files),'\nSHA256:',digest)
if __name__=='__main__':main()
