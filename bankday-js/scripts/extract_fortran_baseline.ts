import fs from 'fs';
import path from 'path';

// Simple script to regenerate pnl.json from Fortran binary output (already committed baseline).
// Little-endian layout: int64 nscen followed by nscen float64 values.

function main() {
    const binPath = process.argv[2] || path.resolve('../bankday/out/pnl.bin');
    const outPath = process.argv[3] || path.resolve('test/fixtures/golden/pnl.json');
    const buf = fs.readFileSync(binPath);
    if (buf.length < 8) throw new Error('Binary file too small');
    const nscen = buf.readBigInt64LE(0);
    const n = Number(nscen);
    const pnl: number[] = [];
    for (let i = 0; i < n; i++) {
        const off = 8 + i * 8;
        pnl.push(buf.readDoubleLE(off));
    }
    const json = { nscen: n, pnl };
    fs.writeFileSync(outPath, JSON.stringify(json, null, 2));
    console.log('Wrote', outPath);
}

main();
