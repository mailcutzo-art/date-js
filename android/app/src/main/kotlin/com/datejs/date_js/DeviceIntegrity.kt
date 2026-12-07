package com.datejs.date_js

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.Debug
import java.io.File
import java.net.InetSocketAddress
import java.net.Socket

/**
 * Signals that the app runs somewhere it should not: an emulator, a rooted phone, under a
 * debugger, or with a hooking framework loaded. Each is a heuristic; the server sees the same
 * flags (X-Device-Integrity) and decides. A determined attacker can hide from on-device
 * checks, so production should add Play Integrity attestation verified on the server.
 */
object DeviceIntegrity {
    fun check(context: Context): Map<String, Boolean> = mapOf(
        "emulator" to safely { isEmulator() },
        "compromised" to safely { isRooted() },
        "debugger" to safely { isDebugged(context) },
        "hooked" to safely { isHooked() },
    )

    private fun safely(check: () -> Boolean): Boolean = try {
        check()
    } catch (e: Exception) {
        false
    }

    private fun isEmulator(): Boolean {
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val product = Build.PRODUCT.lowercase()
        val hardware = Build.HARDWARE.lowercase()
        val manufacturer = Build.MANUFACTURER.lowercase()
        return fingerprint.startsWith("generic") ||
            fingerprint.contains("emulator") ||
            fingerprint.contains("/sdk_gphone") ||
            model.contains("google_sdk") ||
            model.contains("emulator") ||
            model.contains("android sdk built for") ||
            model.startsWith("sdk_gphone") ||
            manufacturer.contains("genymotion") ||
            hardware in setOf("goldfish", "ranchu", "vbox86") ||
            hardware.contains("nox") ||
            product in setOf("sdk", "google_sdk", "sdk_x86", "sdk_google", "vbox86p") ||
            product.startsWith("sdk_gphone") ||
            product.contains("emulator") ||
            product.contains("simulator") ||
            (Build.BRAND.startsWith("generic") && Build.DEVICE.startsWith("generic")) ||
            listOf(
                "/dev/socket/qemud",
                "/dev/qemu_pipe",
                "/system/lib/libc_malloc_debug_qemu.so",
                "/sys/qemu_trace",
                "/system/bin/qemu-props",
            ).any { File(it).exists() }
    }

    private fun isRooted(): Boolean {
        if (Build.TAGS?.contains("test-keys") == true) return true
        val paths = listOf(
            "/system/app/Superuser.apk",
            "/sbin/su",
            "/system/bin/su",
            "/system/xbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/system/sd/xbin/su",
            "/system/bin/failsafe/su",
            "/data/local/su",
            "/su/bin/su",
            "/sbin/.magisk",
            "/data/adb/magisk",
            "/data/adb/modules",
            "/cache/.disable_magisk",
        )
        return paths.any { File(it).exists() }
    }

    private fun isDebugged(context: Context): Boolean =
        Debug.isDebuggerConnected() ||
            Debug.waitingForDebugger() ||
            (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

    private fun isHooked(): Boolean {
        val markers = listOf("frida", "gadget", "xposed", "lsposed", "substrate", "edxp")
        val maps = File("/proc/self/maps")
        if (maps.canRead()) {
            val loaded = maps.readText().lowercase()
            if (markers.any { loaded.contains(it) }) return true
        }
        val xposed = try {
            Class.forName("de.robv.android.xposed.XposedBridge")
            true
        } catch (e: ClassNotFoundException) {
            false
        }
        if (xposed) return true
        // frida-server's default port.
        return try {
            Socket().use { it.connect(InetSocketAddress("127.0.0.1", 27042), 150) }
            true
        } catch (e: Exception) {
            false
        }
    }
}
