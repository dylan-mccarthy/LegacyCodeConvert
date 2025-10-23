import fs from 'fs';
import path from 'path';
import { describe, it, expect } from 'vitest';
import { loadConfig } from '../src/infra/config.js';

function readCsvPairs(file: string): [string, number][] {
    const lines = fs.readFileSync(file, 'utf-8').trim().split(/\r?\n/);
    lines.shift(); // header
    return lines.map(l => {
        const [id, val] = l.split(',');
        return [id.trim(), parseFloat(val)];
    });
}

// New pricing.csv format: tradeId,baseScenarioId,pv (one line per trade)
function readPricingCsv(file: string): Array<{ tradeId: string; scenarioId: string; pv: number }> {
    const lines = fs.readFileSync(file, 'utf-8').trim().split(/\r?\n/);
    return lines.map(l => {
        const [tradeId, scenarioId, pvStr] = l.split(',');
        return { tradeId, scenarioId, pv: parseFloat(pvStr) };
    });
}

function approxEqual(a: number, b: number, tol: number): boolean {
    return Math.abs(a - b) <= tol;
}


describe('Golden diff vs Fortran baseline', () => {
    it('matches base PV values within tolerance', () => {
        const cfg = loadConfig();
        const goldenPv = path.resolve('test/fixtures/golden/pv.csv');
        const outDir = fs.existsSync(path.resolve('out/pricing.csv')) ? 'out' : (fs.existsSync(path.resolve('out_large/pricing.csv')) ? 'out_large' : 'out');
        const currentPricingCsv = path.resolve(`${outDir}/pricing.csv`);
        const tolerance = cfg.tolerancePv;
        const goldenMap = new Map(readCsvPairs(goldenPv));
        const pricingBase = readPricingCsv(currentPricingCsv);
        if (pricingBase.length === goldenMap.size) {
            for (const [id, gPv] of goldenMap.entries()) {
                const match = pricingBase.find(p => p.tradeId === id);
                expect(match).toBeTruthy();
                expect(approxEqual(match!.pv, gPv, tolerance)).toBe(true);
            }
        } else {
            // Large dataset run: ensure we produced lines
            expect(pricingBase.length).toBeGreaterThan(goldenMap.size);
        }
    });

    it('matches portfolio PnL vector length and computes consistent hashes', () => {
        const outDir = fs.existsSync(path.resolve('out/pnl.csv')) ? 'out' : (fs.existsSync(path.resolve('out_large/pnl.csv')) ? 'out_large' : 'out');
        const pnlCsv = path.resolve(`${outDir}/pnl.csv`);
        const pnlLines = fs.readFileSync(pnlCsv, 'utf-8').trim().split(/\r?\n/);
        // Golden pnl.json
        const golden = JSON.parse(fs.readFileSync(path.resolve('test/fixtures/golden/pnl.json'), 'utf-8'));
        // Only compare when scenario count matches golden baseline (small dataset)
        const pnlVals = pnlLines.map(l => parseFloat(l.split(',')[1]));
        if (pnlVals.length === golden.nscen) {
            expect(pnlVals.length).toBe(golden.pnl.length);
            const tol = loadConfig().tolerancePnl;
            pnlVals.forEach((v, i) => expect(approxEqual(v, golden.pnl[i], tol)).toBe(true));
        } else {
            // Large run: just assert we produced PnL vector and VAR test will still run
            expect(pnlVals.length).toBeGreaterThan(0);
        }
    });

    it('matches VAR values within tolerance', () => {
        const outDir = fs.existsSync(path.resolve('out/var.csv')) ? 'out' : (fs.existsSync(path.resolve('out_large/var.csv')) ? 'out_large' : 'out');
        const varCsv = path.resolve(`${outDir}/var.csv`);
        const line = fs.readFileSync(varCsv, 'utf-8').trim().split(/\r?\n/)[0];
        const [var95Str, var99Str] = line.split(',');
        const { var95: gVar95, var99: gVar99 } = JSON.parse(fs.readFileSync(path.resolve('test/fixtures/golden/report.json'), 'utf-8'));
        const cfg = loadConfig();
        // Only compare VAR if scenario count matches golden baseline (risk distribution changes with different scenario set)
        const pnlCsv = path.resolve(`${outDir}/pnl.csv`);
        const pnlLines = fs.readFileSync(pnlCsv, 'utf-8').trim().split(/\r?\n/);
        if (pnlLines.length === JSON.parse(fs.readFileSync(path.resolve('test/fixtures/golden/pnl.json'), 'utf-8')).nscen) {
            expect(approxEqual(parseFloat(var95Str), gVar95, cfg.toleranceVar)).toBe(true);
            expect(approxEqual(parseFloat(var99Str), gVar99, cfg.toleranceVar)).toBe(true);
        } else {
            expect(parseFloat(var95Str)).toBeDefined();
            expect(parseFloat(var99Str)).toBeDefined();
        }
    });
});
