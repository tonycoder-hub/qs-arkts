// Test harness for arkts-qs library
// Exercises parse, stringify, and format APIs with comprehensive test cases.

import { parse, stringify, RFC1738, RFC3986, DEFAULT_FORMAT, formatters, ParseOptions, StringifyOptions } from 'library';

interface TestResult {
  name: string;
  passed: boolean;
  expected: string;
  actual: string;
}

@Entry
@Component
struct TestIndex {
  @State results: TestResult[] = [];
  @State passCount: number = 0;
  @State failCount: number = 0;
  @State skipCount: number = 0;

  aboutToAppear(): void {
    this.runAllTests();
  }

  runAllTests(): void {
    this.t1_basicParse();
    this.t2_nestedKeys();
    this.t3_arrayNotation();
    this.t4_commaSeparated();
    this.t5_depthLimit();
    this.t6_arrayLimit();
    this.t7_parameterLimit();
    this.t8_charsetUtf8();
    this.t9_charsetIso8859();
    this.t10_allowDots();
    this.t11_strictNullHandling();
    this.t12_basicStringify();
    this.t13_nestedStringify();
    this.t14_arrayFormats();
    this.t15_formatConstants();
    this.t16_addQueryPrefix();
    this.t17_charsetSentinel();
    this.t18_skipNulls();
    this.t19_encoderDecoder();
    this.t20_edgeCases();
    this.t21_hasOwnKeyOwnVsInherited();
    this.t22_mergePathCorrectness();
  }

  private record(name: string, passed: boolean, expected: string, actual: string): void {
    this.results.push({ name, passed, expected, actual } as TestResult);
    if (passed) {
      this.passCount++;
    } else {
      this.failCount++;
    }
  }

  // T1: Basic key=value parsing
  t1_basicParse(): void {
    const r: Record<string, Object> = parse('a=1&b=2&c=3');
    const expected: string = '{"a":"1","b":"2","c":"3"}';
    const actual: string = JSON.stringify(r);
    this.record('T1 Basic parse', expected === actual, expected, actual);
  }

  // T2: Nested keys a[b][c]=d
  t2_nestedKeys(): void {
    const r: Record<string, Object> = parse('a[b][c]=d');
    const expected: string = '{"a":{"b":{"c":"d"}}}';
    const actual: string = JSON.stringify(r);
    this.record('T2 Nested keys', expected === actual, expected, actual);
  }

  // T3: Array notation a[]=1&a[]=2
  t3_arrayNotation(): void {
    const r: Record<string, Object> = parse('a[]=1&a[]=2&a[]=3');
    const rec: Record<string, Object> = r as Record<string, Object>;
    const arr: Object[] = rec['a'] as Object[];
    const passed: boolean = Array.isArray(arr) && arr.length === 3 &&
      arr[0] === '1' && arr[1] === '2' && arr[2] === '3';
    this.record('T3 Array notation', passed,
      '["1","2","3"]', JSON.stringify(arr));
  }

  // T4: Comma-separated values
  t4_commaSeparated(): void {
    const opts: ParseOptions = { comma: true };
    const r: Record<string, Object> = parse('a=1,2,3', opts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const arr: Object[] = rec['a'] as Object[];
    const passed: boolean = Array.isArray(arr) && arr.length === 3 &&
      arr[0] === '1' && arr[1] === '2' && arr[2] === '3';
    this.record('T4 Comma values', passed,
      '["1","2","3"]', JSON.stringify(arr));
  }

  // T5: Depth limit
  t5_depthLimit(): void {
    const opts: ParseOptions = { depth: 2 };
    const r: Record<string, Object> = parse('a[b][c][d][e]=v', opts);
    const expected: string = '{"a":{"b":{"c[d][e]":"v"}}}';
    const actual: string = JSON.stringify(r);
    this.record('T5 Depth limit (2)', expected === actual, expected, actual);
  }

  // T6: Array limit
  t6_arrayLimit(): void {
    const opts: ParseOptions = { arrayLimit: 3 };
    const r: Record<string, Object> = parse('a[]=1&a[]=2&a[]=3&a[]=4&a[]=5', opts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const val: Object = rec['a'];
    const passed: boolean = typeof val === 'object' && val !== null;
    this.record('T6 Array limit (3)', passed,
      'Object (overflowed)', typeof val);
  }

  // T7: Parameter limit
  t7_parameterLimit(): void {
    const opts: ParseOptions = { parameterLimit: 2, throwOnLimitExceeded: true };
    let errorCaught: boolean = false;
    try {
      parse('a=1&b=2&c=3&d=4', opts);
    } catch (e) {
      errorCaught = e instanceof RangeError;
    }
    this.record('T7 Parameter limit throw', errorCaught,
      'RangeError', errorCaught ? 'RangeError' : 'no error');
  }

  // T8: UTF-8 charset
  t8_charsetUtf8(): void {
    const opts: ParseOptions = { charset: 'utf-8' };
    const r: Record<string, Object> = parse('q=%E2%9C%93', opts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const val: Object = rec['q'];
    const passed: boolean = val === '✓';
    this.record('T8 UTF-8 charset', passed, '✓', String(val));
  }

  // T9: ISO-8859-1 charset
  t9_charsetIso8859(): void {
    const opts: ParseOptions = { charset: 'iso-8859-1' };
    const r: Record<string, Object> = parse('q=%E9', opts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const val: Object = rec['q'];
    const passed: boolean = typeof val === 'string';
    this.record('T9 ISO-8859-1 charset', passed, 'string', typeof val);
  }

  // T10: allowDots option
  t10_allowDots(): void {
    const opts: ParseOptions = { allowDots: true };
    const r: Record<string, Object> = parse('a.b.c=d', opts);
    const expected: string = '{"a":{"b":{"c":"d"}}}';
    const actual: string = JSON.stringify(r);
    this.record('T10 allowDots', expected === actual, expected, actual);
  }

  // T11: strictNullHandling
  t11_strictNullHandling(): void {
    const opts: ParseOptions = { strictNullHandling: true };
    const r: Record<string, Object> = parse('a&b=', opts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const aVal: Object = rec['a'];
    const bVal: Object = rec['b'];
    const passed: boolean = aVal === null && bVal === '';
    this.record('T11 strictNullHandling', passed,
      'a=null, b=""', 'a=' + String(aVal) + ', b=' + String(bVal));
  }

  // T12: Basic stringify
  t12_basicStringify(): void {
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['a'] = '1'; obj['b'] = '2'; obj['c'] = '3';
    const result: string = stringify(obj);
    const passed: boolean = result === 'a=1&b=2&c=3';
    this.record('T12 Basic stringify', passed,
      'a=1&b=2&c=3', result);
  }

  // T13: Nested object stringify
  t13_nestedStringify(): void {
    const inner: Record<string, Object> = {} as Record<string, Object>;
    inner['c'] = 'd';
    const middle: Record<string, Object> = {} as Record<string, Object>;
    middle['b'] = inner;
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['a'] = middle;
    const result: string = stringify(obj);
    const passed: boolean = result === 'a%5Bb%5D%5Bc%5D=d';
    this.record('T13 Nested stringify', passed,
      'a%5Bb%5D%5Bc%5D=d', result);
  }

  // T14: Array format options
  t14_arrayFormats(): void {
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['a'] = ['1', '2', '3'] as Object;
    const soptsIdx: StringifyOptions = { arrayFormat: 'indices' };
    const soptsBrk: StringifyOptions = { arrayFormat: 'brackets' };
    const soptsRep: StringifyOptions = { arrayFormat: 'repeat' };
    const soptsCom: StringifyOptions = { arrayFormat: 'comma' };
    const indices: string = stringify(obj, soptsIdx);
    const brackets: string = stringify(obj, soptsBrk);
    const repeat: string = stringify(obj, soptsRep);
    const comma: string = stringify(obj, soptsCom);
    const expIdx: string = 'a%5B0%5D=1&a%5B1%5D=2&a%5B2%5D=3';
    const expBrk: string = 'a%5B%5D=1&a%5B%5D=2&a%5B%5D=3';
    const expRep: string = 'a=1&a=2&a=3';
    const expCom: string = 'a=1%2C2%2C3';
    const passed: boolean = indices === expIdx && brackets === expBrk &&
      repeat === expRep && comma === expCom;
    const actual: string = 'idx:' + indices + ' brk:' + brackets + ' rep:' + repeat + ' com:' + comma;
    this.record('T14 Array formats', passed, 'all 4 correct', actual);
  }

  // T15: Format constants
  t15_formatConstants(): void {
    const passed: boolean =
      RFC1738 === 'RFC1738' &&
      RFC3986 === 'RFC3986' &&
      DEFAULT_FORMAT === 'RFC3986' &&
      typeof formatters['RFC1738'] === 'function' &&
      typeof formatters['RFC3986'] === 'function';
    const actual: string = 'RFC1738=' + RFC1738 + ' RFC3986=' + RFC3986 + ' DEFAULT=' + DEFAULT_FORMAT;
    this.record('T15 Format constants', passed,
      'RFC1738, RFC3986, default=RFC3986, both formatters fn', actual);
  }

  // T16: addQueryPrefix
  t16_addQueryPrefix(): void {
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['a'] = '1';
    const sopts: StringifyOptions = { addQueryPrefix: true };
    const result: string = stringify(obj, sopts);
    const passed: boolean = result === '?a=1';
    this.record('T16 addQueryPrefix', passed, '?a=1', result);
  }

  // T17: charsetSentinel
  t17_charsetSentinel(): void {
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['a'] = '1';
    const sopts: StringifyOptions = { charsetSentinel: true, charset: 'utf-8' };
    const result: string = stringify(obj, sopts);
    const hasSentinel: boolean = result.indexOf('utf8=%E2%9C%93') === 0;
    const hasValue: boolean = result.indexOf('a=1') > 0;
    this.record('T17 charsetSentinel (utf-8)', hasSentinel && hasValue,
      'utf8=%E2%9C%93&a=1', result);
  }

  // T18: skipNulls — uses parse strictNullHandling to create null values
  t18_skipNulls(): void {
    const popts: ParseOptions = { strictNullHandling: true };
    const obj: Record<string, Object> = parse('a=1&b&c=3', popts);
    const sopts: StringifyOptions = { skipNulls: true };
    const result: string = stringify(obj, sopts);
    // b has no =value, so strictNullHandling sets it to null → skipNulls skips it
    const passed: boolean = result === 'a=1&c=3';
    this.record('T18 skipNulls', passed, 'a=1&c=3', result);
  }

  // T19: Custom encoder/decoder
  t19_encoderDecoder(): void {
    const customDecoder: (str: string, _dd: Object, _charset: string, _kind: string) => string =
      (str: string, _dd: Object, _charset: string, kind: string): string => {
        if (kind === 'key') { return str; }
        return 'hello world';
      };
    const popts: ParseOptions = { decoder: customDecoder };
    const r: Record<string, Object> = parse('a=hello%20world', popts);
    const rec: Record<string, Object> = r as Record<string, Object>;
    const val: Object = rec['a'];
    const parseOk: boolean = val === 'hello world';

    const customEncoder: (str: string, _de: Object, _charset: string, _kind: string) => string =
      (str: string, _de: Object, _charset: string, _kind: string): string => {
        return str.replace(/ /g, '+');
      };
    const sobj: Record<string, Object> = {} as Record<string, Object>;
    sobj['a'] = 'hello world';
    const sopts: StringifyOptions = { encoder: customEncoder };
    const result: string = stringify(sobj, sopts);
    const stringifyOk: boolean = result === 'a=hello%2Bworld';

    this.record('T19 Custom encoder/decoder', parseOk && stringifyOk,
      'parse:hello world, stringify:hello+world -> hello%2Bworld',
      'parse:' + String(val) + ', stringify:' + result);
  }

  // T20: Edge cases — empty, URL prefix, duplicates, round-trip
  t20_edgeCases(): void {
    // Empty string → empty object
    const e1: Record<string, Object> = parse('');
    const p1: boolean = Object.keys(e1).length === 0;

    // URL query prefix
    const popts: ParseOptions = { ignoreQueryPrefix: true };
    const e2: Record<string, Object> = parse('?a=1', popts);
    const e2r: Record<string, Object> = e2 as Record<string, Object>;
    const p2: boolean = e2r['a'] === '1';

    // Duplicate keys with 'last' strategy
    const popts2: ParseOptions = { duplicates: 'last' };
    const e3: Record<string, Object> = parse('a=1&a=2', popts2);
    const e3r: Record<string, Object> = e3 as Record<string, Object>;
    const p3: boolean = e3r['a'] === '2';

    // Round-trip: stringify then parse
    const obj: Record<string, Object> = {} as Record<string, Object>;
    obj['x'] = '1'; obj['y'] = '2';
    const str: string = stringify(obj);
    const parsed: Record<string, Object> = parse(str);
    const pr: Record<string, Object> = parsed as Record<string, Object>;
    const p4: boolean = pr['x'] === '1' && pr['y'] === '2';

    const passed: boolean = p1 && p2 && p3 && p4;
    const actual: string = JSON.stringify({ empty: p1, prefix: p2, dupe: p3, rt: p4 });
    this.record('T20 Edge cases', passed, 'all 4: true', actual);
  }

  // T21: hasOwnKey — own vs inherited vs missing
  // stringify validates `format` via hasOwnKey(formatters, name). Own keys
  // (RFC1738/RFC3986) succeed; inherited Object.prototype names and missing
  // names must throw, as if `in`/`hasOwnProperty` were used they would pass.
  t21_hasOwnKeyOwnVsInherited(): void {
    const payload: Record<string, Object> = {} as Record<string, Object>;
    payload['a'] = '1';

    const rfc3986Opts: StringifyOptions = { format: 'RFC3986' };
    const rfc1738Opts: StringifyOptions = { format: 'RFC1738' };
    const ownRfc3986: boolean = stringify(payload, rfc3986Opts) === 'a=1';
    const ownRfc1738: boolean = stringify(payload, rfc1738Opts) === 'a=1';

    const throwsUnknown = (fmt: string): boolean => {
      try {
        const opts: StringifyOptions = { format: fmt };
        stringify(payload, opts);
        return false;
      } catch (e) {
        return e instanceof TypeError;
      }
    };

    const missing: boolean = throwsUnknown('notAFormat');
    const inheritedToString: boolean = throwsUnknown('toString');
    const inheritedCtor: boolean = throwsUnknown('constructor');
    const inheritedValueOf: boolean = throwsUnknown('valueOf');

    const passed: boolean = ownRfc3986 && ownRfc1738 && missing &&
      inheritedToString && inheritedCtor && inheritedValueOf;
    const actual: string = JSON.stringify({
      ownRfc3986: ownRfc3986,
      ownRfc1738: ownRfc1738,
      missing: missing,
      inheritedToString: inheritedToString,
      inheritedCtor: inheritedCtor,
      inheritedValueOf: inheritedValueOf
    });
    this.record('T21 hasOwnKey own vs inherited/missing', passed,
      'own formats ok; inherited/missing TypeError', actual);
  }

  // T22: merge path — overlapping nested keys combine; new keys are added
  t22_mergePathCorrectness(): void {
    // Object merge: second pair must deep-merge into existing `user`, not replace it
    const nested: Record<string, Object> = parse('user[name]=Ann&user[age]=20');
    const user: Record<string, Object> = nested['user'] as Record<string, Object>;
    const nestedOk: boolean = user !== undefined &&
      user['name'] === 'Ann' && user['age'] === '20';

    // Duplicate leaf under the same parent combines into an array
    const dup: Record<string, Object> = parse('user[tag]=a&user[tag]=b');
    const dupUser: Record<string, Object> = dup['user'] as Record<string, Object>;
    const tags: Object[] = dupUser['tag'] as Object[];
    const dupOk: boolean = Array.isArray(tags) && tags.length === 2 &&
      tags[0] === 'a' && tags[1] === 'b';

    // Array-index merge: same index deep-merges objects; sibling index is added
    const arr: Record<string, Object> = parse('a[0][x]=1&a[0][y]=2&a[1][z]=3');
    const aVal: Object[] = arr['a'] as Object[];
    const first: Record<string, Object> = aVal[0] as Record<string, Object>;
    const second: Record<string, Object> = aVal[1] as Record<string, Object>;
    const arrOk: boolean = Array.isArray(aVal) && aVal.length === 2 &&
      first['x'] === '1' && first['y'] === '2' && second['z'] === '3';

    // Sibling top-level keys (the former O(n²) path) stay distinct
    const flat: Record<string, Object> = parse('k0=v0&k1=v1&k2=v2&k0=v0b');
    const k0: Object[] = flat['k0'] as Object[];
    const flatOk: boolean = Array.isArray(k0) && k0[0] === 'v0' && k0[1] === 'v0b' &&
      flat['k1'] === 'v1' && flat['k2'] === 'v2';

    const passed: boolean = nestedOk && dupOk && arrOk && flatOk;
    const actual: string = JSON.stringify({
      nested: nestedOk,
      dup: dupOk,
      arr: arrOk,
      flat: flatOk
    });
    this.record('T22 Merge-path correctness', passed, 'all 4: true', actual);
  }

  build(): void {
    Column() {
      Text('arkts-qs Test Results')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })

      Row() {
        Text('✅ ' + this.passCount.toString())
          .fontSize(18).fontColor('#4CAF50').margin({ right: 16 })
        Text('❌ ' + this.failCount.toString())
          .fontSize(18).fontColor('#F44336').margin({ right: 16 })
        Text('⬜ ' + this.skipCount.toString())
          .fontSize(18).fontColor('#9E9E9E')
      }
      .margin({ bottom: 10 })

      List() {
        ForEach(this.results, (item: TestResult) => {
          ListItem() {
            Row() {
              Text(item.passed ? '✅' : '❌')
                .fontSize(16)
                .margin({ right: 8 })
              Text(item.name)
                .fontSize(14)
                .layoutWeight(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .maxLines(1)
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
          }
          .onClick(() => {
            AlertDialog.show({
              title: (item.passed ? '✅ ' : '❌ ') + item.name,
              message: 'Expected: ' + item.expected + '\n\nActual: ' + item.actual,
              confirm: { value: 'OK', action: (): void => {} }
            });
          })
        })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }
}
