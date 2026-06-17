# Contributing

Contributions are welcome — bug reports, feature requests, documentation improvements, and code contributions.

## Getting Started

1. Clone the repo and open it in DevEco Studio
2. The library source is in `library/src/main/ets/`
3. The demo app is in `entry/`

## Development

### Project Structure

```
qs-arkts/
├── library/                       # The arkts-qs library (HAR)
│   └── src/main/ets/
│       ├── Index.ets              # Barrel export
│       ├── types.ets              # ParseOptions, StringifyOptions, etc.
│       ├── parse.ets              # Query string parser
│       ├── stringify.ets          # Query string stringifier
│       ├── formats.ets            # RFC 1738 / RFC 3986 formatters
│       ├── proto_guard.ets        # Prototype pollution protection
│       ├── side_channel.ets       # Side-channel for internal state
│       ├── utils_encode.ets       # Charset encode/decode utilities
│       └── utils_merge.ets        # Deep merge utility
├── entry/                         # Demo/test application
│   └── src/main/ets/pages/
│       └── Index.ets              # Test cases
└── README.md
```

### ArkTS Constraints

All code must comply with HarmonyOS ArkTS strict-mode:
- No `any` / `unknown` types
- No `Symbol()`
- No `delete` operator
- No `for...in` loops
- No spread syntax (`...`)
- No `Function.bind()` / `Function.call()` / `Function.apply()`
- No indexed access on untyped objects

### Before Submitting

- Verify the code compiles in DevEco Studio (`hvigorw assembleHar`)
- Ensure new code follows the same patterns as the surrounding modules
- Update `Index.ets` barrel export if adding new exports

## Reporting Issues

Please include:
- HarmonyOS / SDK version
- Minimal reproduction code snippet (input string, options, expected output)
- Whether it works in standard `qs` npm package (for behavior regressions)

## License

By contributing, you agree that your contributions will be licensed under the BSD 3-Clause License.
