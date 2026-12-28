import { StorageAdapter } from "@/commons/adapters/StorageAdapter";
import { createChromeBridge, type NativeRequest } from "@/ios/chromeBridge";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

describe("chromeBridge", () => {
    const originalChrome = globalThis.chrome;
    const onMessage = vi.fn();
    let stored: Record<string, string>;
    let failure: Error | null;

    async function native(request: NativeRequest): Promise<Record<string, string> | null> {
        if (failure) throw failure;
        switch (request.operation) {
            case "get":
                return Object.fromEntries(Object.entries(stored).filter(([key]) => request.keys.includes(key)));
            case "set":
                Object.assign(stored, request.items);
                return null;
            case "remove":
                request.keys.forEach((key) => delete stored[key]);
                return null;
            case "clear":
                stored = {};
                return null;
        }
    }

    beforeEach(() => {
        stored = {};
        failure = null;
        globalThis.chrome = createChromeBridge(native, onMessage) as any;
    });

    afterEach(() => {
        globalThis.chrome = originalChrome;
    });

    it("lets StorageAdapter write, read and remove values", async () => {
        const progress = { naruto: { currentEpisode: 5, posterUrl: null } };
        await StorageAdapter.set("episodeProgress", progress);
        await StorageAdapter.set("hiddenAnime", ["bleach"]);

        expect(await StorageAdapter.get("episodeProgress")).toEqual(progress);
        expect(await StorageAdapter.getMultiple(["episodeProgress", "hiddenAnime"])).toEqual({
            episodeProgress: progress,
            hiddenAnime: ["bleach"],
        });

        await StorageAdapter.remove("episodeProgress");
        expect(await StorageAdapter.get("episodeProgress")).toBeNull();
        await StorageAdapter.clear();
        expect(stored).toEqual({});
    });

    it("rejects when native storage fails and recovers afterwards", async () => {
        failure = new Error("disk full");
        await expect(StorageAdapter.set("hiddenAnime", [])).rejects.toEqual({ message: "disk full" });

        failure = null;
        await expect(StorageAdapter.set("hiddenAnime", [])).resolves.toBeUndefined();
    });

    it("hands runtime messages to the listener", async () => {
        await chrome.runtime.sendMessage({ type: "ANIME_METADATA_REFRESH" });
        expect(onMessage).toHaveBeenCalledWith({ type: "ANIME_METADATA_REFRESH" });
    });
});
