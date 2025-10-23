import fs from 'fs';
import path from 'path';
import crypto from 'crypto';

const GOLDEN_DIR = path.resolve('test/fixtures/golden');
const MANIFEST = path.join(GOLDEN_DIR, 'manifest.json');

function sha256(buf: Buffer): string {
    return crypto.createHash('sha256').update(buf).digest('hex');
}

function main() {
    const files = fs.readdirSync(GOLDEN_DIR).filter(f => !f.endsWith('manifest.json'));
    const manifest: Record<string, string> = {};
    for (const f of files) {
        const full = path.join(GOLDEN_DIR, f);
        const hash = sha256(fs.readFileSync(full));
        manifest[f] = hash;
    }
    fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2));
    console.log('Wrote manifest with', files.length, 'entries');
}

main();
