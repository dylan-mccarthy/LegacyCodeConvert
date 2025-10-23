/// <reference types="node" />
import path from 'path';
import { readPositions, readScenarios, writeResults } from '../infra/fileIO.js';
import { loadConfig } from '../infra/config.js';
import { computeScenarioTotals } from '../services/pricingService.js';
import { computeVarFromArray } from '../services/riskService.js';
import { logger } from '../utils/logger.js';

export async function run(): Promise<void> {
    try {
        const cfg = loadConfig();
        const positionsPath = path.resolve(cfg.positionsPath);
        const scenariosPath = path.resolve(cfg.scenariosPath);
        // Determine output directory: if using large dataset filenames and default outputDir, route to out_large
        let outputDirCfg = cfg.outputDir;
        const isLarge = /positions_large\.csv$/i.test(positionsPath) || /scenarios_large\.csv$/i.test(scenariosPath);
        if (isLarge && (cfg.outputDir === 'out' || cfg.outputDir === '' || cfg.outputDir === undefined)) {
            outputDirCfg = 'out_large';
        }
        const outputDir = path.resolve(outputDirCfg);

        logger.info({ positionsPath, scenariosPath }, 'Loading input data');

        const positions = await readPositions(positionsPath);
        const scenarios = await readScenarios(scenariosPath);

        const totals = computeScenarioTotals(positions, scenarios);
        const { var95, var99 } = computeVarFromArray(totals.scenarioPortfolioPnL, 0.95, 0.99);

        // pricing.csv now only base scenario PVs to keep size manageable
        writeResults(outputDir, 'pricing.csv', totals.baseTradePvs.map(p => [p.tradeId, totals.baseScenarioId, p.pv]));
        // pnl.csv contains scenario PnL (index order matches scenarios array)
        writeResults(outputDir, 'pnl.csv', Array.from(totals.scenarioPortfolioPnL).map((v, i) => [scenarios[i].id, v]));
        writeResults(outputDir, 'var.csv', [[var95, var99]]);

        logger.info({ counts: { trades: positions.length, scenarios: scenarios.length }, outputDir }, 'Batch completed');
    } catch (err) {
        logger.error({ err }, 'Batch failed');
        process.exitCode = 1;
    }
}

// Allow direct CLI invocation
if (import.meta.url === `file://${process.argv[1]}`) {
    run();
}
