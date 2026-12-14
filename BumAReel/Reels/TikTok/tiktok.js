(() => {
    // TikTok's desktop feed snaps inside a column that scrolls only through its own next and previous buttons.
    window.bumAReel.step = (direction) => {
        document.querySelector(`[data-e2e="feed-navigation-${direction > 0 ? 'next' : 'prev'}"]`)?.click();
    };

    // A video that reaches its end stops on its last frame without ending, so one stuck there starts over.
    let restart = 0;
    document.addEventListener('timeupdate', (event) => {
        const video = event.target;
        // Written so a video with no known duration yet never counts as near its end.
        if (!(video.duration - video.currentTime < 0.5)) return;
        const time = video.currentTime;
        clearTimeout(restart);
        restart = setTimeout(() => {
            if (!video.paused && video.currentTime === time) video.currentTime = 0;
        }, 500);
    }, true);

    // TikTok says to scan with the phone camera, but only the TikTok app's own scanner can log in.
    if (location.pathname.startsWith('/login/qrcode')) {
        const text = [
            '1. Open the TikTok app, tap Search, then the scan icon at the top right',
            '2. Scan this code and confirm. The phone camera app does not work.',
        ];
        new MutationObserver(() => {
            const steps = document.querySelector('[data-e2e="qr-body"]')?.children;
            if (steps?.length !== text.length) return;
            text.forEach((line, i) => { if (steps[i].textContent !== line) steps[i].textContent = line; });
        }).observe(document.documentElement, { childList: true, subtree: true, characterData: true });
    }
})();
