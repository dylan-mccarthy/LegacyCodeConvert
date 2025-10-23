import { performance } from 'perf_hooks';
import path from 'path';
import { run as runBatch } from '../src/app/batchRunner.js';
import { loadConfig } from '../src/infra/config.js';
import fs from 'fs';

interface BenchResult { dataset: string; trades: number; scenarios: number; ms: number; }

async function benchmarkOnce(label: string, positionsPath: string, scenariosPath: string): Promise<BenchResult> {
    const cfg = loadConfig();
    // Temporarily override env for run
    const envBackup = { ...process.env };
    process.env.BANKDAY_POSITIONS_PATH = positionsPath;
    process.env.BANKDAY_SCENARIOS_PATH = scenariosPath;
    const t0 = performance.now();
    await runBatch();
    const ms = performance.now() - t0;
    // Infer counts from CSV headers (skip header line)
    const trades = fs.readFileSync(path.resolve(positionsPath), 'utf-8').trim().split(/\r?\n/).length - 1;
    const scenarios = fs.readFileSync(path.resolve(scenariosPath), 'utf-8').trim().split(/\r?\n/).length - 1;
    Object.assign(process.env, envBackup);
    return { dataset: label, trades, scenarios, ms: Math.round(ms) };
}

async function main() {
    const results: BenchResult[] = [];
    const smallPos = '../bankday/data/positions.csv';
    const smallScen = '../bankday/data/scenarios.csv';
    const largePos = '../bankday/data/positions_large.csv';
    const largeScen = '../bankday/data/scenarios_large.csv';
    if (fs.existsSync(path.resolve(smallPos))) {
        results.push(await benchmarkOnce('small', smallPos, smallScen));
    }
    if (fs.existsSync(path.resolve(largePos))) {
        results.push(await benchmarkOnce('large', largePos, largeScen));
    }
    console.table(results);
}

main().catch(e => { console.error(e); process.exit(1); });
