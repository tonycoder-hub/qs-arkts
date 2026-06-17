// Object merge/combine/compact utilities for qs-arkts
// Port of qs v6.15.2 lib/utils.js — merge, assign, combine, compact, arrayToObject
// Replaces es-define-property (__proto__ guard) and side-channel (overflow tracking)

import { SideChannel, createSideChannel } from './side_channel';
import { CompactQueueItem } from './types';
import { isProtoKey, hasOwnKey } from './proto_guard';

// Track objects created from arrayLimit overflow using side-channel
const overflowChannel: SideChannel = createSideChannel();

export const markOverflow: (obj: Object, maxIndex: number) => Object =
  (obj: Object, maxIndex: number): Object => {
    overflowChannel.set(obj, maxIndex);
    return obj;
  };

export const isOverflow: (obj: Object) => boolean =
  (obj: Object): boolean => {
    return overflowChannel.has(obj);
  };

export const getMaxIndex: (obj: Object) => number =
  (obj: Object): number => {
    const val: Object | undefined = overflowChannel.get(obj);
    if (val === undefined) {
      return -1;
    }
    return val as number;
  };

export const setMaxIndex: (obj: Object, maxIndex: number) => void =
  (obj: Object, maxIndex: number): void => {
    overflowChannel.set(obj, maxIndex);
  };

// Compact sparse arrays in a queue by removing undefined holes
export const compactQueue: (queue: CompactQueueItem[]) => void =
  (queue: CompactQueueItem[]): void => {
    while (queue.length > 1) {
      const item: CompactQueueItem = queue.pop()!;
      const val: Object = item.obj[item.prop];

      if (Array.isArray(val)) {
        const arr: Object[] = val as Object[];
        const compacted: Object[] = [];
        for (let j = 0; j < arr.length; j++) {
          if (arr[j] !== undefined) {
            compacted.push(arr[j]);
          }
        }
        item.obj[item.prop] = compacted;
      }
    }
  };

// Convert a sparse array to an object, skipping undefined elements
export const arrayToObject: (source: Object[], options?: Record<string, Object>) => Record<string, Object> =
  (source: Object[], options?: Record<string, Object>): Record<string, Object> => {
    const obj: Record<string, Object> = {};
    for (let i = 0; i < source.length; i++) {
      if (source[i] !== undefined) {
        obj[i] = source[i];
      }
    }
    return obj;
  };

// Safely set a property on an object, guarding against __proto__ pollution
export const setProperty: (obj: Record<string, Object>, key: string, value: Object) => void =
  (obj: Record<string, Object>, key: string, value: Object): void => {
    if (isProtoKey(key)) {
      return; // Skip prototype key assignment — pollution guard
    }
    obj[key] = value;
  };

// Deep merge two objects with array combining, overflow tracking, and strict mode
export const merge: (
  target: Object,
  source: Object,
  options?: Record<string, Object>
) => Object = (
  target: Object,
  source: Object,
  options?: Record<string, Object>
): Object => {
    if (!source) {
      return target;
    }

    if (typeof source !== 'object') {
      if (Array.isArray(target)) {
        const tgt: Object[] = target as Object[];
        const nextIndex: number = tgt.length;
        const arrLimit: number = (options && typeof options['arrayLimit'] === 'number')
          ? options['arrayLimit'] as number : -1;
        if (arrLimit >= 0 && nextIndex > arrLimit) {
          const combined: Object[] = tgt.concat(source);
          return markOverflow(arrayToObject(combined, options), nextIndex);
        }
        tgt.push(source);
      } else if (target !== null && typeof target === 'object') {
        if (isOverflow(target)) {
          const newIndex: number = getMaxIndex(target) + 1;
          const recTgt: Record<string, Object> = target as Record<string, Object>;
          recTgt[newIndex] = source;
          setMaxIndex(target, newIndex);
        } else if (options && options['strictMerge']) {
          const result: Object[] = [target, source];
          return result;
        } else if (
          (options && (options['plainObjects'] || options['allowPrototypes'])) ||
          !isProtoKey(source as string)
        ) {
          const recTgt: Record<string, Object> = target as Record<string, Object>;
          recTgt[source as string] = true as Object;
        }
      } else {
        const result: Object[] = [target, source];
        return result;
      }
      return target;
    }

    if (!target || typeof target !== 'object') {
      if (isOverflow(source)) {
        const srcKeys: string[] = Object.keys(source);
        const result: Record<string, Object> = {};
        result[0] = target;
        for (let m = 0; m < srcKeys.length; m++) {
          const oldKey: number = parseInt(srcKeys[m], 10);
          const srcRec: Record<string, Object> = source as Record<string, Object>;
          result[oldKey + 1] = srcRec[srcKeys[m]];
        }
        return markOverflow(result, getMaxIndex(source) + 1);
      }
      const combined: Object[] = [target];
      combined.push(source);
      const arrLimit: number = (options && options['arrayLimit'] !== undefined)
        ? options['arrayLimit'] as number : 0;
      if (arrLimit > 0 && combined.length > arrLimit) {
        return markOverflow(arrayToObject(combined, options), combined.length - 1);
      }
      return combined;
    }

    let mergeTarget: Object = target;
    if (Array.isArray(target) && !Array.isArray(source)) {
      mergeTarget = arrayToObject(target as Object[], options);
    }

    if (Array.isArray(target) && Array.isArray(source)) {
      const srcArr: Object[] = source as Object[];
      for (let idx = 0; idx < srcArr.length; idx++) {
        const item: Object = srcArr[idx];
        if (hasOwnKey(target, String(idx))) {
          const targetItem: Object = (target as Object[])[idx];
          if (targetItem !== null && typeof targetItem === 'object' &&
              item !== null && typeof item === 'object') {
            (target as Object[])[idx] = merge(targetItem, item, options);
          } else {
            (target as Object[]).push(item);
          }
        } else {
          (target as Object[])[idx] = item;
        }
      }
      return target;
    }

    const srcKeys: string[] = Object.keys(source);
    const acc: Record<string, Object> = mergeTarget as Record<string, Object>;
    const srcRec: Record<string, Object> = source as Record<string, Object>;

    for (let k = 0; k < srcKeys.length; k++) {
      const key: string = srcKeys[k];
      const value: Object = srcRec[key];

      if (hasOwnKey(acc, key)) {
        setProperty(acc, key, merge(acc[key], value, options));
      } else {
        setProperty(acc, key, value);
      }

      if (isOverflow(source) && !isOverflow(acc)) {
        markOverflow(acc, getMaxIndex(source));
      }
      if (isOverflow(acc)) {
        const keyNum: number = parseInt(key, 10);
        if (String(keyNum) === key && keyNum >= 0 && keyNum > getMaxIndex(acc)) {
          setMaxIndex(acc, keyNum);
        }
      }
    }

    return acc;
  };

// Shallow assign — copy all own properties from source to target
export const assign: (target: Record<string, Object>, source: Record<string, Object>) => Record<string, Object> =
  (target: Record<string, Object>, source: Record<string, Object>): Record<string, Object> => {
    const srcKeys: string[] = Object.keys(source);
    for (let k = 0; k < srcKeys.length; k++) {
      const key: string = srcKeys[k];
      setProperty(target, key, source[key]);
    }
    return target;
  };

// Concatenate two arrays/values with overflow handling
export const combine: (
  a: Object,
  b: Object,
  arrayLimit: number,
  plainObjects?: boolean
) => Object =
  (
    a: Object,
    b: Object,
    arrayLimit: number,
    plainObjects?: boolean
  ): Object => {
    if (isOverflow(a)) {
      const newIndex: number = getMaxIndex(a) + 1;
      const recA: Record<string, Object> = a as Record<string, Object>;
      recA[String(newIndex)] = b;
      setMaxIndex(a, newIndex);
      return a;
    }

    const arrA: Object[] = a as Object[];
    const result: Object[] = arrA.concat(b);
    if (result.length > arrayLimit) {
      const opts: Record<string, Object> = {};
      if (plainObjects !== undefined) {
        opts['plainObjects'] = plainObjects as Object;
      }
      return markOverflow(arrayToObject(result, opts), result.length - 1);
    }
    return result;
  };

// Remove sparse array holes from nested structures via BFS queue traversal
export const compact: (value: Object) => Object =
  (value: Object): Object => {
    const wrapper: Record<string, Object> = {};
    wrapper['o'] = value;
    const queue: CompactQueueItem[] = [
      { obj: wrapper, prop: 'o' } as CompactQueueItem
    ];
    const refs: Set<Object> = new Set<Object>();

    for (let i = 0; i < queue.length; i++) {
      const item: CompactQueueItem = queue[i];
      const objVal: Object = item.obj[item.prop];

      const keys: string[] = Object.keys(objVal);
      for (let j = 0; j < keys.length; j++) {
        const key: string = keys[j];
        const rec: Record<string, Object> = objVal as Record<string, Object>;
        const val: Object = rec[key];
        if (typeof val === 'object' && val !== null && !refs.has(val)) {
          const newItem: CompactQueueItem = { obj: rec, prop: key } as CompactQueueItem;
          queue.push(newItem);
          refs.add(val);
        }
      }
    }

    compactQueue(queue);
    return value;
  };
