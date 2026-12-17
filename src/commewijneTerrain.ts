/* Mariënbosch modifications, 2026. GPLv3 with upstream additional terms. */
export type Terrain = 'river' | 'bank' | 'woodland' | 'land';

// Fictional terrain. These coordinates are game tiles, not survey coordinates.
export function commewijneTerrain(x: number, y: number): Terrain {
  const bank = Math.round(23 + 7 * Math.sin(x * 0.053) + 2 * Math.sin(x * 0.13));
  const canal = 42 + Math.round(2 * Math.sin(y * 0.19));
  const backWater = ((x - 106) / 12) ** 2 + ((y - 76) / 9) ** 2 < 1;
  const backMarsh = ((x - 106) / 14) ** 2 + ((y - 76) / 11) ** 2 < 1;
  if (y < bank || (y <= 49 && Math.abs(x - canal) <= 1) || backWater) return 'river';
  if (y === bank || (y <= 50 && Math.abs(x - canal) <= 2) || backMarsh) return 'bank';
  if (y > 55 && (x < 24 || x > 92) && (x * 19 + y * 11 + x * y) % 17 < 8) return 'woodland';
  return 'land';
}
