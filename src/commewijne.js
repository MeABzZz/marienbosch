/* Mariënbosch modifications, 2026. GPLv3 with upstream additional terms. */
import { GameMap } from './gameMap.js';
import { DIRT, RIVER, WOODS, REDGE } from './tileValues.ts';
import { BLBNBIT, BULLBIT } from './tileFlags.ts';
import { commewijneTerrain } from './commewijneTerrain.ts';

export function makeCommewijneMap() {
  const map = new GameMap(120, 100, DIRT);
  for (let y = 0; y < map.height; y++) for (let x = 0; x < map.width; x++) {
    switch (commewijneTerrain(x, y)) {
      case 'river': map.setTile(x, y, RIVER, 0); break;
      case 'bank': map.setTile(x, y, REDGE, BULLBIT); break;
      case 'woodland': map.setTile(x, y, WOODS, BLBNBIT); break;
    }
  }
  return map;
}
