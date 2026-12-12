(() => {
    if (window.bumAReel) return;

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
        root.toggleAttribute('data-bum-a-reel-feed', location.pathname.startsWith('/reels'));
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

    window.bumAReel = {};
})();
