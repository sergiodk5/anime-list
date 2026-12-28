import { AnimeMetadataService, METADATA_REFRESH_MESSAGE } from "@/commons/services/AnimeMetadataService";
import { createChromeBridge, type NativeRequest } from "./chromeBridge";
import { installFirstTap } from "./firstTap";
import touchStyles from "./touch.css?inline";

let refreshInFlight: Promise<unknown> | null = null;

function refreshMetadata(): void {
    refreshInFlight ??= new AnimeMetadataService()
        .refreshDue()
        .catch((error) => console.error("[iOS] Metadata refresh failed:", error))
        .finally(() => {
            refreshInFlight = null;
        });
}

const scope = globalThis as any;
scope.chrome = createChromeBridge(
    (request: NativeRequest) => scope.webkit.messageHandlers.storage.postMessage(request),
    (message) => {
        if (message.type === METADATA_REFRESH_MESSAGE) refreshMetadata();
    },
);

const SITE_IN_PLACE_NAVIGATION_OPT_OUT = "data-no-instant";
document.documentElement.setAttribute(SITE_IN_PLACE_NAVIGATION_OPT_OUT, "");
installFirstTap(document);

const style = document.createElement("style");
style.textContent = touchStyles;
document.head.appendChild(style);

refreshMetadata();
