// Map-based side channel — replaces WeakMap-based side-channel npm package
// ArkTS does not support WeakMap (R14). Map<Object, Object> is used instead.
// Keys are compared by reference (same semantics as WeakMap).
// Trade-off: strong references — acceptable for short-lived query parse/stringify.
//
// ⚠️ Memory note: utils_merge.ets creates a module-level singleton `overflowChannel`
// that persists for the lifetime of the module. All overflow objects are permanently
// retained via strong Map references. In long-running server processes that parse
// millions of query strings with arrayLimit overflow, this can cause unbounded memory
// growth. Short-lived or bounded-usage scenarios are unaffected.
// No public cleanup API is provided (matches the original qs side-channel behavior).

export class SideChannel {
  private store: Map<Object, Object>;

  constructor() {
    this.store = new Map<Object, Object>();
  }

  set(key: Object, value: Object): void {
    this.store.set(key, value);
  }

  get(key: Object): Object | undefined {
    return this.store.get(key);
  }

  has(key: Object): boolean {
    return this.store.has(key);
  }
}

export const createSideChannel: () => SideChannel = (): SideChannel => {
  return new SideChannel();
};
