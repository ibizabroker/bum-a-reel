(() => {
    // The mobile Shorts carousel moves by transforms. Its hidden accessibility buttons, Previous then Next, step it.
    window.bumAReel.step = (direction) => {
        document.querySelectorAll('.ytShortsCarouselShortsA11yNavButton')[direction > 0 ? 1 : 0]?.click();
    };

    const player = () => document.querySelector('#movie_player');

    // The player mutes every new Short after it starts. Going through the player's own API keeps the choice.
    document.addEventListener('volumechange', (event) => {
        const muted = window.bumAReel.isMuted();
        if (event.target.muted === muted) return;
        muted ? player()?.mute() : player()?.unMute();
    }, true);

    // The player keeps the video at its old size and offset when the panel resizes, until the next Short.
    window.addEventListener('resize', () => requestAnimationFrame(() => player()?.setSize?.()));
})();
