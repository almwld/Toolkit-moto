package com.toolkitmoto.app

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import android.telephony.euicc.EuiccManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.toolkitmoto/telephony"
    private val requestPhoneStateCode = 7412
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSimDiagnostics" -> result.success(readDiagnostics())
                    "requestPhoneStatePermission" -> requestPhoneStatePermission(result)
                    "openSimSettings" -> openSettings(
                        result,
                        Settings.ACTION_SIM_CARD_SETTINGS,
                        Settings.ACTION_WIRELESS_SETTINGS
                    )
                    "openNetworkSettings" -> openSettings(
                        result,
                        Settings.ACTION_NETWORK_OPERATOR_SETTINGS,
                        Settings.ACTION_WIRELESS_SETTINGS
                    )
                    "openApnSettings" -> openSettings(
                        result,
                        Settings.ACTION_APN_SETTINGS,
                        Settings.ACTION_WIRELESS_SETTINGS
                    )
                    "openAirplaneSettings" -> openSettings(
                        result,
                        Settings.ACTION_AIRPLANE_MODE_SETTINGS,
                        Settings.ACTION_WIRELESS_SETTINGS
                    )
                    "openWirelessSettings" -> openSettings(
                        result,
                        Settings.ACTION_WIRELESS_SETTINGS
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestPhoneStatePermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_PENDING", "A permission request is already pending.", null)
            return
        }
        pendingPermissionResult = result
        requestPermissions(arrayOf(Manifest.permission.READ_PHONE_STATE), requestPhoneStateCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == requestPhoneStateCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun openSettings(
        result: MethodChannel.Result,
        primaryAction: String,
        fallbackAction: String? = null
    ) {
        try {
            startActivity(Intent(primaryAction))
            result.success(true)
        } catch (_: ActivityNotFoundException) {
            if (fallbackAction == null) {
                result.error("SETTINGS_UNAVAILABLE", "This Android settings page is unavailable.", null)
                return
            }
            try {
                startActivity(Intent(fallbackAction))
                result.success(true)
            } catch (error: Exception) {
                result.error("SETTINGS_UNAVAILABLE", error.message, null)
            }
        } catch (error: Exception) {
            result.error("SETTINGS_ERROR", error.message, null)
        }
    }

    private fun readDiagnostics(): Map<String, Any?> {
        val permissionGranted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED

        if (!permissionGranted) {
            return mapOf(
                "available" to true,
                "simPresent" to false,
                "simState" to "يلزم إذن حالة الهاتف",
                "serviceState" to "يلزم إذن حالة الهاتف",
                "dataNetworkType" to "غير متاح",
                "carrier" to "غير متاح",
                "slot" to null,
                "permissionGranted" to false,
                "carrierPrivileges" to false,
                "uiccCardsCount" to -1,
                "euiccPresent" to false,
                "uiccInfoAccess" to "يتطلب صلاحية نظام محمية",
                "simSlots" to emptyList<Map<String, Any>>(),
                "subscriptions" to emptyList<Map<String, Any>>()
            )
        }

        return try {
            val telephony = getSystemService(TELEPHONY_SERVICE) as TelephonyManager
            val subscriptionManager = getSystemService(TELEPHONY_SUBSCRIPTION_SERVICE) as SubscriptionManager
            val activeSubscriptions = subscriptionManager.activeSubscriptionInfoList.orEmpty()

            val slots = (0 until telephony.phoneCount.coerceAtLeast(1)).map { slot ->
                val state = runCatching { telephony.getSimState(slot) }
                    .getOrDefault(TelephonyManager.SIM_STATE_UNKNOWN)
                mapOf(
                    "slot" to slot,
                    "present" to (state != TelephonyManager.SIM_STATE_ABSENT &&
                        state != TelephonyManager.SIM_STATE_UNKNOWN),
                    "state" to simStateLabel(state)
                )
            }

            val subscriptions = activeSubscriptions.map { info ->
                val manager = telephony.createForSubscriptionId(info.subscriptionId)
                val serviceState = runCatching { manager.serviceState?.state }
                    .getOrNull()
                mapOf(
                    "slot" to info.simSlotIndex,
                    "carrier" to (info.carrierName?.toString() ?: manager.simOperatorName.orEmpty()),
                    "simState" to simStateLabel(manager.simState),
                    "serviceState" to serviceStateLabel(serviceState),
                    "registeredOperator" to manager.networkOperatorName.orEmpty(),
                    "registeredOperatorCode" to manager.networkOperator.orEmpty(),
                    "dataNetworkType" to networkTypeLabel(manager.dataNetworkType),
                    "voiceNetworkType" to networkTypeLabel(manager.voiceNetworkType),
                    "roaming" to manager.isNetworkRoaming,
                    "carrierPrivileges" to manager.hasCarrierPrivileges()
                )
            }

            val primary = activeSubscriptions.firstOrNull()?.let {
                telephony.createForSubscriptionId(it.subscriptionId)
            } ?: telephony
            val simState = primary.simState
            val serviceState = runCatching { primary.serviceState?.state }.getOrNull()
            val euiccPresent = runCatching {
                (getSystemService(EUICC_SERVICE) as? EuiccManager)?.isEnabled == true
            }.getOrDefault(false)

            mapOf(
                "available" to true,
                "simPresent" to slots.any { it["present"] == true },
                "simState" to simStateLabel(simState),
                "serviceState" to serviceStateLabel(serviceState),
                "dataNetworkType" to networkTypeLabel(primary.dataNetworkType),
                "carrier" to (primary.simOperatorName ?: primary.networkOperatorName).orEmpty(),
                "slot" to activeSubscriptions.firstOrNull()?.simSlotIndex,
                "permissionGranted" to true,
                "carrierPrivileges" to primary.hasCarrierPrivileges(),
                "uiccCardsCount" to -1,
                "euiccPresent" to euiccPresent,
                "uiccInfoAccess" to "تفاصيل UICC محمية بصلاحية النظام",
                "simSlots" to slots,
                "subscriptions" to subscriptions
            )
        } catch (error: SecurityException) {
            mapOf(
                "available" to false,
                "simPresent" to false,
                "simState" to "رفض Android الوصول",
                "serviceState" to "غير متاح",
                "dataNetworkType" to "غير متاح",
                "carrier" to "غير متاح",
                "slot" to null,
                "permissionGranted" to true,
                "carrierPrivileges" to false,
                "uiccCardsCount" to -1,
                "euiccPresent" to false,
                "uiccInfoAccess" to "غير متاح",
                "simSlots" to emptyList<Map<String, Any>>(),
                "subscriptions" to emptyList<Map<String, Any>>(),
                "error" to (error.message ?: "Android denied telephony access")
            )
        } catch (error: Exception) {
            mapOf(
                "available" to false,
                "simPresent" to false,
                "simState" to "تعذر قراءة الحالة",
                "serviceState" to "غير متاح",
                "dataNetworkType" to "غير متاح",
                "carrier" to "غير متاح",
                "slot" to null,
                "permissionGranted" to true,
                "carrierPrivileges" to false,
                "uiccCardsCount" to -1,
                "euiccPresent" to false,
                "uiccInfoAccess" to "غير متاح",
                "simSlots" to emptyList<Map<String, Any>>(),
                "subscriptions" to emptyList<Map<String, Any>>(),
                "error" to (error.message ?: error.javaClass.simpleName)
            )
        }
    }

    private fun simStateLabel(state: Int): String = when (state) {
        TelephonyManager.SIM_STATE_ABSENT -> "لا توجد شريحة"
        TelephonyManager.SIM_STATE_PIN_REQUIRED -> "تتطلب PIN"
        TelephonyManager.SIM_STATE_PUK_REQUIRED -> "تتطلب PUK"
        TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "مقفلة على الشبكة"
        TelephonyManager.SIM_STATE_READY -> "جاهزة"
        TelephonyManager.SIM_STATE_NOT_READY -> "غير جاهزة"
        TelephonyManager.SIM_STATE_PERM_DISABLED -> "معطلة نهائياً"
        TelephonyManager.SIM_STATE_CARD_IO_ERROR -> "خطأ في قراءة البطاقة"
        TelephonyManager.SIM_STATE_CARD_RESTRICTED -> "البطاقة مقيّدة"
        else -> "غير معروف ($state)"
    }

    private fun serviceStateLabel(state: Int?): String = when (state) {
        TelephonyManager.SIM_STATE_UNKNOWN -> "غير معروف"
        0 -> "مسجل على الشبكة"
        1 -> "خارج الخدمة"
        2 -> "مسموح بالطوارئ فقط"
        3 -> "الراديو متوقف"
        else -> "غير متاح"
    }

    private fun networkTypeLabel(type: Int): String = when (type) {
        TelephonyManager.NETWORK_TYPE_GPRS -> "GPRS"
        TelephonyManager.NETWORK_TYPE_EDGE -> "EDGE"
        TelephonyManager.NETWORK_TYPE_UMTS -> "UMTS"
        TelephonyManager.NETWORK_TYPE_CDMA -> "CDMA"
        TelephonyManager.NETWORK_TYPE_EVDO_0 -> "EVDO"
        TelephonyManager.NETWORK_TYPE_1xRTT -> "1xRTT"
        TelephonyManager.NETWORK_TYPE_HSDPA -> "HSDPA"
        TelephonyManager.NETWORK_TYPE_HSUPA -> "HSUPA"
        TelephonyManager.NETWORK_TYPE_HSPA -> "HSPA"
        TelephonyManager.NETWORK_TYPE_IDEN -> "iDEN"
        TelephonyManager.NETWORK_TYPE_LTE -> "LTE"
        TelephonyManager.NETWORK_TYPE_EHRPD -> "eHRPD"
        TelephonyManager.NETWORK_TYPE_HSPAP -> "HSPA+"
        TelephonyManager.NETWORK_TYPE_GSM -> "GSM"
        TelephonyManager.NETWORK_TYPE_TD_SCDMA -> "TD-SCDMA"
        TelephonyManager.NETWORK_TYPE_IWLAN -> "IWLAN"
        TelephonyManager.NETWORK_TYPE_NR -> "5G NR"
        else -> "غير معروف ($type)"
    }
}
