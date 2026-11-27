"""Run the real Dart adapter in an isolated MobileLab sandbox, including restart."""
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import tempfile
import time
import urllib.request
ROOT=Path(__file__).resolve().parents[1]
def verify():
    binary=os.environ.get('MOBILELAB_BIN') or shutil.which('mobilelab')
    if not binary: raise SystemExit('Instala MobileLab 1.1.0 y define MOBILELAB_BIN o PATH.')
    binary=str(Path(binary).resolve())
    with tempfile.TemporaryDirectory(prefix='huerto_mobilelab_') as directory:
        sandbox=Path(directory)
        with socket.socket() as listener: listener.bind(('127.0.0.1',0));port=listener.getsockname()[1]
        source=(ROOT/'mobilelab.yaml').read_text(encoding='utf-8');config,count=re.subn(r'(?m)^([ \t]*port:[ \t]*)\d+[ \t]*$',rf'\g<1>{port}',source,count=1)
        if count!=1: raise RuntimeError('No se pudo asignar un puerto aislado')
        (sandbox/'mobilelab.yaml').write_text(config,encoding='utf-8');shutil.copytree(ROOT/'mobilelab',sandbox/'mobilelab',ignore=shutil.ignore_patterns('*.db*','*.sqlite*','*.log','*.state.json'));base=f'http://127.0.0.1:{port}'
        def stop(process):
            if process.poll() is None: process.terminate()
            try: process.wait(timeout=10)
            except subprocess.TimeoutExpired: process.kill();process.wait(timeout=5)
        def start(log):
            process=subprocess.Popen([binary,'start','--headless'],cwd=sandbox,stdout=log,stderr=subprocess.STDOUT)
            try:
                for _ in range(100):
                    if process.poll() is not None: raise RuntimeError('MobileLab terminó antes de estar listo')
                    try:
                        with urllib.request.urlopen(base+'/api/plants',timeout=1) as response:
                            if response.status==200:return process
                    except OSError: time.sleep(.1)
                raise RuntimeError('MobileLab no estuvo listo a tiempo')
            except BaseException: stop(process);raise
        def adapter(phase): subprocess.run(['flutter','test','tool/integration/mobilelab_repository_test.dart',f'--dart-define=MOBILELAB_TEST_URL={base}',f'--dart-define=MOBILELAB_TEST_PHASE={phase}'],cwd=ROOT,check=True)
        with open(sandbox/'integration.log','w+',encoding='utf-8') as log:
            process=None
            try: process=start(log);adapter('create');stop(process);process=start(log);adapter('restart');print('PASS: adaptador Dart CRUD real; planta, rutina y observación sobrevivieron al reinicio SQLite.')
            except BaseException: log.flush();log.seek(0);print(log.read());raise
            finally:
                if process is not None: stop(process)
if __name__=='__main__':verify()
