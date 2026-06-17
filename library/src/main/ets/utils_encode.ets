// Encoding/decoding utilities for qs-arkts
// Port of qs v6.15.2 lib/utils.js — encode/decode/maybeMap/isRegExp/isBuffer

import { RFC1738 } from './formats';

// Pre-computed lookup table of 256 percent-encoded hex values (%00 through %FF)
const buildHexTable = (): string[] => {
  const table: string[] = new Array<string>(256);
  for (let i = 0; i < 256; i++) {
    const hex: string = ((i < 16 ? '0' : '') + i.toString(16)).toUpperCase();
    table[i] = '%' + hex;
  }
  return table;
};

export const hexTable: string[] = buildHexTable();

// Check if a value is a RegExp
export const isRegExp: (obj: Object) => boolean = (obj: Object): boolean => {
  return obj instanceof RegExp;
};

// Check if a value is a Buffer-like object.
// ArkTS has no Buffer — always returns false. Stub preserved for API compatibility.
export const isBuffer: (obj: Object) => boolean = (_obj: Object): boolean => {
  return false;
};

// If val is an array, map fn over each element. Otherwise apply fn directly.
export const maybeMap: <T, U>(val: T | T[], fn: (v: T) => U) => U | U[] =
  <T, U>(val: T | T[], fn: (v: T) => U): U | U[] => {
    if (Array.isArray(val)) {
      const arr: T[] = val as T[];
      const mapped: U[] = [];
      for (let i = 0; i < arr.length; i++) {
        mapped[i] = fn(arr[i]);
      }
      return mapped;
    }
    return fn(val as T);
  };

// Manual implementation of browser escape() for ISO-8859-1 path
// escape() keeps alphanumeric and @*-_+./ as-is, encodes everything else
const isoEscape = (str: string): string => {
  let result: string = '';
  for (let i = 0; i < str.length; i++) {
    const c: string = str.charAt(i);
    const code: number = str.charCodeAt(i);
    // Alphanumeric and safe chars: @ * - _ + . /
    if (
      (code >= 0x30 && code <= 0x39) || // 0-9
      (code >= 0x41 && code <= 0x5A) || // A-Z
      (code >= 0x61 && code <= 0x7A) || // a-z
      code === 0x40 || code === 0x2A || // @ *
      code === 0x2D || code === 0x5F || // - _
      code === 0x2B || code === 0x2E || // + .
      code === 0x2F // /
    ) {
      result += c;
    } else if (code < 256) {
      result += hexTable[code];
    } else {
      // Unicode character: %uXXXX format
      const hex: string = code.toString(16).toUpperCase();
      const padding: string = '0000'.slice(hex.length);
      result += '%u' + padding + hex;
    }
  }
  return result;
};

// Percent-encode a string per RFC 3986
// Handles multi-byte UTF-8, surrogate pairs, and ISO-8859-1 fallback
export const encode: (
  str: string,
  defaultEncoder: (str: string, defaultEncoder: Object, charset: string, kind: string, format?: string) => string,
  charset: string,
  kind: string,
  format?: string
) => string = (
  str: string,
  defaultEncoder: (str: string, defaultEncoder: Object, charset: string, kind: string, format?: string) => string,
  charset: string,
  kind: string,
  format?: string
): string => {
  if (str.length === 0) {
    return str;
  }

  let value: string = str;
  if (typeof str !== 'string') {
    value = String(str);
  }

  if (charset === 'iso-8859-1') {
    const escaped: string = isoEscape(value);
    // Convert %uXXXX (Unicode escapes) to &#DEC; percent-encoded
    return escaped.replace(/%u[0-9a-f]{4}/gi, (match: string): string => {
      const hexStr: string = match.slice(2);
      const codePoint: number = parseInt(hexStr, 16);
      return '%26%23' + codePoint.toString() + '%3B';
    });
  }

  // UTF-8 encoding with chunked processing (limit = 1024 to avoid stack issues)
  const CHUNK_LIMIT: number = 1024;
  let out: string = '';

  for (let j = 0; j < value.length; j += CHUNK_LIMIT) {
    let segment: string = value.length >= CHUNK_LIMIT ? value.slice(j, j + CHUNK_LIMIT) : value;

    // Surrogate pair safety: don't split in the middle of a pair
    if (j + CHUNK_LIMIT < value.length) {
      const lastCode: number = segment.charCodeAt(segment.length - 1);
      if (lastCode >= 0xD800 && lastCode <= 0xDBFF) {
        segment = segment.slice(0, -1);
        j -= 1;
      }
    }

    const arr: string[] = [];

    for (let i = 0; i < segment.length; i++) {
      let c: number = segment.charCodeAt(i);

      // Unreserved characters (RFC 3986): - . _ ~ 0-9 A-Z a-z
      if (
        c === 0x2D || // -
        c === 0x2E || // .
        c === 0x5F || // _
        c === 0x7E || // ~
        (c >= 0x30 && c <= 0x39) || // 0-9
        (c >= 0x41 && c <= 0x5A) || // A-Z
        (c >= 0x61 && c <= 0x7A) || // a-z
        (format === RFC1738 && (c === 0x28 || c === 0x29)) // ( ) for RFC 1738
      ) {
        arr.push(segment.charAt(i));
        continue;
      }

      if (c < 0x80) {
        arr.push(hexTable[c]);
        continue;
      }

      if (c < 0x800) {
        arr.push(hexTable[0xC0 | (c >> 6)] +
          hexTable[0x80 | (c & 0x3F)]);
        continue;
      }

      if (c < 0xD800 || c >= 0xE000) {
        arr.push(hexTable[0xE0 | (c >> 12)] +
          hexTable[0x80 | ((c >> 6) & 0x3F)] +
          hexTable[0x80 | (c & 0x3F)]);
        continue;
      }

      // Surrogate pair
      i += 1;
      c = 0x10000 + (((c & 0x3FF) << 10) | (segment.charCodeAt(i) & 0x3FF));

      arr.push(hexTable[0xF0 | (c >> 18)] +
        hexTable[0x80 | ((c >> 12) & 0x3F)] +
        hexTable[0x80 | ((c >> 6) & 0x3F)] +
        hexTable[0x80 | (c & 0x3F)]);
    }

    out += arr.join('');
  }

  return out;
};

// Percent-decode a string
// Handles + → space, ISO-8859-1 via manual unescape, UTF-8 via decodeURIComponent
export const decode: (
  str: string,
  defaultDecoder: Object,
  charset: string,
  kind?: string
) => string = (
  str: string,
  defaultDecoder: Object,
  charset: string,
  kind?: string
): string => {
  const strWithoutPlus: string = str.replace(/\+/g, ' ');

  if (charset === 'iso-8859-1') {
    // Manual unescape: replace %XX with the corresponding character
    return strWithoutPlus.replace(/%[0-9a-f]{2}/gi, (match: string): string => {
      const hexStr: string = match.slice(1);
      const code: number = parseInt(hexStr, 16);
      return String.fromCharCode(code);
    });
  }

  // UTF-8
  try {
    return decodeURIComponent(strWithoutPlus);
  } catch (e) {
    return strWithoutPlus;
  }
};
