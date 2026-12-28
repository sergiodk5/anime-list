import { StorageAdapter } from "@/commons/adapters/StorageAdapter";
import { StorageKeys } from "@/commons/models";

export const BACKUP_FORMAT = "anime-list-backup";
export const BACKUP_VERSION = 1;

export interface Backup {
    format: typeof BACKUP_FORMAT;
    version: number;
    exportedAt: string;
    data: Partial<Record<StorageKeys, unknown>>;
}

export async function createBackup(now: Date = new Date()): Promise<Backup> {
    const data = await StorageAdapter.getMultiple(Object.values(StorageKeys));
    return { format: BACKUP_FORMAT, version: BACKUP_VERSION, exportedAt: now.toISOString(), data };
}

export function backupFileName(backup: Backup): string {
    return `anime-list-${backup.exportedAt.slice(0, 10)}.json`;
}
