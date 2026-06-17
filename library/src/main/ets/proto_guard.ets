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

// Check if an object owns a key — uses Object.keys().indexOf() to avoid
// Object.prototype.hasOwnProperty.call() (forbidden in ArkTS R9).
// Note: ArkTS also forbids the `in` operator (arkts-no-in), so indexOf is used.
export const hasOwnKey = (obj: Object, key: string): boolean => {
  return Object.keys(obj).indexOf(key) !== -1;
};
