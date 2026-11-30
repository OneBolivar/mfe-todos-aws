#!/usr/bin/env bash
set -Eeuo pipefail

# Ejecutar en CloudShell de la cuenta que aloja el Shell de Juan.
shell_expected_account=${1:?Indica el ID de la cuenta AWS que aloja el Shell.}
shell_domain=d1ykub9gcq8bmq.cloudfront.net
shell_old_viewer=https://d1uzpk097vso8n.cloudfront.net/todo-viewer.js
shell_new_viewer=https://d29726flhx4l83.cloudfront.net/todo-viewer.js
shell_workdir=$(mktemp -d "$HOME/recuperacion-shell-20261130.XXXXXX")

aws_shell() { aws --region us-east-2 --no-cli-pager "$@"; }

shell_account=$(aws_shell sts get-caller-identity --query Account --output text)
if [[ "$shell_account" != "$shell_expected_account" ]]; then
  printf 'Cuenta incorrecta: se detuvo la actualizacion.\n' >&2
  exit 1
fi

# Comprobar que la nueva entrada y su dependencia ya se pueden importar.
python3 - "$shell_new_viewer" "$shell_domain" <<'PY'
import re
import sys
import urllib.parse
import urllib.request

origin = 'https://' + sys.argv[2]
def read(url):
    request = urllib.request.Request(url, headers={'Origin': origin})
    with urllib.request.urlopen(request, timeout=30) as response:
        assert response.status == 200
        assert 'javascript' in response.headers.get('Content-Type', '')
        assert response.headers.get('Access-Control-Allow-Origin') == origin
        return response.read().decode('utf-8')
entry = read(sys.argv[1])
match = re.fullmatch(r"export \{ VERSION \} from '\./(assets/todo-viewer-[A-Za-z0-9_-]+\.js)';\s*", entry)
assert match, 'La entrada del Viewer no tiene el formato esperado.'
read(urllib.parse.urljoin(sys.argv[1], match.group(1)))
print('Nueva entrada y dependencia verificadas por HTTPS con CORS.')
PY

shell_distribution=$(aws_shell cloudfront list-distributions \
  --query "DistributionList.Items[?DomainName=='$shell_domain'].Id" --output text)
if [[ ! "$shell_distribution" =~ ^[A-Z0-9]+$ || "$shell_distribution" == None ]]; then
  printf 'Esta cuenta no contiene la distribucion oficial del Shell.\n' >&2
  exit 1
fi

aws_shell cloudfront get-distribution --id "$shell_distribution" \
  --output json > "$shell_workdir/distribucion.json"
python3 - "$shell_workdir/distribucion.json" "$shell_expected_account" > "$shell_workdir/origen.txt" <<'PY'
import fnmatch
import json
import re
import sys

distribution = json.load(open(sys.argv[1]))['Distribution']
assert distribution['DomainName'] == 'd1ykub9gcq8bmq.cloudfront.net'
assert distribution['ARN'].split(':')[4] == sys.argv[2]
config = distribution['DistributionConfig']
target = config['DefaultCacheBehavior']['TargetOriginId']
for behavior in config.get('CacheBehaviors', {}).get('Items', []):
    if fnmatch.fnmatchcase('/registry.json', '/' + behavior['PathPattern'].lstrip('/')):
        target = behavior['TargetOriginId']
        break
origins = [o for o in config['Origins']['Items'] if o['Id'] == target]
assert len(origins) == 1, 'No se encontro un origen unico para el Shell.'
origin = origins[0]
assert 'S3OriginConfig' in origin, 'El origen del Shell no es el S3 esperado.'
match = re.fullmatch(r'([a-z0-9][a-z0-9.-]+)\.s3(?:[.-][a-z0-9-]+)?\.amazonaws\.com', origin['DomainName'])
assert match, 'El dominio de origen no coincide con un bucket S3 REST.'
prefix = origin.get('OriginPath', '').strip('/')
assert '..' not in prefix.split('/')
print(match.group(1))
print((prefix + '/' if prefix else '') + 'registry.json')
PY
mapfile -t shell_origin < "$shell_workdir/origen.txt"
[[ ${#shell_origin[@]} == 2 ]] || exit 1
shell_bucket=${shell_origin[0]}
shell_key=${shell_origin[1]}

shell_etag=$(aws_shell s3api get-object --bucket "$shell_bucket" \
  --key "$shell_key" --expected-bucket-owner "$shell_expected_account" \
  "$shell_workdir/registry-anterior.json" --query ETag --output text)
python3 - "$shell_workdir/registry-anterior.json" "$shell_old_viewer" "$shell_new_viewer" \
  > "$shell_workdir/registry.json" <<'PY'
import json
import sys

registry = json.load(open(sys.argv[1]))
matches = [m for m in registry['mfes'] if m.get('name') == 'viewer']
assert len(matches) == 1, 'El registro debe contener un solo Viewer.'
viewer = matches[0]
assert viewer['tag'] == 'todo-viewer' and viewer['slot'] == 'slot-viewer'
assert viewer['url'] in (sys.argv[2], sys.argv[3]), 'El enlace fue cambiado por otra persona. Revisar antes de sobrescribir.'
viewer['url'] = sys.argv[3]
print(json.dumps(registry, ensure_ascii=False, indent=2))
PY

# If-Match evita sobrescribir una actualizacion concurrente del registro.
aws_shell s3api put-object --bucket "$shell_bucket" --key "$shell_key" \
  --body "$shell_workdir/registry.json" --content-type application/json \
  --cache-control 'public,max-age=0,must-revalidate' --if-match "$shell_etag" \
  --expected-bucket-owner "$shell_expected_account" > "$shell_workdir/publicacion.json"
shell_invalidation=$(aws_shell cloudfront create-invalidation --distribution-id "$shell_distribution" \
  --paths /registry.json --query Invalidation.Id --output text)
aws_shell cloudfront wait invalidation-completed --distribution-id "$shell_distribution" --id "$shell_invalidation"
printf 'REGISTRO_ACTUALIZADO\nShell: https://%s/\nRespaldo: %s\n' "$shell_domain" "$shell_workdir/registry-anterior.json"
