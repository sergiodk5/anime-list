import { fileURLToPath, URL } from "node:url";
import { defineConfig } from "vite";

export default defineConfig({
    publicDir: false,
    resolve: {
        alias: {
            "@": fileURLToPath(new URL("./src", import.meta.url)),
        },
    },
    build: {
        outDir: "ios/AnimePlayer/Generated",
        emptyOutDir: true,
        minify: false,
        lib: {
            entry: fileURLToPath(new URL("./src/ios/index.ts", import.meta.url)),
            formats: ["iife"],
            name: "AnimeListContent",
            fileName: () => "content.js",
        },
    },
});
