# swift-brotli

RFC 7932 Brotli codec: decoder, one-shot encoder, and streaming encoder and decoder. Sendable, Foundation-free.

Part of the [bare-swift](https://github.com/bare-swift) ecosystem.

## Install

Add to your `Package.swift`:

```swift
.package(url: "https://github.com/bare-swift/swift-brotli.git", from: "1.0.0")
```

Then depend on the `Brotli` product:

```swift
.product(name: "Brotli", package: "swift-brotli")
```

## Usage

```swift
import Brotli
import Bytes

// Decode:
let compressed: Bytes = ...
let plain = try Brotli.decode(compressed)

// Compress:
let input: Bytes = ...
let encoded = try Brotli.compress(input)
let smaller = try Brotli.compress(input, quality: .smallest)
let fast    = try Brotli.compress(input, quality: .fastest)
```

## Streaming

```swift
import Brotli
import Bytes

var encoder = try Brotli.Streaming.Encoder(quality: .default)
encoder.update(chunk1)
let partial = encoder.drain()       // bytes ready so far, stream still open
encoder.update(chunk2)
let rest = try encoder.finish()

var decoder = Brotli.Streaming.Decoder()
decoder.update(partial)
decoder.update(rest)
let plain = try decoder.finish()    // plain == chunk1 + chunk2
```

Each `update(_:)` emits one Brotli metablock per chunk; chunks larger than
16 MiB split into several. Metablocks are independent: LZ77 match search
does not cross chunk boundaries, so the ratio is slightly worse than
`Brotli.compress(_:)` on the same input. `drain()` returns the bytes ready so
far without ending the stream. `finish()` emits the terminator and returns
the rest; after it, `update(_:)` is a no-op and another `finish()` throws
`encoderFinished`.

`Brotli.Streaming.Decoder` decodes incrementally: each `update(_:)` decodes
what it can and keeps the rest until more input arrives, and `finish()`
returns the output and reports any error.

For HTTP `Content-Encoding: br`, see
[swift-content-encoding](https://github.com/bare-swift/swift-content-encoding).

## Scope

The decoder implements RFC 7932 in full:

- Stream parser (WBITS 10..24) per § 9.1.
- Meta-block parser (compressed / uncompressed / empty + multi-meta-block) per § 9.2.
- Three prefix-code alphabets per meta-block (literal, insert-and-copy, distance), each partitioned by block type per § 6.
- All four literal context modes (LSB6, MSB6, UTF8, Signed) per § 7.1.
- § 7.3 context maps with RLE for zero runs and optional Inverse Move-to-Front.
- § 4 distance decoder with last-distance ring buffer (initialized to `[16, 15, 11, 4]` at stream start, carried across meta-blocks).
- § 8 static dictionary (122 784 bytes) + all 121 transforms.
- Output capped at 64 MiB (`Brotli.defaultOutputCap`) to prevent decompression bombs.

The encoder produces **valid** streams that round-trip through this
package's decoder and the reference `brotli` CLI, but does not match the
reference encoder's ratio. Quality changes only the match-search depth.
It does not search the static dictionary, emits direct distance codes
only, and uses a single literal tree and block type per metablock.

Public API:

- `Brotli.decode(_ bytes: Bytes) throws(BrotliError) -> Bytes`
- `Brotli.compress(_ bytes: Bytes, quality: Quality = .default) throws(BrotliError) -> Bytes`
- `Brotli.Streaming.Encoder(quality:)` with `update(_:)`, `drain()` and `finish() throws(BrotliError) -> Bytes`
- `Brotli.Streaming.Decoder()` with `update(_:)` and `finish() throws(BrotliError) -> Bytes`
- `Brotli.Quality` enum: `.fastest` / `.fast` / `.default` / `.balanced` / `.smallest` / `.level(Int)`.
- `BrotliError` typed-throws enum. It is not frozen; include a `default:` when you switch over it.

## Dependencies

- `swift-bytes` 1.0 — input/output buffer.

(No `swift-deflate` / `swift-crypto` / other deps — brotli is its own codec.)

## Out of scope

- **Custom dictionaries.** Only the RFC 7932 static dictionary is supported.
- `Codable` bridging.

## Source attribution

The 122 784-byte static dictionary (`Sources/Brotli/Dictionary.swift`), the 121-entry transforms table (`Sources/Brotli/Transforms.swift`), and the four context-mode lookup tables (`Sources/Brotli/ContextMap.swift`) are derived byte-for-byte from Google's brotli reference implementation (MIT-licensed). The algorithmic implementation is a clean-room Swift port of RFC 7932. See [NOTICE](./NOTICE).

## Documentation

Full DocC documentation: <https://bare-swift.github.io/swift-brotli/>

## License

Apache 2.0 with LLVM exception. See [LICENSE](./LICENSE) and [NOTICE](./NOTICE).
