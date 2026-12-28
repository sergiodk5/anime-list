import { init } from "@/content";
import { anichiAdapter } from "@/content/adapters";
import { expect, it, vi } from "vitest";

vi.mock("@/commons/services", () => ({ AnimeService: vi.fn() }));

it("opts anichi out of in-place navigation so every page is initialized", async () => {
    document.documentElement.removeAttribute("data-no-instant");

    await init();

    expect(anichiAdapter.matches(new URL(window.location.href))).toBe(true);
    expect(document.documentElement.hasAttribute("data-no-instant")).toBe(true);
});
