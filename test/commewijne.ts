import { commewijneGrid } from '../src/commewijneGrid';
import { commewijneTerrain } from '../src/commewijneTerrain';
test('real-world scenario fits the 120 by 100 simulation grid', () => {
  expect(commewijneGrid).toHaveLength(100);
  expect(commewijneGrid.every(row => row.length === 120)).toBe(true);
});
test('Commewijne lies southwest of the listing pin and leaves buildable land', () => {
  expect(commewijneTerrain(16, 73)).toBe('river');
  expect(commewijneTerrain(58, 39)).toBe('land');
  expect(commewijneTerrain(50, 55)).toBe('land');
  expect(commewijneGrid.join('').split('.').length).toBeGreaterThan(6000);
});
