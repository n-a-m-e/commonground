package io.github.androidpoet.tor.internal;

/** Test the exact upstream JNI symbol and library loading without a Tor network connection. */
public final class TorBridge {
    private static native byte[] randomBytes(int length);
    public static void main(String[] args) {
        System.load(args[0]);
        byte[] bytes = randomBytes(32);
        if (bytes == null || bytes.length != 32) {
            throw new AssertionError("Unexpected native JNI return value");
        }
        System.out.println("tor-kmp native library loaded and JNI call returned 32 bytes");
    }
}
