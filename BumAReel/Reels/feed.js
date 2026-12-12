// Shared by every source. Runs as the body of a function that gets the source's feedPath.
if (window.bumAReel) return;

const root = document.documentElement;
let muted = true;
let wasPlaying = false;
// Set while the app has paused this feed. The page may start a reel by itself, which is paused again.
let suspended = false;

const isOnFeed = () => location.pathname.startsWith(feedPath);
const videos = () => [...document.querySelectorAll('video')];
const isOnScreen = (element) => {
    const rect = element.getBoundingClientRect();
    return rect.height > 0 && Math.abs(rect.top) < rect.height / 2;
};
const currentVideo = () => videos().find(isOnScreen);
const feedScroller = () => {
    let node = currentVideo();
    while (node && getComputedStyle(node).overflowY !== 'scroll') node = node.parentElement;
    return node;
};

// Sources mute every new reel, so the chosen state is applied as each one starts.
// It also replays the current reel whenever the page regains focus, so a reel
// paused with Space is paused again until Space plays it.
let held = null;
document.addEventListener('play', (event) => {
    event.target.muted = muted;
    if (event.target === held || suspended) event.target.pause();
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
    isOnFeed,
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
        if (suspended) return;
        suspended = true;
        wasPlaying = currentVideo()?.paused === false;
        videos().forEach((video) => video.pause());
    },
    resume: () => {
        suspended = false;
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
// Captured before the page sees the key. Typing into the login form passes through untouched.
document.addEventListener('keydown', (event) => {
    if (!isOnFeed()) return;
    if (event.metaKey || event.ctrlKey || event.altKey) return;
    const target = event.target;
    if (target.isContentEditable || target.closest?.('input, textarea, select')) return;
    const action = keyActions[event.key.toLowerCase()];
    if (!action) return;
    event.preventDefault();
    event.stopPropagation();
    action();
}, true);
