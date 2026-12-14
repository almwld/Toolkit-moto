package com.toolkitmoto.toolkit_moto

import android.Manifest
import android.content.Intent
import android.provider.Settings
import android.content.pm.PackageManager
import android.content.pm.PackageInfo
import android.content.ActivityNotFoundException
import android.content.ComponentName
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.TimeUnit
import android.os.Build
import android.telephony.ServiceState
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.toolkitmoto/telephony"
    private val diagnosticsChannelName = "com.almwld.toolkit_moto/diagnostics"
    private val requestCodePhoneState = 7301
    private val requestCodeNetworkLocation = 7302
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, diagnosticsChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "probeSimSubscription" -> result.success(probeSimSubscription(call.argument<Int>("preferredSlotIndex")))
                    "probeNetworkRegistration" -> result.success(probeNetworkRegistration(call.argument<Int>("subscriptionId")))
                    "probeStkAvailability" -> result.success(probeStkAvailability())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSimDiagnostics" -> result.success(readDiagnostics())
                    "getDeviceIdentity" -> result.success(readDeviceIdentity())
                    "getPlatformCapabilities" -> result.success(readPlatformCapabilities())
                    "getPermissionInventory" -> result.success(readPermissionInventory())
                    "requestRootAccessStatus" -> result.success(requestRootAccessStatus())
                    "getSubscriberId" -> result.success(readSubscriberId())
                    "getInterposerAdapterCatalog" -> result.success(interposerAdapterCatalog())
                    "configureIccidMode" -> configureIccidMode(
                        call.argument<String>("imsiPrefix"),
                        call.argument<String>("deviceMarking"),
                        result
                    )
                    "requestPhoneStatePermission" -> requestPhoneStatePermission(result)
                    "requestNetworkDiagnosticsPermission" -> requestNetworkDiagnosticsPermission(result)
                    "openAppDetailsSettings" -> openAppDetailsSettings(result)
                    "openSimSettings", "openDualSimSettings" -> openSettingsWithFallback(
                        listOf("android.settings.SIM_SETTINGS", Settings.ACTION_WIRELESS_SETTINGS),
                        result
                    )
                    "openNetworkSettings" -> openSettings(Settings.ACTION_NETWORK_OPERATOR_SETTINGS, result)
                    "openApnSettings" -> openApnSettings(call.argument<Int>("subscriptionId"), result)
                    "openImsSettings" -> openSettingsWithFallback(
                        // There is no public universal IMS screen. Try the SIM preferences page
                        // first; Motorola commonly places VoLTE/4G Calling under the SIM entry.
                        listOf("android.settings.SIM_SETTINGS", Settings.ACTION_WIRELESS_SETTINGS),
                        result
                    )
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
     * Ask the installed root manager to authorize a harmless identity check.
     * This does not grant root by itself and executes no caller-supplied command.
     */
    private fun requestRootAccessStatus(): Map<String, Any?> {
        val isDeviceOwner = runCatching {
            val dpm = getSystemService(DEVICE_POLICY_SERVICE) as android.app.admin.DevicePolicyManager
            dpm.isDeviceOwnerApp(packageName)
        }.getOrDefault(false)

        val rootCheck = runCatching {
            val process = ProcessBuilder("su", "-c", "id")
                .redirectErrorStream(true)
                .start()
            val completed = process.waitFor(3, TimeUnit.SECONDS)
            if (!completed) {
                process.destroyForcibly()
                "timeout"
            } else {
                val output = process.inputStream.bufferedReader().use { it.readText() }.trim()
                if (process.exitValue() == 0 && output.contains("uid=0")) "granted"
                else if (output.isNotBlank()) "denied"
                else "not_granted"
            }
        }.getOrElse { error ->
            if (error is java.io.IOException) "root_manager_not_found" else "check_failed"
        }

        return mapOf(
            "rootStatus" to rootCheck,
            "isDeviceOwner" to isDeviceOwner,
            "rootWasRequestedByUser" to true,
            "systemFileEditingAvailable" to (rootCheck == "granted"),
            "note" to "This check only verifies an existing user-authorized root grant; it does not unlock or root the device."
        )
    }

    /**
     * Reports the capabilities available to an ordinary installed app on this
     * Android build. A false value is not worked around with hidden APIs.
     */
    private fun readPermissionInventory(): Map<String, Any?> {
        val telephony = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
        val notificationPermission = if (Build.VERSION.SDK_INT >= 33) {
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else true
        val isDeviceOwner = runCatching {
            (getSystemService(DEVICE_POLICY_SERVICE) as android.app.admin.DevicePolicyManager)
                .isDeviceOwnerApp(packageName)
        }.getOrDefault(false)
        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "phoneStateGranted" to hasPhoneStatePermission(),
            "coarseLocationGranted" to hasNetworkDiagnosticsPermission(),
            "fineLocationGranted" to (Build.VERSION.SDK_INT < 23 || checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED),
            "notificationsApplicable" to (Build.VERSION.SDK_INT >= 33),
            "notificationsGranted" to notificationPermission,
            "apnWriteGranted" to (Build.VERSION.SDK_INT >= 23 && checkSelfPermission("android.permission.WRITE_APN_SETTINGS") == PackageManager.PERMISSION_GRANTED),
            "carrierPrivileges" to runCatching { telephony?.hasCarrierPrivileges() == true }.getOrDefault(false),
            "deviceOwner" to isDeviceOwner,
            "hasTelephony" to packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY),
            "rootRequired" to false,
            "rootAvailable" to false
        )
    }

    private fun readPlatformCapabilities(): Map<String, Any?> {
        val telephony = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
        val hasCarrierPrivileges = runCatching {
            telephony?.hasCarrierPrivileges() == true
        }.getOrDefault(false)
        val canWriteApn = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            checkSelfPermission("android.permission.WRITE_APN_SETTINGS") ==
                PackageManager.PERMISSION_GRANTED
        val simSettingsAvailable = Intent("android.settings.SIM_SETTINGS")
            .resolveActivity(packageManager) != null
        val apnSettingsAvailable = Intent(Settings.ACTION_APN_SETTINGS)
            .resolveActivity(packageManager) != null
        val networkSettingsAvailable = Intent(Settings.ACTION_WIRELESS_SETTINGS)
            .resolveActivity(packageManager) != null

        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "androidRelease" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "hasTelephonyFeature" to packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY),
            "hasSubscriptionService" to (getSystemService(TELEPHONY_SUBSCRIPTION_SERVICE) != null),
            "hasCarrierPrivileges" to hasCarrierPrivileges,
            "canWriteApnSettings" to canWriteApn,
            "canModifyRadioConfiguration" to false,
            "canWriteSubscriberIdentity" to false,
            "canAccessVendorImsPrivilegedApi" to false,
            "simSettingsActivityAvailable" to simSettingsAvailable,
            "apnSettingsActivityAvailable" to apnSettingsAvailable,
            "wirelessSettingsActivityAvailable" to networkSettingsAvailable,
            "privilegedActionsRequireSystemOrCarrierAuthorization" to true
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

    private fun openApnSettings(subscriptionId: Int?, result: MethodChannel.Result) {
        val intent = Intent(Settings.ACTION_APN_SETTINGS)
        if (subscriptionId != null && subscriptionId >= 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            intent.putExtra(SubscriptionManager.EXTRA_SUBSCRIPTION_INDEX, subscriptionId)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val slotIndex = SubscriptionManager.getSlotIndex(subscriptionId)
                if (slotIndex >= 0) {
                    intent.putExtra(SubscriptionManager.EXTRA_SLOT_INDEX, slotIndex)
                }
            }
        }
        try {
            if (intent.resolveActivity(packageManager) == null) {
                result.error("SETTINGS_UNAVAILABLE", "لا توجد شاشة APN متاحة على هذا الجهاز.", null)
                return
            }
            startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error("SETTINGS_OPEN_FAILED", error.localizedMessage ?: "تعذر فتح إعدادات APN.", null)
        }
    }

    private fun openSettingsWithFallback(actions: List<String>, result: MethodChannel.Result) {
        try {
            val selected = actions.firstNotNullOfOrNull { action ->
                Intent(action).takeIf { it.resolveActivity(packageManager) != null }
            }
            if (selected == null) {
                result.error("SETTINGS_UNAVAILABLE", "لا توجد شاشة إعدادات متوافقة لهذا الإجراء على هذا الجهاز.", null)
                return
            }
            startActivity(selected)
            result.success(true)
        } catch (error: Exception) {
            result.error("SETTINGS_OPEN_FAILED", error.localizedMessage ?: "تعذر فتح إعدادات النظام.", null)
        }
    }

    private fun openSettings(action: String, result: MethodChannel.Result) {
        openSettingsWithFallback(listOf(action), result)
    }

    private fun openAppDetailsSettings(result: MethodChannel.Result) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = android.net.Uri.fromParts("package", packageName, null)
        }
        try {
            startActivity(intent)
            result.success(true)
        } catch (error: Exception) {
            result.error("SETTINGS_OPEN_FAILED", error.localizedMessage ?: "تعذر فتح إعدادات التطبيق.", null)
        }
    }

    private fun hasPhoneStatePermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED

    private fun hasNetworkDiagnosticsPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun requestPhoneStatePermission(result: MethodChannel.Result) {
        if (hasPhoneStatePermission()) {
            result.success(true)
            return
        }
        if (permissionResult != null) {
            result.error("REQUEST_IN_PROGRESS", "A permission request is already active.", null)
            return
        }
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.READ_PHONE_STATE), requestCodePhoneState)
    }

    private fun requestNetworkDiagnosticsPermission(result: MethodChannel.Result) {
        if (hasNetworkDiagnosticsPermission()) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success(true)
            return
        }
        if (permissionResult != null) {
            result.error("REQUEST_IN_PROGRESS", "A permission request is already active.", null)
            return
        }
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), requestCodeNetworkLocation)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            requestCodePhoneState -> permissionResult?.success(hasPhoneStatePermission())
            requestCodeNetworkLocation -> permissionResult?.success(hasNetworkDiagnosticsPermission())
            else -> return
        }
        permissionResult = null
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
        val permissionGranted = hasPhoneStatePermission()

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
                val slotHasCard = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    runCatching {
                        telephony.uiccCardsInfo.any { it.slotIndex == index }
                    }.getOrElse {
                        slotState != TelephonyManager.SIM_STATE_ABSENT &&
                            slotState != TelephonyManager.SIM_STATE_UNKNOWN
                    }
                } else {
                    index == 0 && runCatching { telephony.hasIccCard() }.getOrDefault(simPresent)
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
                        "subscriptionId" to info.subscriptionId,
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


    private fun diagnosticTimestamp(): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        formatter.timeZone = TimeZone.getTimeZone("UTC")
        return formatter.format(Date())
    }

    private fun probeSimSubscription(preferredSlotIndex: Int?): Map<String, Any?> {
        if (!hasPhoneStatePermission()) return mapOf(
            "availability" to "permissionDenied",
            "slotIndex" to preferredSlotIndex,
            "targetDeviceModel" to Build.MODEL,
            "usesUsbOtg" to false,
            "notes" to "READ_PHONE_STATE غير ممنوح وقت الفحص."
        )

        val tm = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
            ?: return mapOf("availability" to "unavailable", "notes" to "TelephonyManager غير متاح.")
        val sm = getSystemService(TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
        var subscriptionError: String? = null
        val active = try {
            sm?.activeSubscriptionInfoList.orEmpty()
        } catch (e: SecurityException) {
            subscriptionError = "SubscriptionManager محجوب: ${e.message ?: "SecurityException"}"
            emptyList()
        } catch (e: RuntimeException) {
            subscriptionError = "تعذر تعداد الاشتراكات: ${e.message ?: e.javaClass.simpleName}"
            emptyList()
        }
        val chosen = if (preferredSlotIndex != null) {
            active.firstOrNull { it.simSlotIndex == preferredSlotIndex }
        } else active.firstOrNull()
        val slot = preferredSlotIndex ?: chosen?.simSlotIndex ?: 0
        val simState = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) tm.getSimState(slot) else tm.simState
        } catch (e: SecurityException) {
            return mapOf("availability" to "permissionDenied", "slotIndex" to slot,
                "targetDeviceModel" to Build.MODEL, "usesUsbOtg" to false,
                "notes" to "قراءة SIM_STATE محجوبة: ${e.message}")
        } catch (e: Exception) {
            TelephonyManager.SIM_STATE_UNKNOWN
        }
        val slots = mutableListOf<Map<String, Any?>>()
        val slotCount = try { tm.activeModemCount.coerceAtLeast(1) } catch (_: Exception) { 1 }
        for (index in 0 until slotCount) {
            val state = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) tm.getSimState(index) else tm.simState
            } catch (_: Exception) { TelephonyManager.SIM_STATE_UNKNOWN }
            slots.add(mapOf("slotIndex" to index, "simStateRaw" to state,
                "simStateLabel" to mapSimStateLabel(state)))
        }
        return mapOf(
            "availability" to if (subscriptionError == null) "available" else "partiallyAvailable",
            "capturedAtUtc" to diagnosticTimestamp(),
            "slotIndex" to slot,
            "subscriptionId" to chosen?.subscriptionId,
            "activeSubscriptionCount" to active.size,
            "simStateRaw" to simState,
            "simStateLabel" to mapSimStateLabel(simState),
            "carrierNameFromSim" to chosen?.carrierName?.toString(),
            "countryIsoFromSim" to chosen?.countryIso,
            "targetDeviceModel" to Build.MODEL,
            "usesUsbOtg" to false,
            "slots" to slots,
            "notes" to (subscriptionError ?: "قراءة من SubscriptionManager وTelephonyManager.")
        )
    }

    private fun probeNetworkRegistration(subscriptionId: Int?): Map<String, Any?> {
        val capturedAt = diagnosticTimestamp()
        if (!hasPhoneStatePermission()) return mapOf(
            "availability" to "permissionDenied",
            "capturedAtUtc" to capturedAt,
            "isRegisteredOnNetwork" to null,
            "notes" to "READ_PHONE_STATE غير ممنوح وقت الفحص."
        )
        val base = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
            ?: return mapOf("availability" to "unavailable", "capturedAtUtc" to capturedAt,
                "isRegisteredOnNetwork" to null, "notes" to "TelephonyManager غير متاح.")
        val tm = try {
            if (subscriptionId != null && subscriptionId >= 0)
                base.createForSubscriptionId(subscriptionId) else base
        } catch (e: Exception) {
            return mapOf("availability" to "unavailable", "capturedAtUtc" to capturedAt,
                "isRegisteredOnNetwork" to null, "notes" to "تعذر إنشاء TelephonyManager للاشتراك: ${e.message}")
        }
        var serviceStateRaw: Int? = null
        var serviceStateLabel = "غير متاح"
        var serviceStateError: String? = null
        try {
            val state = tm.serviceState?.state
            serviceStateRaw = state
            serviceStateLabel = when (state) {
                ServiceState.STATE_IN_SERVICE -> "IN_SERVICE"
                ServiceState.STATE_OUT_OF_SERVICE -> "OUT_OF_SERVICE"
                ServiceState.STATE_EMERGENCY_ONLY -> "EMERGENCY_ONLY"
                ServiceState.STATE_POWER_OFF -> "POWER_OFF"
                else -> "UNKNOWN"
            }
        } catch (e: SecurityException) {
            serviceStateError = "قراءة ServiceState محجوبة: ${e.message}"
        } catch (e: Exception) {
            serviceStateError = "تعذر قراءة ServiceState: ${e.message}"
        }
        val dataState = try { tm.dataState } catch (_: Exception) { TelephonyManager.DATA_DISCONNECTED }
        val operator = try { tm.networkOperator } catch (_: Exception) { null }
        val operatorName = try { tm.networkOperatorName } catch (_: Exception) { null }
        val countryIso = try { tm.networkCountryIso } catch (_: Exception) { null }
        val networkType = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) tm.dataNetworkType else tm.networkType
        } catch (_: SecurityException) { -1 } catch (_: Exception) { -1 }
        val registered = serviceStateRaw == ServiceState.STATE_IN_SERVICE
        return mapOf(
            "availability" to if (serviceStateRaw != null) "available" else "partiallyAvailable",
            "capturedAtUtc" to capturedAt,
            "subscriptionId" to subscriptionId,
            "operatorName" to operatorName,
            "operatorNumericMccMnc" to operator,
            "networkCountryIso" to countryIso,
            "networkTypeRaw" to networkType,
            "networkTypeLabel" to if (networkType >= 0) networkTypeLabel(networkType) else "PERMISSION_OR_SYSTEM_RESTRICTED",
            "dataStateRaw" to dataState,
            "dataStateLabel" to when (dataState) {
                TelephonyManager.DATA_CONNECTED -> "CONNECTED"
                TelephonyManager.DATA_CONNECTING -> "CONNECTING"
                TelephonyManager.DATA_SUSPENDED -> "SUSPENDED"
                TelephonyManager.DATA_DISCONNECTED -> "DISCONNECTED"
                else -> "UNKNOWN"
            },
            "serviceStateRaw" to serviceStateRaw,
            "serviceStateLabel" to serviceStateLabel,
            "isRegisteredOnNetwork" to if (serviceStateRaw != null) registered else null,
            "notes" to (serviceStateError ?: "التسجيل محسوب حصراً من ServiceState.STATE_IN_SERVICE؛ اتصال البيانات وحده لا يثبت التسجيل.")
        )
    }

    private fun probeStkAvailability(): Map<String, Any?> {
        val packageName = "com.android.stk"
        val installed = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) { false }
        catch (e: Exception) { return mapOf(
            "availability" to "unavailable", "stkPackageName" to packageName,
            "isPackageInstalled" to null, "isLaunchableOrExposed" to null,
            "notes" to "تعذر الاستعلام عن حزمة STK: ${e.message}"
        ) }
        val launchIntent = if (installed) packageManager.getLaunchIntentForPackage(packageName) else null
        return mapOf(
            "availability" to when {
                !installed -> "unsupportedByOsOrCarrier"
                launchIntent != null -> "available"
                else -> "installedNotLaunchable"
            },
            "capturedAtUtc" to diagnosticTimestamp(),
            "stkPackageName" to packageName,
            "isPackageInstalled" to installed,
            "isLaunchableOrExposed" to (launchIntent != null),
            "notes" to when {
                !installed -> "لم تظهر حزمة com.android.stk؛ قد يستخدم الجهاز حزمة مختلفة أو تكون مخفية/غير مثبتة."
                launchIntent != null -> "الحزمة مثبتة ولها نقطة تشغيل عامة. هذا لا يثبت أن الشريحة تعرض قائمة STK."
                else -> "الحزمة مثبتة لكن لا توجد نقطة تشغيل عامة؛ قد تكون واجهة النظام داخلية أو تُستدعى عند أحداث SIM Toolkit."
            }
        )
    }

    private fun mapSimStateLabel(state: Int): String = when (state) {
        TelephonyManager.SIM_STATE_ABSENT -> "SIM_STATE_ABSENT"
        TelephonyManager.SIM_STATE_PIN_REQUIRED -> "SIM_STATE_PIN_REQUIRED"
        TelephonyManager.SIM_STATE_PUK_REQUIRED -> "SIM_STATE_PUK_REQUIRED"
        TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "SIM_STATE_NETWORK_LOCKED"
        TelephonyManager.SIM_STATE_READY -> "SIM_STATE_READY"
        TelephonyManager.SIM_STATE_NOT_READY -> "SIM_STATE_NOT_READY"
        TelephonyManager.SIM_STATE_PERM_DISABLED -> "SIM_STATE_PERM_DISABLED"
        TelephonyManager.SIM_STATE_CARD_IO_ERROR -> "SIM_STATE_CARD_IO_ERROR"
        TelephonyManager.SIM_STATE_CARD_RESTRICTED -> "SIM_STATE_CARD_RESTRICTED"
        else -> "SIM_STATE_UNKNOWN"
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
