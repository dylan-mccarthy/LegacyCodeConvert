import { z } from 'zod';

const ConfigSchema = z.object({
    positionsPath: z.string().default('../bankday/data/positions.csv'),
    scenariosPath: z.string().default('../bankday/data/scenarios.csv'),
    outputDir: z.string().default('out'),
    tolerancePv: z.number().nonnegative().default(1e-6),
    tolerancePnl: z.number().nonnegative().default(1e-6),
    toleranceVar: z.number().nonnegative().default(1e-6)
});

export type AppConfig = z.infer<typeof ConfigSchema>;

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
    const parsed = ConfigSchema.parse({
        positionsPath: env.BANKDAY_POSITIONS_PATH,
        scenariosPath: env.BANKDAY_SCENARIOS_PATH,
        outputDir: env.BANKDAY_OUTPUT_PATH,
        tolerancePv: env.BANKDAY_TOL_PV ? Number(env.BANKDAY_TOL_PV) : undefined,
        tolerancePnl: env.BANKDAY_TOL_PNL ? Number(env.BANKDAY_TOL_PNL) : undefined,
        toleranceVar: env.BANKDAY_TOL_VAR ? Number(env.BANKDAY_TOL_VAR) : undefined
    });
    return parsed;
}
