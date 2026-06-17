// Query string stringifier for qs-arkts
// Port of qs v6.15.2 lib/stringify.js
// Converts nested objects back into query strings with configurable
// array formats, encoding, filtering, sorting, and charset handling.

import { StringifyOptions, EncoderFn, FilterFn, SortFn } from './types';
import { encode as utilsEncode, maybeMap, isBuffer } from './utils_encode';
import { DEFAULT_FORMAT, formatters } from './formats';
import { SideChannel, createSideChannel } from './side_channel';
import { hasOwnKey } from './proto_guard';

// Sentinel object for side-channel cycle detection
class SentinelMarker {}
const sentinel: SentinelMarker = new SentinelMarker();

// Array prefix generators for different array formats
type ArrayPrefixFn = (prefix: string, key: string) => string;

interface ArrayPrefixGenerators {
  brackets: (prefix: string) => string;
  comma: string;
  indices: ArrayPrefixFn;
  repeat: (prefix: string) => string;
}

const genBrackets: (prefix: string) => string = (prefix: string): string => {
  return prefix + '[]';
};
const genComma: string = 'comma';
const genIndices: ArrayPrefixFn = (prefix: string, key: string): string => {
  return prefix + '[' + key + ']';
};
const genRepeat: (prefix: string) => string = (prefix: string): string => {
  return prefix;
};

const arrayPrefixGenerators: Record<string, Object> = {} as Record<string, Object>;
arrayPrefixGenerators['brackets'] = genBrackets as Object;
arrayPrefixGenerators['comma'] = genComma as Object;
arrayPrefixGenerators['indices'] = genIndices as Object;
arrayPrefixGenerators['repeat'] = genRepeat as Object;

// Push a value or array of values into an array — replaces push.apply()
const pushToArray = (arr: string[], valueOrArray: string | string[]): void => {
  if (Array.isArray(valueOrArray)) {
    const va: string[] = valueOrArray as string[];
    for (let idx: number = 0; idx < va.length; idx++) {
      arr.push(va[idx]);
    }
  } else {
    arr.push(valueOrArray as string);
  }
};

// Default serialization options
const defaultSerializer: (date: Date) => string = (date: Date): string => {
  return date.toISOString();
};

const defaultFormat: string = DEFAULT_FORMAT;
const defaultFormatter: (value: string) => string = formatters[defaultFormat]!;

interface NormalizedStringifyOptions {
  addQueryPrefix: boolean;
  allowDots: boolean;
  allowEmptyArrays: boolean;
  arrayFormat: string;
  charset: string;
  charsetSentinel: boolean;
  commaRoundTrip: boolean;
  delimiter: string;
  encode: boolean;
  encodeDotInKeys: boolean;
  encoder: EncoderFn | null;
  encodeValuesOnly: boolean;
  filter: Object;
  format: string;
  formatter: (value: string) => string;
  serializeDate: (date: Date) => string;
  skipNulls: boolean;
  sort: SortFn | null;
  strictNullHandling: boolean;
}

const defaults: NormalizedStringifyOptions = {
  addQueryPrefix: false,
  allowDots: false,
  allowEmptyArrays: false,
  arrayFormat: 'indices',
  charset: 'utf-8',
  charsetSentinel: false,
  commaRoundTrip: false,
  delimiter: '&',
  encode: true,
  encodeDotInKeys: false,
  encoder: utilsEncode as EncoderFn,
  encodeValuesOnly: false,
  filter: new Object() as Object,
  format: defaultFormat,
  formatter: defaultFormatter,
  serializeDate: defaultSerializer,
  skipNulls: false,
  sort: null,
  strictNullHandling: false
};

// Check if value is a non-nullish primitive (string, number, boolean)
// ArkTS has no Symbol or BigInt
const isNonNullishPrimitive = (v: Object): boolean => {
  return typeof v === 'string'
    || typeof v === 'number'
    || typeof v === 'boolean';
};

// Value wrapper for comma-joined array entries
interface ValueWrapper {
  value: Object | undefined;
}

// Core recursive stringify function
const stringifyFn = (
  object: Object,
  prefix: string,
  generateArrayPrefix: Object,
  commaRoundTrip: boolean,
  allowEmptyArrays: boolean,
  strictNullHandling: boolean,
  skipNulls: boolean,
  encodeDotInKeys: boolean,
  encoder: EncoderFn | null,
  filter: Object,
  sort: SortFn | null,
  allowDots: boolean,
  serializeDate: (date: Date) => string,
  format: string,
  formatter: (value: string) => string,
  encodeValuesOnly: boolean,
  charset: string,
  sideChannel: SideChannel
): string[] => {
  let obj: Object = object;

  // Cycle detection via side-channel
  let tmpSc: SideChannel | undefined = sideChannel;
  let step: number = 0;
  let findFlag: boolean = false;
  while (tmpSc !== undefined && (tmpSc.get(sentinel) !== undefined) && !findFlag) {
    const pos: Object | undefined = tmpSc.get(object);
    step += 1;
    if (pos !== undefined) {
      if (pos === step) {
        throw new RangeError('Cyclic object value');
      } else {
        findFlag = true;
      }
    }
    const nextSc: Object | undefined = tmpSc.get(sentinel);
    if (nextSc === undefined) {
      step = 0;
    }
    tmpSc = nextSc as SideChannel | undefined;
  }

  if (typeof filter === 'function') {
    obj = (filter as FilterFn)(prefix, obj);
  } else if (obj instanceof Date) {
    obj = serializeDate(obj);
  } else if (generateArrayPrefix === 'comma' && Array.isArray(obj)) {
    obj = maybeMap(obj, (value: Object): Object => {
      if (value instanceof Date) {
        return serializeDate(value);
      }
      return value;
    });
  }

  if (obj === null) {
    if (strictNullHandling) {
      if (encoder !== null && !encodeValuesOnly) {
        return [formatter(encoder(prefix, utilsEncode as Object, charset, 'key', format))];
      }
      return [formatter(prefix)];
    }

    obj = '';
  }

  if (isNonNullishPrimitive(obj) || isBuffer(obj)) {
    if (encoder !== null) {
      const keyValue: string = encodeValuesOnly
        ? prefix
        : encoder(prefix, utilsEncode as Object, charset, 'key', format);
      return [formatter(keyValue) + '=' + formatter(encoder(String(obj), utilsEncode as Object, charset, 'value', format))];
    }
    return [formatter(prefix) + '=' + formatter(String(obj))];
  }

  const values: string[] = [];

  if (obj === undefined) {
    return values;
  }

  let objKeys: Object[];

  if (generateArrayPrefix === 'comma' && Array.isArray(obj)) {
    if (encodeValuesOnly && encoder !== null) {
      obj = maybeMap(obj, (v: Object): Object => {
        if (v === null || v === undefined) {
          return v;
        }
        return encoder!(String(v), utilsEncode as Object, charset, 'value', format);
      });
    }
    const objArr: Object[] = obj as Object[];
    if (objArr.length > 0) {
      const joined: string = (objArr as string[]).join(',');
      const wrapper: ValueWrapper = { value: joined !== '' ? joined : undefined };
      objKeys = [wrapper as Object];
    } else {
      const wrapper: ValueWrapper = { value: undefined };
      objKeys = [wrapper as Object];
    }
  } else if (Array.isArray(filter)) {
    objKeys = filter as Object[];
  } else {
    const keys: string[] = Object.keys(obj);
    if (sort !== null) {
      keys.sort(sort);
    }
    // Convert string[] to Object[] — compatible through Record casting
    const result: Object[] = [];
    for (let idx: number = 0; idx < keys.length; idx++) {
      result[idx] = keys[idx] as Object;
    }
    objKeys = result;
  }

  const encodedPrefix: string = encodeDotInKeys
    ? String(prefix).replace(/\./g, '%2E')
    : String(prefix);

  const adjustedPrefix: string = commaRoundTrip && Array.isArray(obj) && (obj as Object[]).length === 1
    ? encodedPrefix + '[]'
    : encodedPrefix;

  if (allowEmptyArrays && Array.isArray(obj) && (obj as Object[]).length === 0) {
    return [adjustedPrefix + '[]'];
  }

  for (let j: number = 0; j < objKeys.length; j++) {
    const key: Object = objKeys[j];
    let value: Object;

    if (typeof key === 'object' && key !== null) {
      const keyRec: Record<string, Object> = key as Record<string, Object>;
      if (typeof keyRec['value'] !== 'undefined') {
        value = keyRec['value'];
      } else {
        const objRec: Record<string, Object> = obj as Record<string, Object>;
        value = objRec[key as string];
      }
    } else {
      const objRec: Record<string, Object> = obj as Record<string, Object>;
      value = objRec[key as string];
    }

    if (skipNulls && value === null) {
      continue;
    }

    const encodedKey: string = allowDots && encodeDotInKeys
      ? String(key).replace(/\./g, '%2E')
      : String(key);

    let keyPrefix: string;
    if (Array.isArray(obj)) {
      if (typeof generateArrayPrefix === 'function') {
        keyPrefix = (generateArrayPrefix as ArrayPrefixFn)(adjustedPrefix, encodedKey);
      } else {
        keyPrefix = adjustedPrefix;
      }
    } else {
      keyPrefix = adjustedPrefix + (allowDots ? '.' + encodedKey : '[' + encodedKey + ']');
    }

    sideChannel.set(object, step);
    const valueSideChannel: SideChannel = createSideChannel();
    valueSideChannel.set(sentinel, sideChannel);

    let childEncoder: EncoderFn | null = encoder;
    if (generateArrayPrefix === 'comma' && encodeValuesOnly && Array.isArray(obj)) {
      childEncoder = null;
    }

    pushToArray(values, stringifyFn(
      value,
      keyPrefix,
      generateArrayPrefix,
      commaRoundTrip,
      allowEmptyArrays,
      strictNullHandling,
      skipNulls,
      encodeDotInKeys,
      childEncoder,
      filter,
      sort,
      allowDots,
      serializeDate,
      format,
      formatter,
      encodeValuesOnly,
      charset,
      valueSideChannel
    ));
  }

  return values;
};

// Validate and normalize stringify options
const normalizeStringifyOptions = (opts?: StringifyOptions): NormalizedStringifyOptions => {
  if (opts === undefined || opts === null) {
    return defaults;
  }

  if (opts.allowEmptyArrays !== undefined && typeof opts.allowEmptyArrays !== 'boolean') {
    throw new TypeError('`allowEmptyArrays` option can only be `true` or `false`, when provided');
  }

  if (opts.encodeDotInKeys !== undefined && typeof opts.encodeDotInKeys !== 'boolean') {
    throw new TypeError('`encodeDotInKeys` option can only be `true` or `false`, when provided');
  }

  if (opts.encoder !== null && opts.encoder !== undefined && typeof opts.encoder !== 'function') {
    throw new TypeError('Encoder has to be a function.');
  }

  const charset: string = opts.charset !== undefined ? opts.charset : defaults.charset;
  if (typeof opts.charset !== 'undefined' && opts.charset !== 'utf-8' && opts.charset !== 'iso-8859-1') {
    throw new TypeError('The charset option must be either utf-8, iso-8859-1, or undefined');
  }

  let format: string = DEFAULT_FORMAT;
  if (typeof opts.format !== 'undefined') {
    if (!hasOwnKey(formatters, opts.format)) {
      throw new TypeError('Unknown format option provided.');
    }
    format = opts.format;
  }
  const formatter: (value: string) => string = formatters[format]!;

  let filter: Object = defaults.filter;
  if (typeof opts.filter === 'function' || Array.isArray(opts.filter)) {
    filter = opts.filter as Object;
  }

  let arrayFormat: string;
  if (opts.arrayFormat !== undefined && hasOwnKey(arrayPrefixGenerators, opts.arrayFormat)) {
    arrayFormat = opts.arrayFormat;
  } else {
    arrayFormat = defaults.arrayFormat;
  }

  if (opts.commaRoundTrip !== undefined && typeof opts.commaRoundTrip !== 'boolean') {
    throw new TypeError('`commaRoundTrip` must be a boolean, or absent');
  }

  const allowDots: boolean = typeof opts.allowDots === 'undefined'
    ? (opts.encodeDotInKeys === true ? true : defaults.allowDots)
    : !!opts.allowDots;

  const result: NormalizedStringifyOptions = {
    addQueryPrefix: typeof opts.addQueryPrefix === 'boolean' ? opts.addQueryPrefix : defaults.addQueryPrefix,
    allowDots: allowDots,
    allowEmptyArrays: typeof opts.allowEmptyArrays === 'boolean' ? !!opts.allowEmptyArrays : defaults.allowEmptyArrays,
    arrayFormat: arrayFormat,
    charset: charset,
    charsetSentinel: typeof opts.charsetSentinel === 'boolean' ? opts.charsetSentinel : defaults.charsetSentinel,
    commaRoundTrip: !!opts.commaRoundTrip,
    delimiter: typeof opts.delimiter === 'undefined' ? defaults.delimiter : opts.delimiter!,
    encode: typeof opts.encode === 'boolean' ? opts.encode : defaults.encode,
    encodeDotInKeys: typeof opts.encodeDotInKeys === 'boolean' ? opts.encodeDotInKeys : defaults.encodeDotInKeys,
    encoder: typeof opts.encoder === 'function'
      ? ((str: string, de: Object, charset: string, kind: string, format?: string): string => {
          const customResult: string = (opts.encoder as EncoderFn)(str, de, charset, kind, format);
          const defaultEnc: EncoderFn = utilsEncode as EncoderFn;
          return defaultEnc(customResult, utilsEncode as Object, charset, kind, format);
        }) as EncoderFn
      : defaults.encoder,
    encodeValuesOnly: typeof opts.encodeValuesOnly === 'boolean' ? opts.encodeValuesOnly : defaults.encodeValuesOnly,
    filter: filter,
    format: format,
    formatter: formatter,
    serializeDate: typeof opts.serializeDate === 'function' ? (opts.serializeDate as (date: Date) => string) : defaults.serializeDate,
    skipNulls: typeof opts.skipNulls === 'boolean' ? opts.skipNulls : defaults.skipNulls,
    sort: typeof opts.sort === 'function' ? (opts.sort as SortFn) : null,
    strictNullHandling: typeof opts.strictNullHandling === 'boolean' ? opts.strictNullHandling : defaults.strictNullHandling
  };

  return result;
};

// Main export: stringify an object into a query string
const stringify = (object: Object, opts?: StringifyOptions): string => {
  let obj: Object = object;
  const options: NormalizedStringifyOptions = normalizeStringifyOptions(opts);

  let objKeys: Object[] = [];
  let filterVal: Object = options.filter;

  if (typeof options.filter === 'function') {
    obj = (options.filter as FilterFn)('', obj);
  } else if (Array.isArray(options.filter)) {
    // Convert string[] filter to Object[]
    const filterArr: Object[] = options.filter as Object[];
    const result: Object[] = [];
    for (let idx: number = 0; idx < filterArr.length; idx++) {
      result[idx] = filterArr[idx];
    }
    objKeys = result;
  }

  const keys: string[] = [];

  if (typeof obj !== 'object' || obj === null) {
    return '';
  }

  const generateArrayPrefix: Object = arrayPrefixGenerators[options.arrayFormat];
  const commaRoundTrip: boolean = generateArrayPrefix === 'comma' && options.commaRoundTrip;

  if (objKeys.length === 0 && !Array.isArray(options.filter)) {
    const rawKeys: string[] = Object.keys(obj);
    const result: Object[] = [];
    for (let idx: number = 0; idx < rawKeys.length; idx++) {
      result[idx] = rawKeys[idx] as Object;
    }
    objKeys = result;
  }

  if (options.sort) {
    const sortKeys: string[] = objKeys as string[];
    sortKeys.sort(options.sort);
    objKeys = sortKeys as Object[];
  }

  const sideChannel: SideChannel = createSideChannel();
  for (let i: number = 0; i < objKeys.length; i++) {
    const key: Object = objKeys[i];

    if (key === undefined || key === null) {
      continue;
    }

    const objRec: Record<string, Object> = obj as Record<string, Object>;
    const value: Object = objRec[key as string];

    if (options.skipNulls && value === null) {
      continue;
    }

    pushToArray(keys, stringifyFn(
      value,
      key as string,
      generateArrayPrefix,
      commaRoundTrip,
      options.allowEmptyArrays,
      options.strictNullHandling,
      options.skipNulls,
      options.encodeDotInKeys,
      options.encode ? options.encoder : null,
      options.filter,
      options.sort,
      options.allowDots,
      options.serializeDate,
      options.format,
      options.formatter,
      options.encodeValuesOnly,
      options.charset,
      sideChannel
    ));
  }

  const joined: string = keys.join(options.delimiter);
  const prefix: string = options.addQueryPrefix === true ? '?' : '';

  if (options.charsetSentinel) {
    if (options.charset === 'iso-8859-1') {
      return prefix + 'utf8=%26%2310003%3B' + options.delimiter + joined;
    } else {
      return prefix + 'utf8=%E2%9C%93' + options.delimiter + joined;
    }
  }

  return joined.length > 0 ? prefix + joined : '';
};

export { stringify, normalizeStringifyOptions };
