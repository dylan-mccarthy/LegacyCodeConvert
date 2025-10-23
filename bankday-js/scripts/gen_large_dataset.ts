import fs from 'fs';
import path from 'path';

interface GenConfig {
    trades: number;
    scenarios: number;
    eqCallRatio: number; // fraction of trades that are EQ_CALL
}

function randNorm(mean: number, std: number): number {
    // Box-Muller
    const u1 = Math.random();
    const u2 = Math.random();
    const z = Math.sqrt(-2 * Math.log(u1)) * Math.cos(2 * Math.PI * u2);
    return mean + std * z;
}

function clampPos(x: number, fallback: number): number {
    return x > 0 ? x : fallback;
}

function genPositions(cfg: GenConfig): string {
    const lines: string[] = [];
    lines.push('trade_id,type,ccy,notional,spot,strike,rate,vol,tenor_years');
    for (let i = 0; i < cfg.trades; i++) {
        const id = 'T' + String(i + 1).padStart(6, '0');
        const isEq = i < Math.floor(cfg.trades * cfg.eqCallRatio);
        if (isEq) {
            const spot = clampPos(randNorm(100, 10), 50);
            const strike = clampPos(spot * (0.95 + Math.random() * 0.1), spot * 0.9);
            const vol = clampPos(randNorm(0.25, 0.05), 0.15);
            const tenor = clampPos(randNorm(1.0, 0.5), 0.25);
            const notional = Math.round(100000 + Math.random() * 900000);
            const rate = clampPos(randNorm(0.03, 0.01), 0.005);
            lines.push([id, 'EQ_CALL', 'USD', notional, spot.toFixed(4), strike.toFixed(4), rate.toFixed(5), vol.toFixed(4), tenor.toFixed(4)].join(','));
        } else {
            const notional = Math.round(100000 + Math.random() * 2_000_000);
            const rate = clampPos(randNorm(0.025, 0.007), 0.003);
            const tenor = clampPos(randNorm(3.0, 1.5), 0.5);
            lines.push([id, 'ZCB', 'USD', notional, 'NA', 'NA', rate.toFixed(5), 'NA', tenor.toFixed(4)].join(','));
        }
    }
    return lines.join('\n') + '\n';
}

function genScenarios(n: number): string {
    const lines: string[] = [];
    lines.push('scenario_id,dS,dr');
    for (let i = 0; i < n; i++) {
        const id = 'S' + String(i).padStart(4, '0');
        // dS: relative spot shift ~ normal(0, 3%) clipped
        const dS = Math.max(-0.15, Math.min(0.15, randNorm(0, 0.03)));
        // dr: rate shift ~ normal(0, 10bps)
        const dr = randNorm(0, 0.001);
        lines.push([id, dS.toFixed(5), dr.toFixed(5)].join(','));
    }
    return lines.join('\n') + '\n';
}

function main() {
    const trades = parseInt(process.env.GEN_TRADES || '10000', 10); // default 10k
    const scenarios = parseInt(process.env.GEN_SCENARIOS || '500', 10); // default 500
    const eqRatio = parseFloat(process.env.GEN_EQ_RATIO || '0.4');
    const outDir = path.resolve('../bankday/data');
    const posFile = path.join(outDir, 'positions_large.csv');
    const scenFile = path.join(outDir, 'scenarios_large.csv');
    fs.writeFileSync(posFile, genPositions({ trades, scenarios, eqCallRatio: eqRatio }));
    fs.writeFileSync(scenFile, genScenarios(scenarios));
    console.log('Generated', posFile, 'and', scenFile, 'trades=', trades, 'scenarios=', scenarios);
}

main();
