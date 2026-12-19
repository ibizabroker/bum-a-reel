import { describe, expect, it } from 'vitest';
import { fitPanel } from './screen';

describe('fitPanel', () => {
  it('keeps the app sizes on a desktop', () => {
    expect(fitPanel('medium', { width: 1440, height: 900 }, false)).toEqual({ width: 360, height: 640, sides: 'beside' });
  });

  it('fits Large across a portrait phone and moves the buttons under it', () => {
    const large = fitPanel('large', { width: 390, height: 844 }, true);
    expect(large.sides).toBe('below');
    expect(large.width + 20).toBeLessThanOrEqual(390 - 16);
    expect(large.height + 56).toBeLessThanOrEqual(844);
  });

  it('fits Large under a landscape phone with the buttons beside it', () => {
    const large = fitPanel('large', { width: 844, height: 390 }, true);
    expect(large.sides).toBe('beside');
    expect(large.height).toBeLessThanOrEqual(390 - 8);
  });

  it('keeps the sizes distinct and at 9:16 on a phone', () => {
    const fits = (['small', 'medium', 'large'] as const).map((s) => fitPanel(s, { width: 375, height: 667 }, true));
    expect(fits[0]!.height).toBeLessThan(fits[1]!.height);
    expect(fits[1]!.height).toBeLessThan(fits[2]!.height);
    for (const f of fits) expect(Math.abs(f.width / f.height - 9 / 16)).toBeLessThan(0.01);
  });
});
