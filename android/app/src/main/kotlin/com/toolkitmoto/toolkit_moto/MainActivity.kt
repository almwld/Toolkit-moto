package com.toolkitmoto.toolkit_moto

import android.Manifest
import android.content.Intent
import android.provider.Settings
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.ServiceState
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.toolkitmoto/telephony"
    private val requestCodePhoneState = 7301
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSimDiagnostics" -> result.success(readDiagnostics())
                    "getDeviceIdentity" -> result.success(readDeviceIdentity())
                    "getSubscriberId" -> result.success(readSubscriberId())
                    "getInterposerAdapterCatalog" -> result.success(interposerAdapterCatalog())
                    "configureIccidMode" -> configureIccidMode(
                        call.argument<String>("imsiPrefix"),
                        call.argument<String>("deviceMarking"),
                        result
                    )
                    "requestPhoneStatePermission" -> requestPhoneStatePermission(result)
                    "openSimSettings" -> openSettings("android.settings.SIM_SETTINGS", result)
                    "openNetworkSettings" -> openSettings(Settings.ACTION_NETWORK_OPERATOR_SETTINGS, result)
                    "openApnSettings" -> openSettings(Settings.ACTION_APN_SETTINGS, result)
                    "openWirelessSettings" -> openSettings(Settings.ACTION_WIRELESS_SETTINGS, result)
                    "openAirplaneSettings" -> openSettings(Settings.ACTION_AIRPLANE_MODE_SETTINGS, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun readDeviceIdentity(): Map<String, String> {
        return mapOf(
            "manufacturer" to Build.MANUFACTURER.orEmpty().ifBlank { "غير متاح" },
            "brand" to Build.BRAND.orEmpty().ifBlank { "غير متاح" },
            "model" to Build.MODEL.orEmpty().ifBlank { "غير متاح" },
            "device" to Build.DEVICE.orEmpty().ifBlank { "غير متاح" },
            "product" to Build.PRODUCT.orEmpty().ifBlank { "غير متاح" },
            "board" to Build.BOARD.orEmpty().ifBlank { "غير متاح" },
            "hardware" to Build.HARDWARE.orEmpty().ifBlank { "غير متاح" },
            "radioVersion" to runCatching { Build.getRadioVersion().orEmpty() }.getOrDefault("").ifBlank { "غير متاح" },
            "androidVersion" to Build.VERSION.RELEASE.orEmpty().ifBlank { "غير متاح" },
            "sdk" to Build.VERSION.SDK_INT.toString()
        )
    }

    /**
     * No vendor protocol/SDK for the installed interposer has been verified.
     * Reject configuration explicitly rather than guessing APDUs, changing
     * subscriber identity, or reporting a false activation success.
     */
    private fun interposerAdapterCatalog(): List<Map<String, String>> = listOf(
        mapOf(
            "marking" to "ZL8322XBG3",
            "identity" to "USER_REPORTED_MARKING",
            "protocol" to "UNVERIFIED",
            "configure" to "BLOCKED"
        ),
        mapOf(
            "marking" to "*",
            "identity" to "UNRECOGNIZED",
            "protocol" to "UNKNOWN",
            "configure" to "BLOCKED"
        )
    )

    private fun configureIccidMode(
        prefix: String?,
        deviceMarking: String?,
        result: MethodChannel.Result
    ) {
        if (prefix == null || prefix.length != 7 || !prefix.all { it in '0'..'9' }) {
            result.error("INVALID_IMSI_PREFIX", "أدخل سبعة أرقام بالضبط.", null)
            return
        }

        val marking = deviceMarking?.trim()?.uppercase().orEmpty()
        if (marking.isEmpty()) {
            result.error("DEVICE_IDENTITY_REQUIRED", "حدد علامة القطعة قبل اختيار محول الأوامر.", null)
            return
        }

        if (marking == "ZL8322XBG3") {
            result.error(
                "DEVICE_IDENTITY_UNVERIFIED",
                "تم تسجيل ZL8322XBG3 كعلامة أبلغ عنها المستخدم، لكن لم يتم إثبات أنها طراز القطعة الكامل أو تحديد بروتوكولها. لم يُرسل أي أمر.",
                null
            )
            return
        }

        result.error(
            "UNSUPPORTED_DEVICE",
            "لا يوجد محول موثّق لهذه القطعة. لم يُرسل أي أمر ولم تتغير بيانات الشريحة.",
            null
        )
    }

    private fun openSettings(action: String, result: MethodChannel.Result) {
        try {
            val intent = Intent(action)
            if (intent.resolveActivity(packageManager) == null) {
                result.error("SETTINGS_UNAVAILABLE", "لا توجد شاشة إعدادات متاحة لهذا الإجراء على هذا الجهاز.", null)
                return
            }
            startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error("SETTINGS_OPEN_FAILED", error.localizedMessage ?: "تعذر فتح إعدادات النظام.", null)
        }
    }

    private fun hasPhoneStatePermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED

    private fun hasNetworkDiagnosticsPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun requestPhoneStatePermission(result: MethodChannel.Result) {
        if (hasPhoneStatePermission() && hasNetworkDiagnosticsPermission()) {
            result.success(true)
            return
        }
        if (permissionResult != null) {
            result.error("REQUEST_IN_PROGRESS", "A permission request is already active.", null)
            return
        }
        permissionResult = result
        val permissions = mutableListOf(Manifest.permission.READ_PHONE_STATE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !hasNetworkDiagnosticsPermission()
        ) {
            permissions.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        }
        requestPermissions(permissions.toTypedArray(), requestCodePhoneState)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == requestCodePhoneState) {
            val granted = hasPhoneStatePermission() && hasNetworkDiagnosticsPermission()
            permissionResult?.success(granted)
            permissionResult = null
        }
    }

    private fun readSubscriberId(): String? {
        return try {
            val telephony = getSystemService(TELEPHONY_SERVICE) as TelephonyManager
            val subscriptions = getSystemService(TELEPHONY_SUBSCRIPTION_SERVICE) as SubscriptionManager
            val activeSubId = subscriptions.activeSubscriptionInfoList?.firstOrNull()?.subscriptionId
                ?: return null
            telephony.createForSubscriptionId(activeSubId).subscriberId
        } catch (_: SecurityException) {
            null
        } catch (_: Exception) {
            null
        }
    }

    private fun readDiagnostics(): Map<String, Any?> {
        val telephony = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
            ?: return mapOf(
                "available" to false,
                "permissionGranted" to (hasPhoneStatePermission() && hasNetworkDiagnosticsPermission()),
                "error" to "Telephony service is unavailable on this device."
            )

        val simState = runCatching { telephony.simState }.getOrDefault(TelephonyManager.SIM_STATE_UNKNOWN)
        val simPresent = runCatching { telephony.hasIccCard() }.getOrDefault(false)
        val permissionGranted = hasPhoneStatePermission() && hasNetworkDiagnosticsPermission()

        var serviceStateLabel = "يتطلب إذن قراءة حالة الهاتف"
        var dataNetworkTypeLabel = "غير متاح"
        var carrier = "غير متاح"
        var slot: Int? = null
        val carrierPrivileges = runCatching { telephony.hasCarrierPrivileges() }.getOrDefault(false)
        var uiccCardsCount = -1
        var euiccPresent = false
        var physicalSlot: Int? = null
        var uiccInfoAccess = "محجوب بصلاحيات Android"
        val simSlots = mutableListOf<Map<String, Any>>()

        runCatching {
            for (index in 0 until telephony.activeModemCount) {
                val slotState = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    telephony.getSimState(index)
                } else if (index == 0) {
                    telephony.simState
                } else {
                    TelephonyManager.SIM_STATE_UNKNOWN
                }
                val slotHasCard = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    runCatching { telephony.hasIccCard(index) }.getOrDefault(false)
                } else {
                    index == 0 && simPresent
                }
                simSlots.add(mapOf(
                    "slot" to index,
                    "present" to slotHasCard,
                    "state" to simStateLabel(slotState)
                ))
            }
        }

        runCatching {
            val cards = telephony.uiccCardsInfo
            uiccCardsCount = cards.size
            euiccPresent = cards.any { it.isEuicc }
            physicalSlot = cards.firstOrNull()?.slotIndex
            uiccInfoAccess = "متاح جزئياً: معلومات البطاقة الأساسية فقط"
        }.onFailure {
            uiccInfoAccess = "غير متاح لهذا التطبيق أو إصدار النظام"
        }

        if (permissionGranted) {
            dataNetworkTypeLabel = runCatching {
                networkTypeLabel(telephony.dataNetworkType)
            }.getOrDefault("محجوب بصلاحيات Android")
            serviceStateLabel = runCatching {
                when (telephony.serviceState?.state) {
                    ServiceState.STATE_IN_SERVICE -> "مسجل على الشبكة"
                    ServiceState.STATE_OUT_OF_SERVICE -> "خارج الخدمة / غير مسجل"
                    ServiceState.STATE_EMERGENCY_ONLY -> "مكالمات الطوارئ فقط"
                    ServiceState.STATE_POWER_OFF -> "الراديو متوقف"
                    else -> "حالة الشبكة غير معروفة"
                }
            }.getOrDefault("تعذر قراءة حالة الشبكة")

            runCatching {
                val subscriptions = getSystemService(TELEPHONY_SUBSCRIPTION_SERVICE) as SubscriptionManager
                val active = subscriptions.activeSubscriptionInfoList.orEmpty()
                val subscriptionDiagnostics = active.map { info ->
                    val subTelephony = telephony.createForSubscriptionId(info.subscriptionId)
                    val subState = runCatching {
                        when (subTelephony.serviceState?.state) {
                            ServiceState.STATE_IN_SERVICE -> "مسجل على الشبكة"
                            ServiceState.STATE_OUT_OF_SERVICE -> "خارج الخدمة / غير مسجل"
                            ServiceState.STATE_EMERGENCY_ONLY -> "مكالمات الطوارئ فقط"
                            ServiceState.STATE_POWER_OFF -> "الراديو متوقف"
                            else -> "حالة الشبكة غير معروفة"
                        }
                    }.getOrDefault("تعذر قراءة حالة الشبكة")
                    mapOf(
                        "slot" to info.simSlotIndex,
                        "carrier" to (info.carrierName?.toString()?.takeIf { it.isNotBlank() } ?: "غير معروف"),
                        "simState" to simStateLabel(runCatching { subTelephony.simState }.getOrDefault(TelephonyManager.SIM_STATE_UNKNOWN)),
                        "serviceState" to subState,
                        "registeredOperator" to runCatching { subTelephony.networkOperatorName }.getOrDefault(""),
                        "registeredOperatorCode" to runCatching { subTelephony.networkOperator }.getOrDefault(""),
                        "dataNetworkType" to runCatching { networkTypeLabel(subTelephony.dataNetworkType) }.getOrDefault("غير متاح"),
                        "voiceNetworkType" to runCatching { networkTypeLabel(subTelephony.voiceNetworkType) }.getOrDefault("غير متاح"),
                        "roaming" to runCatching { subTelephony.isNetworkRoaming }.getOrDefault(false),
                        "carrierPrivileges" to runCatching { subTelephony.hasCarrierPrivileges() }.getOrDefault(false)
                    )
                }
                val selected = subscriptionDiagnostics.firstOrNull()
                if (selected != null) {
                    carrier = selected["carrier"]?.toString() ?: "غير معروف"
                    slot = selected["slot"] as? Int
                    serviceStateLabel = selected["serviceState"]?.toString() ?: serviceStateLabel
                    dataNetworkTypeLabel = selected["dataNetworkType"]?.toString() ?: dataNetworkTypeLabel
                }
                return@runCatching subscriptionDiagnostics
            }.onSuccess { list ->
                return mapOf(
                    "available" to true,
                    "simPresent" to simPresent,
                    "simSlots" to simSlots,
                    "simState" to simStateLabel(simState),
                    "serviceState" to serviceStateLabel,
                    "dataNetworkType" to dataNetworkTypeLabel,
                    "carrier" to carrier,
                    "slot" to slot,
                    "permissionGranted" to permissionGranted,
                    "carrierPrivileges" to carrierPrivileges,
                    "uiccCardsCount" to uiccCardsCount,
                    "euiccPresent" to euiccPresent,
                    "physicalSlot" to physicalSlot,
                    "uiccInfoAccess" to uiccInfoAccess,
                    "subscriptions" to list,
                    "error" to null
                )
            }
        }

        return mapOf(
            "available" to true,
            "simPresent" to simPresent,
            "simSlots" to simSlots,
            "simState" to simStateLabel(simState),
            "serviceState" to serviceStateLabel,
            "dataNetworkType" to dataNetworkTypeLabel,
            "carrier" to carrier,
            "slot" to slot,
            "permissionGranted" to permissionGranted,
            "carrierPrivileges" to carrierPrivileges,
            "uiccCardsCount" to uiccCardsCount,
            "euiccPresent" to euiccPresent,
            "physicalSlot" to physicalSlot,
            "uiccInfoAccess" to uiccInfoAccess,
            "error" to null
        )
    }

    private fun networkTypeLabel(type: Int): String = when (type) {
        TelephonyManager.NETWORK_TYPE_LTE -> "LTE / 4G"
        TelephonyManager.NETWORK_TYPE_NR -> "NR / 5G"
        TelephonyManager.NETWORK_TYPE_UMTS,
        TelephonyManager.NETWORK_TYPE_HSPA,
        TelephonyManager.NETWORK_TYPE_HSPAP -> "3G"
        TelephonyManager.NETWORK_TYPE_EDGE,
        TelephonyManager.NETWORK_TYPE_GPRS,
        TelephonyManager.NETWORK_TYPE_CDMA,
        TelephonyManager.NETWORK_TYPE_1xRTT -> "2G"
        TelephonyManager.NETWORK_TYPE_UNKNOWN -> "غير معروف"
        else -> "نوع شبكة آخر ($type)"
    }

    private fun simStateLabel(state: Int): String = when (state) {
        TelephonyManager.SIM_STATE_ABSENT -> "لا توجد شريحة"
        TelephonyManager.SIM_STATE_PIN_REQUIRED -> "تتطلب PIN"
        TelephonyManager.SIM_STATE_PUK_REQUIRED -> "تتطلب PUK"
        TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "مقفلة على الشبكة"
        TelephonyManager.SIM_STATE_READY -> "جاهزة"
        TelephonyManager.SIM_STATE_NOT_READY -> "لم تجهز بعد"
        TelephonyManager.SIM_STATE_PERM_DISABLED -> "معطلة نهائياً"
        TelephonyManager.SIM_STATE_CARD_IO_ERROR -> "خطأ في قراءة البطاقة"
        TelephonyManager.SIM_STATE_CARD_RESTRICTED -> "البطاقة مقيّدة"
        else -> "غير معروف"
    }
}
