// Shared prototype pollution guard — used by parse.ets and utils_merge.ets
// Replaces duplicated PROTO_KEYS lists and O(n) hasOwnKey implementations.

export const PROTO_KEYS: string[] = [
  'constructor', 'hasOwnProperty', 'isPrototypeOf', 'propertyIsEnumerable',
  'toString', 'valueOf', 'toLocaleString', '__proto__', '__defineGetter__',
  '__defineSetter__', '__lookupGetter__', '__lookupSetter__'
];

export const isProtoKey = (key: string): boolean => {
  for (let i = 0; i < PROTO_KEYS.length; i++) {
    if (PROTO_KEYS[i] === key) {
      return true;
    }
  }
  return false;
};

// Check if an object owns a key.
// ArkTS API 9 forbids Object.prototype.hasOwnProperty (and Function.call/apply)
// and the `in` operator (arkts-no-in). Object.keys(obj).indexOf(key) is legal
// but O(n) plus an allocation; merge/parse call this per key, so large inputs
// became O(n²). Object.getOwnPropertyDescriptor is O(1), own-properties only,
// and does not use hasOwnProperty or `in`.
export const hasOwnKey = (obj: Object, key: string): boolean => {
  return Object.getOwnPropertyDescriptor(obj, key) !== undefined;
};
