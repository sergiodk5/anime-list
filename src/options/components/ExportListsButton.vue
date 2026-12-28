<template>
    <button
        data-testid="export-lists-button"
        class="flex w-full items-center gap-2 rounded-lg px-3 py-2 text-sm text-white/60 transition-colors duration-200 hover:text-white/90 disabled:cursor-not-allowed disabled:opacity-40"
        :disabled="isExporting"
        @click="exportLists"
    >
        <span class="text-base">📤</span>
        <span class="drop-shadow-xs">Export lists</span>
    </button>
</template>

<script setup lang="ts">
import { backupFileName, createBackup } from "@/commons/services/BackupService";
import { ref } from "vue";
import { toast } from "vue3-toastify";

const isExporting = ref(false);

function download(fileName: string, content: string): void {
    const url = URL.createObjectURL(new Blob([content], { type: "application/json" }));
    const link = document.createElement("a");
    link.href = url;
    link.download = fileName;
    link.click();
    setTimeout(() => URL.revokeObjectURL(url));
}

async function exportLists(): Promise<void> {
    isExporting.value = true;
    try {
        const backup = await createBackup();
        const fileName = backupFileName(backup);
        download(fileName, JSON.stringify(backup));
        toast.success(`Saved ${fileName}`);
    } catch {
        toast.error("Could not export your lists");
    } finally {
        isExporting.value = false;
    }
}
</script>
