// The page width, and the outermost visible elements that reach past the panel's sides or, when fixed, its top or bottom.
const vw = document.documentElement.clientWidth, vh = document.documentElement.clientHeight;
const shown = (e) => {
    const style = getComputedStyle(e);
    return style.visibility !== 'hidden' && style.opacity !== '0' && e.getClientRects().length > 0;
};
// A box inside a scroller or a clipping box shows only the part inside it.
const clipped = (e, axis) => {
    for (let p = e.parentElement; p && p !== document.body; p = p.parentElement) {
        if (getComputedStyle(p)[axis] !== 'visible') return true;
    }
    return false;
};
const fixed = (e) => {
    for (let p = e; p && p !== document.body; p = p.parentElement) if (getComputedStyle(p).position === 'fixed') return true;
    return false;
};
const past = (e) => {
    const box = e.getBoundingClientRect();
    if (box.width < 2 || box.height < 2) return false;
    if (box.left < -0.5 || box.right > vw + 0.5) return !clipped(e, 'overflowX');
    return fixed(e) && (box.top < -0.5 || box.bottom > vh + 0.5) && !clipped(e, 'overflowY');
};
const name = (e) => e.dataset.e2e || String(e.className.baseVal ?? e.className).split(' ')[0].replace(/^.*--/, '').slice(0, 28) || e.tagName.toLowerCase();
const outer = [...document.body.querySelectorAll('*')].filter((e) => past(e) && shown(e) && !past(e.parentElement));
const where = (e) => { const b = e.getBoundingClientRect(); return `${name(e)}@${Math.round(b.left)}..${Math.round(b.right)},${Math.round(b.top)}..${Math.round(b.bottom)}`; };
const docW = document.documentElement.scrollWidth;
const fail = docW > vw || outer.length > 0;
return `${fail ? 'FAIL' : 'pass'} ${vw}x${vh} docW=${docW} past=${outer.length} ${outer.slice(0, 4).map(where).join(' ')}`;
