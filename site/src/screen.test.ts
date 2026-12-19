import { describe, expect, it } from 'vitest';
import { fitPanel } from './screen';
import type { Size } from './state';

describe('fitPanel', () => {
  it('uses the app sizes on a window as large as the MacBook screen, and never larger', () => {
    for (const viewport of [{ width: 1710, height: 1107 }, { width: 2560, height: 1300 }])
      expect(fitPanel('medium', viewport, false)).toEqual({ width: 360, height: 640, sides: 'beside' });
  });

  it.each([
    [1280, 720],
    [1440, 790],
    [1512, 860],
    [1728, 1000],
    [1920, 1080],
  ])('drops as far down a %ix%i window as the app does down a MacBook screen', (width, height) => {
    const share = (size: Size) => fitPanel(size, { width, height }, false).height / height;
    expect(share('small')).toBeCloseTo(512 / 1107, 2);
    expect(share('medium')).toBeCloseTo(640 / 1107, 2);
    expect(share('large')).toBeCloseTo(768 / 1107, 2);
  });

  it('stops shrinking before the side buttons get too small to click', () => {
    expect(fitPanel('medium', { width: 800, height: 640 }, false)).toMatchObject({ width: 216, height: 384 });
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
