(() => {
    const MIN_COVERAGE = 0.5;
    const SUSPICIOUS_Z_INDEX = 1000;
    const MAX_STACKED_TRAPS = 5;
    const SWEEP_INTERVAL_MS = 500;
    const CONTENT_SELECTOR = "video, iframe, img, canvas, svg, button, input, select, textarea";

    const report = (kind, url) => {
        window.webkit?.messageHandlers?.shield?.postMessage({ kind, url: String(url ?? "") });
    };

    const fakeWindow = () => ({
        closed: false,
        opener: null,
        location: { href: "about:blank", assign() {}, replace() {} },
        document: { write() {}, open() {}, close() {} },
        focus() {},
        blur() {},
        postMessage() {},
        close() {
            this.closed = true;
        },
    });

    window.open = (url) => {
        report("popup", url);
        return fakeWindow();
    };

    const coversFrame = (element) => {
        const { width, height } = element.getBoundingClientRect();
        return width * height >= window.innerWidth * window.innerHeight * MIN_COVERAGE;
    };

    const isInvisible = (style) =>
        Number(style.opacity) < 0.05 ||
        (style.backgroundImage === "none" && /^(transparent|rgba\(.*, 0\))$/.test(style.backgroundColor));

    const isClickTrap = (element) => {
        if (element === document.body || element === document.documentElement) return false;
        if (element.matches(CONTENT_SELECTOR) || element.querySelector(CONTENT_SELECTOR)) return false;
        if (element.textContent.trim()) return false;

        const style = getComputedStyle(element);
        if (!["fixed", "absolute"].includes(style.position)) return false;
        if (!isInvisible(style) || !coversFrame(element)) return false;

        const leavesPage = element.tagName === "A" && element.hostname !== location.hostname;
        return leavesPage || Number(style.zIndex) >= SUSPICIOUS_Z_INDEX;
    };

    const disarmAt = (x, y) => {
        for (let i = 0; i < MAX_STACKED_TRAPS; i++) {
            const element = document.elementFromPoint(x, y);
            if (!element || !isClickTrap(element)) return;
            element.style.setProperty("pointer-events", "none", "important");
            report("overlay", location.href);
        }
    };

    document.addEventListener(
        "touchstart",
        ({ touches }) => disarmAt(touches[0].clientX, touches[0].clientY),
        { capture: true, passive: true },
    );
    setInterval(() => disarmAt(window.innerWidth / 2, window.innerHeight / 2), SWEEP_INTERVAL_MS);
})();
