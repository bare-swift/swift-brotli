// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

import Bytes
import Brotli
import Testing

/// RFC-0056 D10: decoding with an output limit (S7).
@Suite("Output limit")
struct OutputLimitTests {
    /// 8 MiB of zeros (the encoder takes at most 16 MiB), which brotli squeezes into a few bytes.
    static let bomb: Bytes = try! Brotli.compress(Bytes(ContiguousArray(repeating: 0, count: 8 * 1024 * 1024)))

    @Test("a small input that expands past the limit throws")
    func bombThrows() {
        #expect(Self.bomb.count < 64 * 1024)
        #expect(throws: BrotliError.outputTooLarge) {
            try Brotli.decode(Self.bomb, maxOutput: 1024 * 1024)
        }
        var decoder = Brotli.Streaming.Decoder(maxOutput: 1024 * 1024)
        decoder.update(Self.bomb)
        #expect(throws: BrotliError.outputTooLarge) { try decoder.finish() }
    }

    @Test("output at or under the limit decodes, and matches decode without one")
    func underLimit() throws(BrotliError) {
        let plain = Bytes(Array("hello, bounded world. ".utf8) + Array(repeating: 0x41, count: 5000))
        let wire = try! Brotli.compress(plain)
        #expect(try Brotli.decode(wire, maxOutput: plain.count) == plain)
        #expect(try Brotli.decode(wire, maxOutput: plain.count + 1) == Brotli.decode(wire))
        var decoder = Brotli.Streaming.Decoder(maxOutput: plain.count)
        decoder.update(wire)
        #expect(try decoder.finish() == plain)
        #expect(throws: BrotliError.outputTooLarge) {
            try Brotli.decode(wire, maxOutput: plain.count - 1)
        }
    }
}
