import { installFirstTap } from "@/ios/firstTap";
import { beforeAll, beforeEach, describe, expect, it, vi } from "vitest";

function touch(type: "touchstart" | "touchend", target: Element, y: number): Event {
    const point = { clientX: 0, clientY: y };
    const event = Object.assign(new Event(type, { bubbles: true, cancelable: true }), {
        touches: type === "touchstart" ? [point] : [],
        changedTouches: [point],
    });
    target.dispatchEvent(event);
    return event;
}

describe("installFirstTap", () => {
    const onClick = vi.fn();
    let button: HTMLButtonElement;

    beforeAll(() => installFirstTap(document));

    beforeEach(() => {
        document.body.innerHTML = `<button id="site"></button><div class="anime-list-controls"><button></button><input></div>`;
        button = document.querySelector(".anime-list-controls button")!;
        document.querySelectorAll("button").forEach((element) => element.addEventListener("click", onClick));
    });

    it("clicks our button once on the first tap", () => {
        touch("touchstart", button, 0);
        const end = touch("touchend", button, 2);
        expect(onClick).toHaveBeenCalledOnce();
        expect(end.defaultPrevented).toBe(true);
    });

    it("focuses the episode input", () => {
        const input = document.querySelector("input")!;
        touch("touchstart", input, 0);
        touch("touchend", input, 0);
        expect(document.activeElement).toBe(input);
    });

    it("ignores scrolling and the site's own buttons", () => {
        touch("touchstart", button, 0);
        touch("touchend", button, 80);
        const siteButton = document.querySelector("#site")!;
        touch("touchstart", siteButton, 0);
        expect(touch("touchend", siteButton, 0).defaultPrevented).toBe(false);
        expect(onClick).not.toHaveBeenCalled();
    });
});
