package dev.local.reflection_app

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal class DraftFile(private val directory: File, name: String = "draft") {
    private val target = File(directory, "$name.v1")
    private val pending = File(directory, "$name.tmp")
    private val alias = "$name.aes.v1"
    private val transformation = "AES/GCM/NoPadding"

    fun read(): String? {
        if (!target.exists()) return null
        val bytes = target.readBytes()
        val cipher = Cipher.getInstance(transformation)
        cipher.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, bytes, 0, 12))
        return cipher.doFinal(bytes, 12, bytes.size - 12).toString(Charsets.UTF_8)
    }

    fun write(value: String) {
        val cipher = Cipher.getInstance(transformation)
        cipher.init(Cipher.ENCRYPT_MODE, key(true))
        check(cipher.iv.size == 12)
        try {
            FileOutputStream(pending).use { output ->
                output.write(cipher.iv)
                output.write(cipher.doFinal(value.toByteArray(Charsets.UTF_8)))
                output.fd.sync()
            }
            Os.rename(pending.path, target.path)
            syncDirectory()
        } finally {
            pending.delete()
        }
    }

    fun clear() {
        if (target.exists()) Os.remove(target.path)
        if (pending.exists()) Os.remove(pending.path)
        syncDirectory()
    }

    private fun key(create: Boolean): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(alias, null) as SecretKey?
        if (existing != null) return existing
        check(create && !target.exists())
        val spec = KeyGenParameterSpec.Builder(
            alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            .apply { init(spec) }.generateKey()
    }

    private fun syncDirectory() {
        val descriptor = Os.open(directory.path, OsConstants.O_RDONLY, 0)
        try {
            Os.fsync(descriptor)
        } finally {
            Os.close(descriptor)
        }
    }
}
