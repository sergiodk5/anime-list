import { StorageAdapter } from "@/commons/adapters/StorageAdapter";
import ExportListsButton from "@/options/components/ExportListsButton.vue";
import { flushPromises, mount } from "@vue/test-utils";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { toast } from "vue3-toastify";

vi.mock("vue3-toastify", () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

const episodeProgress = { "naruto-abc": { animeId: "naruto-abc", currentEpisode: 5 } };

describe("ExportListsButton", () => {
    let savedFile: Blob | null;
    let savedName: string;

    beforeEach(() => {
        savedFile = null;
        savedName = "";
        URL.createObjectURL = vi.fn((file: Blob) => {
            savedFile = file;
            return "blob:lists";
        }) as typeof URL.createObjectURL;
        URL.revokeObjectURL = vi.fn();
        vi.spyOn(HTMLAnchorElement.prototype, "click").mockImplementation(function (this: HTMLAnchorElement) {
            savedName = this.download;
        });
        vi.useFakeTimers({ now: new Date("2026-12-28T10:00:00Z"), toFake: ["Date"] });
    });

    afterEach(() => vi.useRealTimers());

    async function clickExport(): Promise<void> {
        await mount(ExportListsButton).trigger("click");
        await flushPromises();
    }

    it("saves every stored list to a dated file", async () => {
        vi.spyOn(StorageAdapter, "getMultiple").mockImplementation(async (keys) =>
            keys.includes("episodeProgress") ? { episodeProgress } : {},
        );

        await clickExport();

        expect(savedName).toBe("anime-list-2026-12-28.json");
        expect(JSON.parse(await savedFile!.text())).toEqual({
            format: "anime-list-backup",
            version: 1,
            exportedAt: "2026-12-28T10:00:00.000Z",
            data: { episodeProgress },
        });
    });

    it("reports a failure and saves nothing", async () => {
        vi.spyOn(StorageAdapter, "getMultiple").mockRejectedValue(new Error("unavailable"));

        await clickExport();

        expect(savedFile).toBeNull();
        expect(toast.error).toHaveBeenCalled();
    });
});
