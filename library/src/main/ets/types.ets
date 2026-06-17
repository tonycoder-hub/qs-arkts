// Shared type definitions for qs-arkts
// Query string parser/stringifier — ArkTS port of qs v6.15.2

export type DecoderFn = (str: string, defaultDecoder: Object, charset: string, kind: string) => string;

export type EncoderFn = (str: string, defaultEncoder: Object, charset: string, kind: string, format?: string) => string;

export type FilterFn = (prefix: string, value: Object) => Object;

export type SortFn = (a: string, b: string) => number;

export type ParseResult = Record<string, Object>;

export interface ParseOptions {
  allowDots?: boolean;
  allowEmptyArrays?: boolean;
  allowPrototypes?: boolean;
  allowSparse?: boolean;
  arrayLimit?: number;
  charset?: string;
  charsetSentinel?: boolean;
  comma?: boolean;
  decodeDotInKeys?: boolean;
  decoder?: DecoderFn;
  delimiter?: string;
  depth?: number;
  duplicates?: string;
  ignoreQueryPrefix?: boolean;
  interpretNumericEntities?: boolean;
  parameterLimit?: number;
  parseArrays?: boolean;
  plainObjects?: boolean;
  strictDepth?: boolean;
  strictMerge?: boolean;
  strictNullHandling?: boolean;
  throwOnLimitExceeded?: boolean;
}

export interface StringifyOptions {
  addQueryPrefix?: boolean;
  allowDots?: boolean;
  allowEmptyArrays?: boolean;
  arrayFormat?: string;
  charset?: string;
  charsetSentinel?: boolean;
  commaRoundTrip?: boolean;
  delimiter?: string;
  encode?: boolean;
  encodeDotInKeys?: boolean;
  encoder?: EncoderFn;
  encodeValuesOnly?: boolean;
  filter?: Object;
  format?: string;
  formatter?: (value: string) => string;
  serializeDate?: (date: Date) => string;
  skipNulls?: boolean;
  sort?: SortFn;
  strictNullHandling?: boolean;
}

export interface CompactQueueItem {
  obj: Record<string, Object>;
  prop: string;
}

export interface MergeOptions {
  allowPrototypes?: boolean;
  plainObjects?: boolean;
  strictMerge?: boolean;
  arrayLimit?: number;
}
