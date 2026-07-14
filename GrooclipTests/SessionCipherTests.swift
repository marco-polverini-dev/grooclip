import CryptoKit
import Foundation
import Testing
@testable import Grooclip

@Suite("SessionCipher")
struct SessionCipherTests {
    @Test("AES-GCM round trip")
    func roundTrip() throws {
        let cipher = SessionCipher()
        let plaintext = Data("contenuto privato".utf8)

        let encrypted = try cipher.encrypt(plaintext)

        #expect(encrypted != plaintext)
        #expect(try cipher.decrypt(encrypted) == plaintext)
    }

    @Test("A different session key cannot decrypt")
    func wrongKey() throws {
        let firstSession = SessionCipher()
        let secondSession = SessionCipher()
        let encrypted = try firstSession.encrypt(Data("segreto".utf8))

        #expect(throws: (any Error).self) {
            try secondSession.decrypt(encrypted)
        }
    }
}
