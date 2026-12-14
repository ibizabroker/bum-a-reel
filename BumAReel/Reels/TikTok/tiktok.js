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

    // Facebook, Google and Apple log in through a popup window, which cannot hand the login back to the panel.
    // The buttons share one markup and differ only in the platform React passes them.
    const popupLogins = new Set(['facebook', 'google', 'apple']);
    const platformOf = (button) => {
        let fiber = button[Object.keys(button).find((key) => key.startsWith('__reactFiber'))];
        for (let depth = 0; fiber && depth < 5; depth++, fiber = fiber.return) {
            if (fiber.memoizedProps?.platformType) return fiber.memoizedProps.platformType;
        }
    };
    new MutationObserver(() => {
        // A server-rendered page has no React props until it hydrates, so an unknown button is checked again later.
        for (const button of document.querySelectorAll('[data-e2e="channel-item"]:not([data-bum-a-reel])')) {
            const platform = platformOf(button);
            if (platform) button.dataset.bumAReel = popupLogins.has(platform) ? 'popup-login' : 'login';
        }
    }).observe(document.documentElement, { childList: true, subtree: true });

    // TikTok says to scan with the phone camera, but only the TikTok app's own scanner can log in.
    const qrSteps = [
        '1. Open the TikTok app, tap Search, then the scan icon at the top right',
        '2. Scan this code and confirm. The phone camera app does not work.',
    ];
    new MutationObserver(() => {
        const steps = document.querySelector('[data-e2e="qr-body"]')?.children;
        if (steps?.length === qrSteps.length) {
            qrSteps.forEach((line, i) => { if (steps[i].textContent !== line) steps[i].textContent = line; });
        }
        const loginModalInstruction = document.querySelector('[data-e2e="qr-code"]')?.parentElement.previousElementSibling;
        if (loginModalInstruction && loginModalInstruction.textContent !== qrSteps.join('')) {
            loginModalInstruction.replaceChildren(...qrSteps.map((line) => Object.assign(document.createElement('div'), { textContent: line })));
        }
    }).observe(document.documentElement, { childList: true, subtree: true, characterData: true });
})();
