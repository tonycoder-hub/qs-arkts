# Changelog

## Unreleased

- `hasOwnKey` now uses `Object.getOwnPropertyDescriptor` for an O(1) own-property
  check (ArkTS API 9 forbids `hasOwnProperty` and `in`). Merges of large objects
  are no longer O(n²) from `Object.keys(obj).indexOf(key)`.

## 1.0.0 (2025-06-17)

Initial release — qs v6.15.2 ported to HarmonyOS ArkTS.

### Included
- `parse()` — query string parser with full options support
- `stringify()` — query string stringifier with full options support
- RFC 1738 / RFC 3986 format modes (`formats`)
- Nested object parsing with bracket notation
- Array formats: `indices`, `brackets`, `repeat`, `comma`
- `allowDots` for dot-separated nested keys
- `comma` mode for comma-separated values
- `strictNullHandling`, `skipNulls` for null value handling
- `protoGuard` — prototype pollution protection (enabled by default)
- `charset` encoding (`utf-8` / `iso-8859-1`) with sentinel detection
- `charsetSentinel`, `allowPrototypes`, `plainObjects`, `strictDepth`
- TypeScript-compatible type definitions (`ParseOptions`, `StringifyOptions`)

### Omitted (HarmonyOS platform constraints)
- Browser-specific `window` usage
- Node.js `Buffer`-based charset encoding (replaced by HarmonyOS `util.TextEncoder`/`TextDecoder`)
