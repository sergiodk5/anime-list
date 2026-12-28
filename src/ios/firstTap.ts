const CONTROL_SELECTOR = ".anime-list-controls :is(button, input)";
const MAX_TAP_MOVEMENT_PX = 10;

/** iOS spends the first tap on the card's hover effect, so controls act on touchend instead. */
export function installFirstTap(root: Document): void {
    let start: { x: number; y: number } | null = null;

    root.addEventListener(
        "touchstart",
        ({ touches }) => {
            start = touches.length === 1 ? { x: touches[0]!.clientX, y: touches[0]!.clientY } : null;
        },
        { capture: true, passive: true },
    );

    root.addEventListener(
        "touchend",
        (event) => {
            const control = (event.target as Element).closest<HTMLElement>(CONTROL_SELECTOR);
            const end = event.changedTouches[0];
            if (!control || !start || !end) return;
            if (Math.hypot(end.clientX - start.x, end.clientY - start.y) > MAX_TAP_MOVEMENT_PX) return;

            event.preventDefault();
            if (control instanceof HTMLInputElement) control.focus();
            else control.click();
        },
        { capture: true, passive: false },
    );
}
