// Shared by every source. Runs as the body of a function that gets the source's feedPath and its key bindings.
if (window.bumAReel) return;

const root = document.documentElement;
let feedKeys = keys;
let muted = true;
let wasPlaying = false;
// Set while the app has paused this feed. The page may start a reel by itself, which is paused again.
let suspended = false;

const isOnFeed = () => location.pathname.startsWith(feedPath);
// Source CSS hides chrome only on the feed. The page changes path in script, so each DOM change checks again.
const markFeed = () => root.toggleAttribute('data-bum-a-reel-feed', isOnFeed());
new MutationObserver(markFeed).observe(root, { childList: true, subtree: true });
markFeed();
const videos = () => [...document.querySelectorAll('video')];
const isOnScreen = (element) => {
    const rect = element.getBoundingClientRect();
    return rect.height > 0 && Math.abs(rect.top) < rect.height / 2;
};
const currentVideo = () => videos().find(isOnScreen);
// Found from any reel, because a feed left between two reels has no current one.
const feedScroller = () => {
    let node = document.querySelector('video');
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

const nearestReel = (scroller) => Math.round(scroller.scrollTop / scroller.clientHeight);
const scrollStep = (direction) => {
    const scroller = feedScroller();
    if (!scroller) return;
    scroller.scrollTo({ top: (nearestReel(scroller) + direction) * scroller.clientHeight, behavior: 'smooth' });
};

// Instagram places reels at pixel offsets and keeps the old scroll offset when the panel
// resizes, which leaves the feed between two reels. The shown reel is scrolled back into place.
let shown = { scroller: null, reel: 0 };
document.addEventListener('scroll', (event) => {
    if (event.target === feedScroller()) shown = { scroller: event.target, reel: nearestReel(event.target) };
}, true);
window.addEventListener('resize', () => {
    if (shown.scroller?.isConnected) shown.scroller.scrollTop = shown.reel * shown.scroller.clientHeight;
});

const setMuted = (value) => {
    muted = value;
    for (const video of videos()) video.muted = value;
};

// Lists such as a comments sheet scroll natively. The feed is the scroller holding the reels.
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
document.addEventListener('wheel', (event) => {
    if (!isOnFeed() || inOtherScroller(event.target)) return;
    event.preventDefault();
    clearTimeout(wheelUnlock);
    wheelUnlock = setTimeout(beginWheelGesture, 200);
    if (wheelLocked) return;
    wheelTravel += event.deltaY;
    if (Math.abs(wheelTravel) < 30) return;
    wheelLocked = true;
    window.bumAReel.step(Math.sign(wheelTravel));
}, { capture: true, passive: false });

window.bumAReel = {
    isOnFeed,
    // A source whose feed only moves on swipe gestures replaces this.
    step: scrollStep,
    next: () => window.bumAReel.step(1),
    previous: () => window.bumAReel.step(-1),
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
    isMuted: () => muted,
    beginWheelGesture,
    // Only the app sets the bindings. Nothing the page sends reaches them.
    setKeys: (next) => { feedKeys = next; },
};

const heldModifiers = (event) => [
    event.ctrlKey && 'control', event.altKey && 'option', event.shiftKey && 'shift', event.metaKey && 'command',
].filter(Boolean);
// Option rewrites the typed character (⌥J types ∆), so the physical key names it as well.
const keyNames = (event) => {
    const names = [event.key === ' ' ? 'space' : event.key.toLowerCase()];
    const physical = /^(?:Key|Digit)(.)$/.exec(event.code);
    if (event.altKey && physical) names.push(physical[1].toLowerCase());
    return names;
};
const matches = (chord, names, held) =>
    names.includes(chord.key) && chord.modifiers.length === held.length && chord.modifiers.every((name) => held.includes(name));

// Captured before the page sees the key. Typing into the login form passes through untouched.
document.addEventListener('keydown', (event) => {
    if (!isOnFeed()) return;
    const target = event.target;
    if (target.isContentEditable || target.closest?.('input, textarea, select')) return;
    const names = keyNames(event);
    const held = heldModifiers(event);
    const action = Object.keys(feedKeys).find((name) => feedKeys[name].some((chord) => matches(chord, names, held)));
    if (!action) return;
    event.preventDefault();
    event.stopPropagation();
    window.bumAReel[action]();
}, true);
