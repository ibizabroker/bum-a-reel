(() => {
    const root = document.documentElement;

    const outermostFixedAncestor = (element) => {
        let found = null;
        for (let node = element; node && node !== document.body; node = node.parentElement) {
            if (getComputedStyle(node).position === 'fixed') found = node;
        }
        return found;
    };
    const mark = (element, role) => {
        if (element && element.dataset.bumAReel !== role) element.dataset.bumAReel = role;
    };

    // Instagram's class names are generated per build, so the chrome is found
    // through its links and dialog roles and hidden at its fixed-position root.
    const markChrome = () => {
        root.toggleAttribute('data-bum-a-reel-feed', window.bumAReel.isOnFeed());
        const tabBar = outermostFixedAncestor(document.querySelector('a[href="/explore/"]'));
        // The height check stops a markup change from hiding the whole feed.
        if (tabBar && tabBar.getBoundingClientRect().height < innerHeight / 4) mark(tabBar, 'tab-bar');
        for (const dialog of document.querySelectorAll('[role="dialog"]')) {
            if (dialog.querySelector('a[href*="applink.instagram.com"]')) {
                mark(outermostFixedAncestor(dialog), 'app-prompt');
            }
        }
    };
    let markScheduled = false;
    new MutationObserver(() => {
        if (markScheduled) return;
        markScheduled = true;
        requestAnimationFrame(() => {
            markScheduled = false;
            markChrome();
        });
    }).observe(root, { childList: true, subtree: true });
    markChrome();

    // The mobile reels viewer moves only on drag gestures and loads the next page
    // as the drags near the end. Scrolling its container natively stops after the first page.
    const swipe = (direction) => {
        const x = innerWidth / 2;
        const target = document.elementFromPoint(x, innerHeight / 2);
        if (!target) return;
        const drag = (type, y) => target.dispatchEvent(new PointerEvent(type, {
            bubbles: true, cancelable: true, composed: true, view: window,
            pointerId: 1, pointerType: 'mouse', isPrimary: true,
            clientX: x, clientY: y, buttons: type === 'pointerup' ? 0 : 1,
        }));
        const [from, to] = direction > 0 ? [0.8, 0.1] : [0.1, 0.8];
        drag('pointerdown', innerHeight * from);
        drag('pointermove', innerHeight * (from + to) / 2);
        drag('pointermove', innerHeight * to);
        drag('pointerup', innerHeight * to);
    };
    window.bumAReel.step = swipe;

    // The comments sheet and other lists scroll natively. The feed is the scroller holding the reels.
    const inOtherScroller = (node) => {
        for (; node && node !== document.body; node = node.parentElement) {
            const scrolls = /auto|scroll/.test(getComputedStyle(node).overflowY) && node.scrollHeight > node.clientHeight;
            if (scrolls && !node.querySelector('video')) return true;
        }
        return false;
    };

    // One trackpad flick or wheel turn moves one reel, and the rest of it, momentum included, is swallowed.
    // A flick often starts while the last one's momentum still streams, so the app reports where each
    // trackpad gesture begins. A mouse wheel turn ends when the wheel has been quiet for a moment.
    let wheelTravel = 0;
    let wheelLocked = false;
    let wheelUnlock = 0;
    const beginWheelGesture = () => {
        wheelLocked = false;
        wheelTravel = 0;
    };
    window.bumAReel.beginWheelGesture = beginWheelGesture;
    document.addEventListener('wheel', (event) => {
        if (!window.bumAReel.isOnFeed() || inOtherScroller(event.target)) return;
        event.preventDefault();
        clearTimeout(wheelUnlock);
        wheelUnlock = setTimeout(beginWheelGesture, 200);
        if (wheelLocked) return;
        wheelTravel += event.deltaY;
        if (Math.abs(wheelTravel) < 30) return;
        wheelLocked = true;
        swipe(Math.sign(wheelTravel));
    }, { capture: true, passive: false });
})();
