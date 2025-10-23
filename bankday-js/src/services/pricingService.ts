import { TradeRec, ScenarioVector } from '../domain/types.js';

export interface ScenarioTotals {
    baseScenarioId: string;
    baseTradePvs: { tradeId: string; pv: number }[]; // for golden diff only
    scenarioPortfolioPnL: Float64Array; // length nScenarios (portfolio total - base total)
    portfolioBasePv: number; // total base PV
}

export function computeScenarioTotals(trades: TradeRec[], scenarios: ScenarioVector[]): ScenarioTotals {
    if (scenarios.length === 0) throw new Error('No scenarios provided');
    const baseScenarioId = scenarios[0].id; // assume first is base (like Fortran ds(1), dr(1))
    const nScen = scenarios.length;
    const portfolioBasePv = trades.reduce((acc, t) => acc + t.basePv, 0);
    const scenarioTotals = new Float64Array(nScen); // portfolio PV per scenario
    const baseTradePvs: { tradeId: string; pv: number }[] = [];
    for (let sIdx = 0; sIdx < nScen; sIdx++) {
        const scen = scenarios[sIdx];
        let pvTotal = 0;
        for (const t of trades) {
            let pv: number;
            if (t.ttype === 'EQ_CALL') {
                const spotAdj = t.spot * (1 + scen.dS);
                const rateAdj = t.rate + scen.dr;
                pv = blackScholesCall(spotAdj, t.strike, rateAdj, t.vol, t.tenor);
            } else {
                pv = zcbPrice(t.notional, t.rate + scen.dr, t.tenor);
            }
            pvTotal += pv;
            if (sIdx === 0) baseTradePvs.push({ tradeId: t.tradeId, pv });
        }
        scenarioTotals[sIdx] = pvTotal;
    }
    // Convert scenarioTotals to PnL vs base
    const baseTotal = scenarioTotals[0];
    for (let i = 0; i < nScen; i++) {
        scenarioTotals[i] = scenarioTotals[i] - baseTotal;
    }
    return { baseScenarioId, baseTradePvs, scenarioPortfolioPnL: scenarioTotals, portfolioBasePv };
}

// Repeat pricing formulas here or import from a shared math module (TODO consolidate)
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
