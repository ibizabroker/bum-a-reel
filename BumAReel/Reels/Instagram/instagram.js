(() => {
    if (window.bumAReel) return;

    const root = document.documentElement;
    let muted = true;
    let wasPlaying = false;

    const isOnScreen = (element) => {
        const rect = element.getBoundingClientRect();
        return rect.height > 0 && Math.abs(rect.top) < rect.height / 2;
    };
    const videos = () => [...document.querySelectorAll('video')];
    const currentVideo = () => videos().find(isOnScreen);
    const feedScroller = () => {
        let node = currentVideo();
        while (node && getComputedStyle(node).overflowY !== 'scroll') node = node.parentElement;
        return node;
    };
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

    // Instagram mutes every new reel, so the chosen state is applied as each one starts.
    // It also replays the current reel whenever the page regains focus, so a reel
    // paused with Space is paused again until Space plays it.
    let held = null;
    document.addEventListener('play', (event) => {
        event.target.muted = muted;
        if (event.target === held) event.target.pause();
    }, true);

    const step = (direction) => {
        const scroller = feedScroller();
        scroller?.scrollBy({ top: direction * scroller.clientHeight, behavior: 'smooth' });
    };
    const setMuted = (value) => {
        muted = value;
        for (const video of videos()) video.muted = value;
    };

    window.bumAReel = {
        next: () => step(1),
        previous: () => step(-1),
        togglePlay: () => {
            const video = currentVideo();
            if (!video) return;
            held = video.paused ? null : video;
            video.paused ? video.play() : video.pause();
        },
        // Remembers whether a reel was playing, so resume only restarts what this pause stopped.
        pause: () => {
            wasPlaying = currentVideo()?.paused === false;
            videos().forEach((video) => video.pause());
        },
        resume: () => {
            if (wasPlaying) currentVideo()?.play();
            wasPlaying = false;
        },
        toggleMute: () => {
            setMuted(!muted);
            window.webkit?.messageHandlers?.bumAReel?.postMessage({ muted });
        },
        setMuted,
    };

    const keyActions = {
        arrowdown: window.bumAReel.next,
        j: window.bumAReel.next,
        arrowup: window.bumAReel.previous,
        k: window.bumAReel.previous,
        ' ': window.bumAReel.togglePlay,
        m: window.bumAReel.toggleMute,
    };
    // Captured before Instagram sees the key. Typing into the login form passes through untouched.
    document.addEventListener('keydown', (event) => {
        if (event.metaKey || event.ctrlKey || event.altKey) return;
        const target = event.target;
        if (target.isContentEditable || target.closest?.('input, textarea, select')) return;
        const action = keyActions[event.key.toLowerCase()];
        if (!action) return;
        event.preventDefault();
        event.stopPropagation();
        action();
    }, true);
})();
