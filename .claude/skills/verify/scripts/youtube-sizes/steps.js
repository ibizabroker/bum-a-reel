// Helpers the cells' steps call. Harness only: they press controls the way a tap would and never log in, type, like, subscribe or share.
const pause = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));
const press = async (element, what) => {
    if (!element) throw new Error(`not found: ${what}`);
    (element.closest('button, a, [role=button]') || element).click();
    await pause(2.5);
};
const labelled = (pattern) => [...document.querySelectorAll('button, [role=button]')]
    .find((e) => new RegExp(pattern, 'i').test(e.getAttribute('aria-label') || '') && e.getClientRects().length);
const tap = (pattern) => press(labelled(pattern), pattern);
const step = async (count = 1) => {
    for (let i = 0; i < count; i++) {
        window.bumAReel.step(1);
        await pause(2.5);
    }
};
