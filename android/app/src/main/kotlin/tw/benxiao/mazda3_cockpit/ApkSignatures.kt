package tw.benxiao.mazda3_cockpit

import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.MessageDigest
import java.security.cert.CertificateFactory
import java.util.zip.ZipFile

enum class SignatureDecision {
    MATCH,
    MISMATCH,
    UNKNOWN,
}

object ApkSignatures {
    private const val APK_SIG_BLOCK_MAGIC = "APK Sig Block 42"
    private const val APK_SIGNATURE_SCHEME_V2_BLOCK_ID = 0x7109871a
    private const val APK_SIGNATURE_SCHEME_V3_BLOCK_ID = 0xf05368c0.toInt()
    private const val APK_SIGNATURE_SCHEME_V31_BLOCK_ID = 0x1b93ad61

    fun compare(archive: Set<String>, current: Set<String>): SignatureDecision {
        if (archive.isEmpty() || current.isEmpty()) {
            return SignatureDecision.UNKNOWN
        }
        return if (archive.any { it in current }) {
            SignatureDecision.MATCH
        } else {
            SignatureDecision.MISMATCH
        }
    }

    fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { byte -> "%02x".format(byte) }
    }

    fun hashesFromCertificateBytes(certificates: Iterable<ByteArray>): Set<String> {
        return certificates.map { sha256Hex(it) }.toSet()
    }

    fun hashesFromApkFile(file: File): Set<String> {
        return try {
            val hashes = linkedSetOf<String>()
            hashes += hashesFromSigningBlock(file)
            if (hashes.isEmpty()) {
                hashes += hashesFromJarSignatures(file)
            }
            hashes
        } catch (_: Exception) {
            emptySet()
        }
    }

    private fun hashesFromJarSignatures(file: File): Set<String> {
        val hashes = linkedSetOf<String>()
        val factory = CertificateFactory.getInstance("X.509")
        ZipFile(file).use { zip ->
            val entries = zip.entries()
            while (entries.hasMoreElements()) {
                val entry = entries.nextElement()
                val name = entry.name.uppercase()
                if (!name.startsWith("META-INF/")) {
                    continue
                }
                if (!(name.endsWith(".RSA") || name.endsWith(".DSA") || name.endsWith(".EC"))) {
                    continue
                }
                zip.getInputStream(entry).use { input ->
                    factory.generateCertificates(input).forEach { certificate ->
                        hashes += sha256Hex(certificate.encoded)
                    }
                }
            }
        }
        return hashes
    }

    private fun hashesFromSigningBlock(file: File): Set<String> {
        RandomAccessFile(file, "r").use { input ->
            val fileSize = input.length()
            if (fileSize < 22) {
                return emptySet()
            }
            val eocdOffset = findEocd(input, fileSize) ?: return emptySet()
            val centralDirectoryOffset = readUint32(input, eocdOffset + 16)
            if (centralDirectoryOffset < 32 || centralDirectoryOffset > fileSize) {
                return emptySet()
            }
            val footerOffset = centralDirectoryOffset - 24
            if (footerOffset < 0) {
                return emptySet()
            }
            val magic = ByteArray(16)
            input.seek(centralDirectoryOffset - 16)
            input.readFully(magic)
            if (String(magic, Charsets.US_ASCII) != APK_SIG_BLOCK_MAGIC) {
                return emptySet()
            }
            val blockSize = readUint64(input, footerOffset)
            val blockStart = centralDirectoryOffset - blockSize - 8
            if (blockStart < 0 || blockStart >= footerOffset) {
                return emptySet()
            }
            if (readUint64(input, blockStart) != blockSize) {
                return emptySet()
            }
            val hashes = linkedSetOf<String>()
            var offset = blockStart + 8
            while (offset + 12 <= footerOffset) {
                val pairLength = readUint64(input, offset)
                if (pairLength < 4 || offset + 8 + pairLength > footerOffset) {
                    return emptySet()
                }
                val id = readUint32(input, offset + 8).toInt()
                if (id == APK_SIGNATURE_SCHEME_V2_BLOCK_ID ||
                    id == APK_SIGNATURE_SCHEME_V3_BLOCK_ID ||
                    id == APK_SIGNATURE_SCHEME_V31_BLOCK_ID
                ) {
                    val value = ByteArray((pairLength - 4).toInt())
                    input.seek(offset + 12)
                    input.readFully(value)
                    hashes += hashesFromSchemeBlock(value)
                }
                offset += 8 + pairLength
            }
            return hashes
        }
    }

    private fun hashesFromSchemeBlock(block: ByteArray): Set<String> {
        val hashes = linkedSetOf<String>()
        val signers = lengthPrefixed(block, 0)?.first ?: return emptySet()
        var offset = 0
        while (offset < signers.size) {
            val signer = lengthPrefixed(signers, offset) ?: return hashes
            offset = signer.second
            val signedData = lengthPrefixed(signer.first, 0) ?: continue
            val digests = lengthPrefixed(signedData.first, 0) ?: continue
            val certificates = lengthPrefixed(signedData.first, digests.second) ?: continue
            var certOffset = 0
            while (certOffset < certificates.first.size) {
                val certificate = lengthPrefixed(certificates.first, certOffset) ?: break
                certOffset = certificate.second
                hashes += sha256Hex(certificate.first)
            }
        }
        return hashes
    }

    private fun lengthPrefixed(buffer: ByteArray, offset: Int): Pair<ByteArray, Int>? {
        if (offset < 0 || offset + 4 > buffer.size) {
            return null
        }
        val length = ByteBuffer.wrap(buffer, offset, 4).order(ByteOrder.LITTLE_ENDIAN).int
        if (length < 0 || offset + 4 + length > buffer.size) {
            return null
        }
        val start = offset + 4
        return buffer.copyOfRange(start, start + length) to (start + length)
    }

    private fun findEocd(input: RandomAccessFile, fileSize: Long): Long? {
        val maxComment = 65535
        val minEocd = 22
        val searchStart = maxOf(0, fileSize - minEocd - maxComment)
        var offset = fileSize - minEocd
        while (offset >= searchStart) {
            if (readUint32(input, offset) == 0x06054b50L) {
                val commentLength = readUint16(input, offset + 20)
                if (offset + minEocd + commentLength == fileSize) {
                    return offset
                }
            }
            offset -= 1
        }
        return null
    }

    private fun readUint16(input: RandomAccessFile, offset: Long): Int {
        input.seek(offset)
        val bytes = ByteArray(2)
        input.readFully(bytes)
        return ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).short.toInt() and 0xffff
    }

    private fun readUint32(input: RandomAccessFile, offset: Long): Long {
        input.seek(offset)
        val bytes = ByteArray(4)
        input.readFully(bytes)
        return ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).int.toLong() and 0xffffffffL
    }

    private fun readUint64(input: RandomAccessFile, offset: Long): Long {
        input.seek(offset)
        val bytes = ByteArray(8)
        input.readFully(bytes)
        return ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).long
    }
}
