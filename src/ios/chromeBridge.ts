type StoredValues = Record<string, string>;

export type NativeRequest =
    | { operation: "get"; keys: string[] }
    | { operation: "set"; items: StoredValues }
    | { operation: "remove"; keys: string[] }
    | { operation: "clear" };

export type PostToNative = (request: NativeRequest) => Promise<StoredValues | null>;

type Callback<T = void> = (result: T) => void;

const toKeys = (keys: string | string[]): string[] => (Array.isArray(keys) ? keys : [keys]);

const mapValues = <From, To>(source: Record<string, From>, map: (value: From) => To): Record<string, To> =>
    Object.fromEntries(Object.entries(source).map(([key, value]) => [key, map(value)]));

export function createChromeBridge(post: PostToNative, onMessage: (message: { type?: string }) => void) {
    const runtime = {
        lastError: null as { message: string } | null,
        sendMessage: async (message: { type?: string }) => onMessage(message),
    };

    function finish<T>(callback: Callback<T> | undefined, result: T, error?: unknown): void {
        runtime.lastError = error ? { message: error instanceof Error ? error.message : String(error) } : null;
        try {
            callback?.(result);
        } finally {
            runtime.lastError = null;
        }
    }

    function send<T>(request: NativeRequest, callback: Callback<T> | undefined, read: (reply: StoredValues) => T) {
        post(request).then(
            (reply) => finish(callback, read(reply ?? {})),
            (error) => finish(callback, read({}), error ?? "Storage failed"),
        );
    }

    const local = {
        get: (keys: string | string[], callback: Callback<Record<string, unknown>>) =>
            send({ operation: "get", keys: toKeys(keys) }, callback, (reply) =>
                mapValues(reply, (value): unknown => JSON.parse(value)),
            ),
        set: (items: Record<string, unknown>, callback?: Callback) =>
            send({ operation: "set", items: mapValues(items, (value) => JSON.stringify(value)) }, callback, () => {}),
        remove: (keys: string | string[], callback?: Callback) =>
            send({ operation: "remove", keys: toKeys(keys) }, callback, () => {}),
        clear: (callback?: Callback) => send({ operation: "clear" }, callback, () => {}),
    };

    return { storage: { local }, runtime };
}
