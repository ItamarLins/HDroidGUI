package su.harbour.hDroidGUI

/** Argon2id v1.3 verification using the bundled native OpenSSL library. */
object NativeArgon2 {
    init { System.loadLibrary("h4droid") }

    external fun verify(password: ByteArray, salt: ByteArray, memory: Int,
                        iterations: Int, lanes: Int, expected: ByteArray): Boolean
}
