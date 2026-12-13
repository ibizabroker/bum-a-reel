(() => {
    // TikTok's mobile feed is a vertical Swiper with no keyboard or wheel control. Its instance hangs off the element.
    const scrollStep = window.bumAReel.step;
    window.bumAReel.step = (direction) => {
        const swiper = document.querySelector('[data-e2e="video-card"] .swiper-vertical')?.swiper;
        if (!swiper) return scrollStep(direction);
        direction > 0 ? swiper.slideNext() : swiper.slidePrev();
    };
})();
