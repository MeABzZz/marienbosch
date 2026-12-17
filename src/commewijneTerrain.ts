/* Mariënbosch modifications, 2026. GPLv3 with upstream additional terms. */
import { commewijneGrid } from './commewijneGrid';
export type Terrain = 'river' | 'bank' | 'woodland' | 'land';

// Approximate game cells, not a surveyed boundary or a flood model.
export function commewijneTerrain(x: number, y: number): Terrain {
  switch (commewijneGrid[y]?.[x]) {
    case '~': return 'river';
    case ':': return 'bank';
    case 'T': return 'woodland';
    default: return 'land';
  }
}
