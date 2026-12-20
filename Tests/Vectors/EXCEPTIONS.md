# Test-parity exceptions

Per [RFC-0002](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0002-test-parity-policy.md), this file records how the tests differ from upstream.

## Source: none

swift-brotli is a native bare-swift package. It implements RFC 7932 directly, not by translating a Rust crate, so there are no upstream test vectors to port.

For stability criterion S1 (`docs/stability.md`), the test suite under `Tests/` stands in for upstream vectors. The decoder is checked against streams produced by the reference `brotli` encoder and against malformed input; the encoder and streaming encoder are checked by round-tripping through the decoder, including byte-by-byte streaming and multi-metablock payloads.
