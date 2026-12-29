package tw.benxiao.mazda3_cockpit

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class ApkSignaturesTest {
    @Test
    fun matchingSignerIsAccepted() {
        val current = setOf("aaa", "bbb")
        assertEquals(SignatureDecision.MATCH, ApkSignatures.compare(setOf("bbb"), current))
    }

    @Test
    fun differentSignerIsRejected() {
        assertEquals(
            SignatureDecision.MISMATCH,
            ApkSignatures.compare(setOf("ccc"), setOf("aaa", "bbb")),
        )
    }

    @Test
    fun unreadableArchiveDoesNotCountAsMismatch() {
        assertEquals(SignatureDecision.UNKNOWN, ApkSignatures.compare(emptySet(), setOf("aaa")))
        assertEquals(SignatureDecision.UNKNOWN, ApkSignatures.compare(setOf("aaa"), emptySet()))
    }

    @Test
    fun readsTheSameV2CertificateFromBothFixturesOnlyWhenKeysMatch() {
        val fixture = resource("signature-fixture.apk")
        val other = resource("signature-fixture-other.apk")
        val fixtureHashes = ApkSignatures.hashesFromApkFile(fixture)
        val otherHashes = ApkSignatures.hashesFromApkFile(other)
        assertEquals(1, fixtureHashes.size)
        assertEquals(1, otherHashes.size)
        assertTrue(fixtureHashes.single().matches(Regex("[0-9a-f]{64}")))
        assertEquals(SignatureDecision.MATCH, ApkSignatures.compare(fixtureHashes, fixtureHashes))
        assertEquals(SignatureDecision.MISMATCH, ApkSignatures.compare(otherHashes, fixtureHashes))
    }

    @Test
    fun unreadableFileDoesNotProduceAHash() {
        val missing = File("/tmp/mazda3-missing-signature.apk")
        assertTrue(ApkSignatures.hashesFromApkFile(missing).isEmpty())
        assertEquals(
            SignatureDecision.UNKNOWN,
            ApkSignatures.compare(ApkSignatures.hashesFromApkFile(missing), setOf("aaa")),
        )
    }

    @Test
    fun readsThePublishedReleaseCertificateWhenTheApkIsPresent() {
        val release = File("/cursor/stores/self/artifacts/mazda3-cockpit-1.4.1.apk")
        if (!release.exists()) {
            return
        }
        assertEquals(
            setOf("523fc84e4f34cd275811ecdb320aba7c3449cd95c2152c6ad444e465699a3e22"),
            ApkSignatures.hashesFromApkFile(release),
        )
    }

    private fun resource(name: String): File {
        val url = checkNotNull(javaClass.classLoader?.getResource(name)) { "missing $name" }
        return File(url.toURI())
    }
}
