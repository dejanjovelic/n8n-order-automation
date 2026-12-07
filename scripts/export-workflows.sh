#!/usr/bin/env bash
# Izvozi objavljene workflow-e iz n8n-a u ./workflows, spremno za commit.
# Lozinke se NE izvoze: u JSON-u ostaje samo ime i ID credential-a.
set -euo pipefail
export MSYS_NO_PATHCONV=1 
docker compose exec -T n8n n8n export:workflow --all --separate --pretty --output=/home/node/workflows/

# Uklanja podatke o vlasniku (ime i mejl), daje fajlovima čitljiva imena
# i izostavlja workflow-e koji nisu objavljeni (npr. vežbe).
docker compose exec -T n8n node - <<'JS'
const fs = require('fs');
const dir = '/home/node/workflows/';
const files = fs.readdirSync(dir).filter(f => f.endsWith('.json'));
const read = f => JSON.parse(fs.readFileSync(dir + f, 'utf8'));
const write = (f, wf) => {
  delete wf.shared;
  fs.writeFileSync(dir + f, JSON.stringify(wf, null, 2) + '\n');
};
// Prvo postojeći fajlovi, pa sveže izvezeni (id.json), da novi zamene stare.
const isExport = f => f === read(f).id + '.json';
const exported = files.filter(isExport);
files.filter(f => !exported.includes(f)).forEach(f => write(f, read(f)));
for (const f of exported) {
  const wf = read(f);
  fs.unlinkSync(dir + f);
  if (!wf.active) continue;
  const slug = wf.name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
  write(slug + '.json', wf);
}
JS

echo "Izvezeno u ./workflows:"
ls -1 workflows/*.json
