// Query string parser for qs-arkts
// Port of qs v6.15.2 lib/parse.js
// Splits key=value pairs, handles nested keys (a[b][c]), arrays (a[]),
// comma-separated values, charset detection, and depth limits.

import { DecoderFn, ParseOptions, ParseResult } from './types';
import { decode as utilsDecode, maybeMap, isRegExp } from './utils_encode';
import { merge, compact, combine, isOverflow, markOverflow, arrayToObject } from './utils_merge';
import { isProtoKey, hasOwnKey } from './proto_guard';

// Default options
const defaults: ParseOptions = {
  allowDots: false,
  allowEmptyArrays: false,
  allowPrototypes: false,
  allowSparse: false,
  arrayLimit: 20,
  charset: 'utf-8',
  charsetSentinel: false,
  comma: false,
  decodeDotInKeys: false,
  decoder: utilsDecode,
  delimiter: '&',
  depth: 5,
  duplicates: 'combine',
  ignoreQueryPrefix: false,
  interpretNumericEntities: false,
  parameterLimit: 1000,
  parseArrays: true,
  plainObjects: false,
  strictDepth: false,
  strictMerge: true,
  strictNullHandling: false,
  throwOnLimitExceeded: false
};

// Replace &#DDD; numeric entities with the corresponding character
const interpretNumericEntities = (str: string): string => {
  return str.replace(/&#(\d+);/g, (_match: string, numberStr: string): string => {
    return String.fromCharCode(parseInt(numberStr, 10));
  });
};

// Handle comma-separated values and array limit enforcement
const parseArrayValue = (val: Object, options: ParseOptions, currentArrayLength: number): Object => {
  if (val !== null && val !== undefined && typeof val === 'string' &&
      options.comma && (val as string).indexOf(',') > -1) {
    return (val as string).split(',');
  }

  if (options.throwOnLimitExceeded && currentArrayLength >= options.arrayLimit!) {
    throw new RangeError('Array limit exceeded. Only ' + options.arrayLimit +
      ' element' + (options.arrayLimit === 1 ? '' : 's') + ' allowed in an array.');
  }

  return val;
};

// Sentinels for charset detection
const isoSentinel: string = 'utf8=%26%2310003%3B';
const charsetSentinel: string = 'utf8=%E2%9C%93';

// Parse a query string into a flat key-value object (first pass)
const parseValues = (str: string, options: ParseOptions): Record<string, Object> => {
  const obj: Record<string, Object> = {};

  let cleanStr: string = options.ignoreQueryPrefix ? str.replace(/^\?/, '') : str;
  cleanStr = cleanStr.replace(/%5B/gi, '[').replace(/%5D/gi, ']');

  const limit: number | undefined = options.parameterLimit === Number.MAX_SAFE_INTEGER
    ? undefined : options.parameterLimit;

  const delimiter: string = options.delimiter!;
  const parts: string[] = cleanStr.split(
    delimiter,
    options.throwOnLimitExceeded && typeof limit !== 'undefined' ? limit + 1 : limit
  );

  if (options.throwOnLimitExceeded && typeof limit !== 'undefined' && parts.length > limit) {
    throw new RangeError('Parameter limit exceeded. Only ' + limit +
      ' parameter' + (limit === 1 ? '' : 's') + ' allowed.');
  }

  let skipIndex: number = -1;
  let charset: string = options.charset!;

  if (options.charsetSentinel) {
    for (let i = 0; i < parts.length; i++) {
      if (parts[i].indexOf('utf8=') === 0) {
        if (parts[i] === charsetSentinel) {
          charset = 'utf-8';
        } else if (parts[i] === isoSentinel) {
          charset = 'iso-8859-1';
        }
        skipIndex = i;
        i = parts.length; // break
      }
    }
  }

  for (let i = 0; i < parts.length; i++) {
    if (i === skipIndex) {
      continue;
    }
    const part: string = parts[i];

    const bracketEqualsPos: number = part.indexOf(']=');
    const pos: number = bracketEqualsPos === -1 ? part.indexOf('=') : bracketEqualsPos + 1;

    let key: string | null;
    let val: Object | null = '';

    if (pos === -1) {
      key = options.decoder!(part, utilsDecode, charset, 'key');
      val = options.strictNullHandling ? null : '';
    } else {
      key = options.decoder!(part.slice(0, pos), utilsDecode, charset, 'key');

      if (key !== null) {
        const rawVal: string = part.slice(pos + 1);
        const existingLen: number = obj[key] !== undefined && Array.isArray(obj[key])
          ? (obj[key] as Object[]).length : 0;
        val = maybeMap(
          parseArrayValue(rawVal, options, existingLen),
          (encodedVal: Object): string => {
            return options.decoder!(encodedVal as string, utilsDecode, charset, 'value');
          }
        );
      }
    }

    if (val !== null && val !== undefined && options.interpretNumericEntities && charset === 'iso-8859-1') {
      val = interpretNumericEntities(String(val));
    }

    if (part.indexOf('[]=') > -1) {
      val = Array.isArray(val) ? [val] : val;
    }

    if (options.comma && Array.isArray(val) && (val as Object[]).length >= options.arrayLimit!) {
      if (options.throwOnLimitExceeded) {
        throw new RangeError('Array limit exceeded. Only ' + options.arrayLimit +
          ' element' + (options.arrayLimit === 1 ? '' : 's') + ' allowed in an array.');
      }
      val = combine([], val, options.arrayLimit!, options.plainObjects);
    }

    if (key !== null) {
      const existing: boolean = hasOwnKey(obj, key);
      const arrBracket: boolean = part.indexOf('[]=') > -1;
      if (existing && (options.duplicates === 'combine' || arrBracket)) {
        obj[key] = combine(
          Array.isArray(obj[key]) ? obj[key] as Object[] : [obj[key]],
          val as Object,
          options.arrayLimit!,
          options.plainObjects
        );
      } else if (!existing || options.duplicates === 'last') {
        obj[key] = val as Object;
      }
    }
  }

  return obj;
};

// Build nested object from a key chain and a leaf value
const parseObject = (
  chain: string[],
  val: Object,
  options: ParseOptions,
  valuesParsed: boolean
): Object => {
  let currentArrayLength: number = 0;
  if (chain.length > 0 && chain[chain.length - 1] === '[]') {
    const parentKey: string = chain.slice(0, -1).join('');
    const valRec: Record<string, Object> = val as Record<string, Object>;
    const parentVal: Object = valRec[parentKey];
    currentArrayLength = Array.isArray(parentVal) ? (parentVal as Object[]).length : 0;
  }

  let leaf: Object = valuesParsed ? val : parseArrayValue(val, options, currentArrayLength);

  for (let i = chain.length - 1; i >= 0; i--) {
    let obj: Object;
    const root: string = chain[i];

    if (root === '[]' && options.parseArrays) {
      if (isOverflow(leaf)) {
        obj = leaf;
      } else {
        obj = options.allowEmptyArrays && (leaf === '' || (options.strictNullHandling && leaf === null))
          ? []
          : combine([], leaf, options.arrayLimit!, options.plainObjects);
      }
    } else {
      obj = {} as Record<string, Object>;
      let cleanRoot: string = root.charAt(0) === '[' && root.charAt(root.length - 1) === ']'
        ? root.slice(1, -1) : root;
      const decodedRoot: string = options.decodeDotInKeys
        ? cleanRoot.replace(/%2E/g, '.') : cleanRoot;
      const index: number = parseInt(decodedRoot, 10);
      if (!isNaN(index) && root !== decodedRoot && String(index) === decodedRoot &&
          index >= 0 && options.parseArrays) {
        if (index < options.arrayLimit!) {
          const arr: Object[] = [];
          arr[index] = leaf;
          obj = arr;
        } else if (options.throwOnLimitExceeded) {
          throw new RangeError('Array limit exceeded. Only ' + options.arrayLimit +
            ' element' + (options.arrayLimit === 1 ? '' : 's') + ' allowed in an array.');
        } else {
          const rec: Record<string, Object> = {};
          rec[String(index)] = leaf;
          obj = rec;
          markOverflow(obj, index);
        }
      } else if (!options.parseArrays && decodedRoot === '') {
        // parseArrays disabled: empty bracket segment → { '0': leaf }
        const rec: Record<string, Object> = {};
        rec['0'] = leaf;
        obj = rec;
      } else if (!isProtoKey(decodedRoot)) {
        const rec: Record<string, Object> = {};
        rec[decodedRoot] = leaf;
        obj = rec;
      }
    }

    leaf = obj;
  }

  return leaf;
};

// Split a key like "a[b][c[]]" into segments: ['a', '[b]', '[c[]]']
const splitKeyIntoSegments = (originalKey: string, options: ParseOptions): string[] | undefined => {
  let key: string = options.allowDots ? originalKey.replace(/\.([^.[]+)/g, '[$1]') : originalKey;

  if (options.depth! <= 0) {
    if (!options.plainObjects && isProtoKey( key)) {
      if (!options.allowPrototypes) {
        return undefined;
      }
    }
    const result: string[] = [key];
    return result;
  }

  const segments: string[] = [];

  const first: number = key.indexOf('[');
  const parent: string = first >= 0 ? key.slice(0, first) : key;
  if (parent.length > 0) {
    if (!options.plainObjects && isProtoKey( parent)) {
      if (!options.allowPrototypes) {
        return undefined;
      }
    }
    segments.push(parent);
  }

  const n: number = key.length;
  let open: number = first;
  let collected: number = 0;

  while (open >= 0 && collected < options.depth!) {
    let level: number = 1;
    let idx: number = open + 1;
    let close: number = -1;

    while (idx < n && close < 0) {
      const cu: number = key.charCodeAt(idx);
      if (cu === 0x5B) {
        level += 1;
      } else if (cu === 0x5D) {
        level -= 1;
        if (level === 0) {
          close = idx;
        }
      }
      idx += 1;
    }

    if (close < 0) {
      segments.push('[' + key.slice(open) + ']');
      return segments;
    }

    const seg: string = key.slice(open, close + 1);
    const content: string = seg.slice(1, -1);
    if (!options.plainObjects && isProtoKey( content) && !options.allowPrototypes) {
      return undefined;
    }

    segments.push(seg);
    collected += 1;
    open = key.indexOf('[', close + 1);
  }

  if (open >= 0) {
    if (options.strictDepth === true) {
      throw new RangeError('Input depth exceeded depth option of ' + options.depth +
        ' and strictDepth is true');
    }
    // Depth limit reached: append remaining brackets as literal suffix to last segment
    const lastSeg: string = segments.pop()!;
    const lastContent: string = lastSeg.charAt(0) === '[' && lastSeg.charAt(lastSeg.length - 1) === ']'
      ? lastSeg.slice(1, -1)
      : lastSeg;
    segments.push(lastContent + key.slice(open));
  }

  return segments;
};

// Parse a single key into nested object structure
const parseKeys = (
  givenKey: string,
  val: Object,
  options: ParseOptions,
  valuesParsed: boolean
): Object | undefined => {
  if (givenKey.length === 0) {
    return undefined;
  }

  const keys: string[] | undefined = splitKeyIntoSegments(givenKey, options);

  if (keys === undefined) {
    return undefined;
  }

  return parseObject(keys, val, options, valuesParsed);
};

// Validate and normalize parse options
const normalizeParseOptions = (opts?: ParseOptions): ParseOptions => {
  if (opts === undefined || opts === null) {
    return defaults;
  }

  if (opts.allowEmptyArrays !== undefined && typeof opts.allowEmptyArrays !== 'boolean') {
    throw new TypeError('`allowEmptyArrays` option can only be `true` or `false`, when provided');
  }

  if (opts.decodeDotInKeys !== undefined && typeof opts.decodeDotInKeys !== 'boolean') {
    throw new TypeError('`decodeDotInKeys` option can only be `true` or `false`, when provided');
  }

  if (opts.decoder !== null && opts.decoder !== undefined && typeof opts.decoder !== 'function') {
    throw new TypeError('Decoder has to be a function.');
  }

  if (opts.charset !== undefined && opts.charset !== 'utf-8' && opts.charset !== 'iso-8859-1') {
    throw new TypeError('The charset option must be either utf-8, iso-8859-1, or undefined');
  }

  if (opts.throwOnLimitExceeded !== undefined && typeof opts.throwOnLimitExceeded !== 'boolean') {
    throw new TypeError('`throwOnLimitExceeded` option must be a boolean');
  }

  const charset: string = opts.charset !== undefined ? opts.charset : defaults.charset!;
  const duplicates: string = opts.duplicates !== undefined ? opts.duplicates : defaults.duplicates!;

  if (duplicates !== 'combine' && duplicates !== 'first' && duplicates !== 'last') {
    throw new TypeError('The duplicates option must be either combine, first, or last');
  }

  const allowDots: boolean = opts.allowDots !== undefined
    ? (opts.decodeDotInKeys === true ? true : !!opts.allowDots)
    : defaults.allowDots!;

  const result: ParseOptions = {
    allowDots: allowDots,
    allowEmptyArrays: typeof opts.allowEmptyArrays === 'boolean' ? !!opts.allowEmptyArrays : defaults.allowEmptyArrays,
    allowPrototypes: typeof opts.allowPrototypes === 'boolean' ? opts.allowPrototypes : defaults.allowPrototypes,
    allowSparse: typeof opts.allowSparse === 'boolean' ? opts.allowSparse : defaults.allowSparse,
    arrayLimit: typeof opts.arrayLimit === 'number' ? opts.arrayLimit : defaults.arrayLimit,
    charset: charset,
    charsetSentinel: typeof opts.charsetSentinel === 'boolean' ? opts.charsetSentinel : defaults.charsetSentinel,
    comma: typeof opts.comma === 'boolean' ? opts.comma : defaults.comma,
    decodeDotInKeys: typeof opts.decodeDotInKeys === 'boolean' ? opts.decodeDotInKeys : defaults.decodeDotInKeys,
    decoder: typeof opts.decoder === 'function' ? (opts.decoder as DecoderFn) : defaults.decoder!,
    delimiter: (typeof opts.delimiter === 'string' || (opts.delimiter !== undefined && isRegExp(opts.delimiter)))
      ? (opts.delimiter as string) : defaults.delimiter!,
    depth: (typeof opts.depth === 'number') ? opts.depth : defaults.depth,
    duplicates: duplicates,
    ignoreQueryPrefix: opts.ignoreQueryPrefix === true,
    interpretNumericEntities: typeof opts.interpretNumericEntities === 'boolean'
      ? opts.interpretNumericEntities : defaults.interpretNumericEntities,
    parameterLimit: typeof opts.parameterLimit === 'number' ? opts.parameterLimit : defaults.parameterLimit,
    parseArrays: opts.parseArrays !== false,
    plainObjects: typeof opts.plainObjects === 'boolean' ? opts.plainObjects : defaults.plainObjects,
    strictDepth: typeof opts.strictDepth === 'boolean' ? !!opts.strictDepth : defaults.strictDepth,
    strictMerge: typeof opts.strictMerge === 'boolean' ? !!opts.strictMerge : defaults.strictMerge,
    strictNullHandling: typeof opts.strictNullHandling === 'boolean' ? opts.strictNullHandling : defaults.strictNullHandling,
    throwOnLimitExceeded: typeof opts.throwOnLimitExceeded === 'boolean' ? opts.throwOnLimitExceeded : false
  };

  return result;
};

// Main export: parse a query string into a nested object
const parseFn = (str: string, opts?: ParseOptions): ParseResult => {
  const options: ParseOptions = normalizeParseOptions(opts);

  if (str === '' || str === null || str === undefined) {
    return {};
  }

  const tempObj: Record<string, Object> = typeof str === 'string'
    ? parseValues(str, options) : str as Record<string, Object>;
  let obj: Record<string, Object> = {};

  const keys: string[] = Object.keys(tempObj);
  for (let i = 0; i < keys.length; i++) {
    const key: string = keys[i];
    const newObj: Object | undefined = parseKeys(key, tempObj[key], options, typeof str === 'string');
    if (newObj !== undefined) {
      obj = merge(obj, newObj, options as Record<string, Object>) as Record<string, Object>;
    }
  }

  if (options.allowSparse === true) {
    return obj;
  }

  return compact(obj) as ParseResult;
};

export { parseFn as parse, normalizeParseOptions };
