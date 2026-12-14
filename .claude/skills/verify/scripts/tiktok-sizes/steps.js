// Helpers the cells' steps call. Harness only: hideWall() hides TikTok's logged-out login wall so the feed under it can be measured.
const pause = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));
const press = async (element, what) => {
    if (!element) throw new Error(`not found: ${what}`);
    (element.closest('button, a, [role=button], [role=tab], [data-e2e=channel-item]') || element).click();
    await pause(2.5);
};
const text = (wanted) => press([...document.querySelectorAll('body *')]
    .find((e) => e.children.length === 0 && e.textContent.trim() === wanted && e.getClientRects().length), wanted);
const e2e = (id) => press(document.querySelector(`[data-e2e="${id}"]`), id);
const hideWall = async () => {
    document.head.insertAdjacentHTML('beforeend', '<style>[class*="--DivModalContainer"], [data-testid="tux-web-modal"] { display: none !important; }</style>');
    await pause(1);
};
const openMonth = async () => {
    const select = document.querySelector('[data-e2e=select-container]');
    await press(select?.querySelector('[class*=DivSelectLabel]') || select, 'month select');
};
const playerMenu = () => press([...document.querySelectorAll('[class*=DivControlsRow] button[aria-haspopup=dialog]')].pop(), 'player menu');
// The logged-out feed opens on a photo post more often than not. The menu belongs to a video.
const videoMenu = async () => {
    const current = () => [...document.querySelectorAll('video')].find((v) => Math.abs(v.getBoundingClientRect().top) < 50);
    for (let i = 0; i < 3 && !current(); i++) await press(document.querySelector('[data-e2e=feed-navigation-next]'), 'next video');
    const video = current();
    if (!video) throw new Error('no video on screen');
    video.dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true, clientX: 140, clientY: 200, button: 2, view: window }));
    await pause(1);
};
