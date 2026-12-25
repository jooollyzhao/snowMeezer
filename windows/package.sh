#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
python3 - <<'PY'
from zipfile import ZipFile, ZIP_DEFLATED
from pathlib import Path
import hashlib
package=Path('build/snowMeezer-Windows-x64.zip')
with ZipFile(package,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
    z.write('build/snowMeezer.exe','snowMeezer/snowMeezer.exe')
    for path,name in [('使用说明.txt','使用说明.txt'),('NOTICES.txt','NOTICES.txt'),
                      ('../LICENSE','LICENSE.txt'),('../mac/Resources/LICENSE-SnowTale.txt','LICENSE-SnowTale.txt')]:
        body=Path(path).read_text(encoding='utf-8-sig').replace('\n','\r\n')
        z.writestr('snowMeezer/'+name,body.encode('utf-8-sig'))
with ZipFile(package) as z:
    assert z.testzip() is None and len(z.namelist())==5
print(hashlib.sha256(package.read_bytes()).hexdigest(),package)
PY
