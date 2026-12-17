import { commewijneTerrain } from '../src/commewijneTerrain';

test('the starter scenario has a main river, a canal and buildable inland ground', () => {
  expect(commewijneTerrain(60, 5)).toBe('river');
  expect(commewijneTerrain(43, 40)).toBe('river');
  expect(commewijneTerrain(57, 50)).toBe('land');
  expect(commewijneTerrain(106, 76)).toBe('river');
  const cells = Array.from({length: 12000}, (_, i) => [i % 120, Math.floor(i / 120)]);
  const count = cells.filter(([x,y]) => commewijneTerrain(x,y) === 'land').length;
  expect(count).toBeGreaterThan(6000);
});
