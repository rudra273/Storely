package com.storely

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * USB (OTG) receipt printers for lib/services/thermal/printer_transport.dart.
 *
 * Methods on "storely/usb_printer":
 *  - list: attached devices that have a bulk OUT endpoint, as
 *    {id: "vendorId:productId", name}.
 *  - requestPermission {id}: true when Storely may use the device.
 *  - write {id, bytes}: sends ESC/POS bytes to the bulk OUT endpoint
 *    (asking for permission first when needed).
 *
 * Errors: NO_USB_HOST, NOT_FOUND (detached), PERMISSION_DENIED, NO_ENDPOINT,
 * OPEN_FAILED, WRITE_FAILED.
 */
class UsbPrinterChannel(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "storely/usb_printer"
        private const val PERMISSION_ACTION = "com.storely.USB_PRINTER_PERMISSION"
        private const val CHUNK_BYTES = 4096
        private const val TIMEOUT_MS = 5000
    }

    private val channel = MethodChannel(messenger, CHANNEL)
    private val usb = context.getSystemService(Context.USB_SERVICE) as? UsbManager
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val requestCodes = AtomicInteger(0)

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val manager = usb
        if (manager == null) {
            result.error("NO_USB_HOST", "USB host is not supported", null)
            return
        }
        when (call.method) {
            "list" -> result.success(
                manager.deviceList.values
                    .filter { bulkOut(it) != null }
                    .map { mapOf("id" to idOf(it), "name" to nameOf(it)) }
            )
            "requestPermission" -> {
                val device = find(manager, call) ?: return notFound(result)
                withPermission(manager, device) { granted -> result.success(granted) }
            }
            "write" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("WRITE_FAILED", "No bytes", null)
                    return
                }
                val device = find(manager, call) ?: return notFound(result)
                withPermission(manager, device) { granted ->
                    if (!granted) {
                        result.error("PERMISSION_DENIED", "USB permission denied", null)
                    } else {
                        worker.execute {
                            val error = write(manager, device, bytes)
                            main.post {
                                if (error == null) {
                                    result.success(null)
                                } else {
                                    result.error(error, "USB write failed", null)
                                }
                            }
                        }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun idOf(device: UsbDevice) = "${device.vendorId}:${device.productId}"

    private fun nameOf(device: UsbDevice): String {
        val name = try {
            device.productName ?: device.manufacturerName
        } catch (_: SecurityException) {
            null
        }
        return name?.trim()?.takeIf { it.isNotEmpty() }
            ?: "USB printer %04X:%04X".format(device.vendorId, device.productId)
    }

    private fun find(manager: UsbManager, call: MethodCall): UsbDevice? {
        val id = call.argument<String>("id") ?: return null
        return manager.deviceList.values.firstOrNull { idOf(it) == id }
    }

    private fun notFound(result: MethodChannel.Result) =
        result.error("NOT_FOUND", "USB printer not attached", null)

    /** The printer-class interface's bulk OUT endpoint, else any bulk OUT. */
    private fun bulkOut(device: UsbDevice): Pair<UsbInterface, UsbEndpoint>? {
        var fallback: Pair<UsbInterface, UsbEndpoint>? = null
        for (i in 0 until device.interfaceCount) {
            val iface = device.getInterface(i)
            for (e in 0 until iface.endpointCount) {
                val endpoint = iface.getEndpoint(e)
                if (endpoint.type != UsbConstants.USB_ENDPOINT_XFER_BULK ||
                    endpoint.direction != UsbConstants.USB_DIR_OUT
                ) continue
                if (iface.interfaceClass == UsbConstants.USB_CLASS_PRINTER) {
                    return iface to endpoint
                }
                if (fallback == null) fallback = iface to endpoint
            }
        }
        return fallback
    }

    private fun withPermission(
        manager: UsbManager,
        device: UsbDevice,
        done: (Boolean) -> Unit,
    ) {
        if (manager.hasPermission(device)) {
            done(true)
            return
        }
        val code = requestCodes.incrementAndGet()
        val action = "$PERMISSION_ACTION.$code"
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                try {
                    context.unregisterReceiver(this)
                } catch (_: IllegalArgumentException) {
                }
                done(intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false))
            }
        }
        val filter = IntentFilter(action)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            context.registerReceiver(receiver, filter)
        }
        // The system adds the device and the grant to this intent, so it must
        // be mutable on Android 12+; it names our package so it stays private.
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val intent = Intent(action).setPackage(context.packageName)
        manager.requestPermission(device, PendingIntent.getBroadcast(context, code, intent, flags))
    }

    /** Null when every byte was sent, else the error code. */
    private fun write(manager: UsbManager, device: UsbDevice, bytes: ByteArray): String? {
        val (iface, endpoint) = bulkOut(device) ?: return "NO_ENDPOINT"
        val connection = manager.openDevice(device) ?: return "OPEN_FAILED"
        try {
            if (!connection.claimInterface(iface, true)) return "OPEN_FAILED"
            var offset = 0
            while (offset < bytes.size) {
                val length = minOf(CHUNK_BYTES, bytes.size - offset)
                val sent = connection.bulkTransfer(endpoint, bytes, offset, length, TIMEOUT_MS)
                if (sent <= 0) {
                    val attached = manager.deviceList.values.any { idOf(it) == idOf(device) }
                    return if (attached) "WRITE_FAILED" else "NOT_FOUND"
                }
                offset += sent
            }
            return null
        } finally {
            connection.releaseInterface(iface)
            connection.close()
        }
    }
}
