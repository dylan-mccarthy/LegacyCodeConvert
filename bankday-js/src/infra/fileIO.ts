import fs from 'fs';
import path from 'path';
import { parse } from 'fast-csv';
import { TradeRec, ScenarioVector } from '../domain/types.js';
import { logger } from '../utils/logger.js';
import { DataLoadError } from '../utils/errors.js';

export async function readPositions(csvPath: string): Promise<TradeRec[]> {
    const trades: TradeRec[] = [];
    if (!fs.existsSync(csvPath)) {
        throw new DataLoadError(`Positions file not found: ${csvPath}`);
    }
    let isHeader = true;
    await streamCsv(csvPath, (row) => {
        if (isHeader) { isHeader = false; return; }
        if (row.length < 9) { return; }
        const [trade_id, ttype, ccy, notionalStr, spotStr, strikeStr, rateStr, volStr, tenorStr] = row;
        if (!trade_id) return;
        const notional = toNum(notionalStr);
        const spot = toNum(spotStr);
        const strike = toNum(strikeStr);
        const rate = toNum(rateStr);
        const vol = toNum(volStr);
        const tenor = toNum(tenorStr);
        // Basic validation mirroring Fortran rules
        if (ttype === 'EQ_CALL') {
            if ([notional, spot, strike, vol, tenor].some(v => v <= 0)) return;
        } else if (ttype === 'ZCB') {
            if (notional <= 0 || rate < 0 || tenor <= 0) return;
        } else {
            return; // unsupported type
        }
        const basePv = ttype === 'EQ_CALL'
            ? blackScholesCall(spot, strike, rate, vol, tenor)
            : zcbPrice(notional, rate, tenor);
        trades.push({ tradeId: trade_id, ttype: ttype as any, ccy, notional, spot, strike, rate, vol, tenor, basePv });
    });
    return trades;
}

export async function readScenarios(csvPath: string): Promise<ScenarioVector[]> {
    const scenarios: ScenarioVector[] = [];
    if (!fs.existsSync(csvPath)) {
        throw new DataLoadError(`Scenarios file not found: ${csvPath}`);
    }
    let header = true;
    await streamCsv(csvPath, (row) => {
        if (header) { header = false; return; }
        if (row.length < 3) return;
        const [sid, dSStr, drStr] = row;
        if (!sid) return;
        const dS = toNum(dSStr);
        const dr = toNum(drStr);
        scenarios.push({ id: sid, dS, dr });
    });
    return scenarios;
}

function streamCsv(file: string, onRow: (row: string[], line: number) => void): Promise<void> {
    return new Promise((resolve, reject) => {
        let line = 0;
        fs.createReadStream(file)
            .pipe(parse({ headers: false, trim: true }))
            .on('error', reject)
            .on('data', (row: string[]) => {
                line += 1;
                onRow(row, line);
            })
            .on('end', () => resolve());
    });
}

export function writeResults(outputDir: string, filename: string, rows: (string | number)[][]): void {
    if (!fs.existsSync(outputDir)) {
        fs.mkdirSync(outputDir, { recursive: true });
    }
    const filePath = path.join(outputDir, filename);
    const csv = rows.map(r => r.join(',')).join('\n');
    fs.writeFileSync(filePath, csv + '\n', 'utf-8');
    logger.info({ filePath }, 'Wrote results CSV');
}

function toNum(s: string | undefined): number {
    if (!s || s.trim() === '' || s === 'NA') return 0;
    const v = parseFloat(s);
    return Number.isFinite(v) ? v : 0;
}

// Pricing formulas (ported from Fortran pricing.f90)
function normCdf(x: number): number {
    const p = 0.2316419;
    const b1 = 0.319381530;
    const b2 = -0.356563782;
    const b3 = 1.781477937;
    const b4 = -1.821255978;
    const b5 = 1.330274429;
    if (x >= 0) {
        const t = 1.0 / (1.0 + p * x);
        return 1.0 - Math.exp(-0.5 * x * x) / Math.sqrt(2.0 * Math.acos(-1.0)) *
            (b1 * t + b2 * t ** 2 + b3 * t ** 3 + b4 * t ** 4 + b5 * t ** 5);
    } else {
        return 1.0 - normCdf(-x);
    }
}

function blackScholesCall(spot: number, strike: number, rate: number, vol: number, tenor: number): number {
    if (spot <= 0 || strike <= 0 || vol <= 0 || tenor <= 0) return 0;
    const d1 = (Math.log(spot / strike) + (rate + 0.5 * vol * vol) * tenor) / (vol * Math.sqrt(tenor));
    const d2 = d1 - vol * Math.sqrt(tenor);
    return spot * normCdf(d1) - strike * Math.exp(-rate * tenor) * normCdf(d2);
}

function zcbPrice(notional: number, rate: number, tenor: number): number {
    return notional * Math.exp(-rate * tenor);
}
