package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * v1.11.0 (WS-A): run-condition policy — the pure suspend/resume decision
 * behind the Wi-Fi-only and charging-only switches (default OFF).
 */
class RunConditionsPolicyTest {

    @Test
    fun `no switches means never suspend`() {
        assertEquals(
            RunConditionsPolicy.Reason.NONE,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = false, chargingOnly = false,
                onWifi = false, charging = false,
            ),
        )
    }

    @Test
    fun `wifi only suspends without wifi`() {
        assertEquals(
            RunConditionsPolicy.Reason.NO_WIFI,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = true, chargingOnly = false,
                onWifi = false, charging = true,
            ),
        )
    }

    @Test
    fun `wifi only stays silent on wifi`() {
        assertEquals(
            RunConditionsPolicy.Reason.NONE,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = true, chargingOnly = false,
                onWifi = true, charging = false,
            ),
        )
    }

    @Test
    fun `charging only suspends when unplugged`() {
        assertEquals(
            RunConditionsPolicy.Reason.NOT_CHARGING,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = false, chargingOnly = true,
                onWifi = true, charging = false,
            ),
        )
    }

    @Test
    fun `both violated reports the combined reason`() {
        assertEquals(
            RunConditionsPolicy.Reason.NO_WIFI_AND_NOT_CHARGING,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = true, chargingOnly = true,
                onWifi = false, charging = false,
            ),
        )
    }

    @Test
    fun `ethernet counts as the unmetered side - policy stays transport agnostic`() {
        // The probe (SystemProbes) maps Ethernet to onWifi=true; the policy
        // only sees the boolean. This pins the contract that the policy does
        // not re-decide transport semantics.
        assertEquals(
            RunConditionsPolicy.Reason.NONE,
            RunConditionsPolicy.shouldSuspend(
                wifiOnly = true, chargingOnly = false,
                onWifi = true, charging = true,
            ),
        )
    }

    @Test
    fun `reason keys are stable for the notification renderer`() {
        assertEquals("none", RunConditionsPolicy.reasonKey(RunConditionsPolicy.Reason.NONE))
        assertEquals("no_wifi", RunConditionsPolicy.reasonKey(RunConditionsPolicy.Reason.NO_WIFI))
        assertEquals("not_charging", RunConditionsPolicy.reasonKey(RunConditionsPolicy.Reason.NOT_CHARGING))
        assertEquals(
            "no_wifi_or_charger",
            RunConditionsPolicy.reasonKey(RunConditionsPolicy.Reason.NO_WIFI_AND_NOT_CHARGING),
        )
    }
}

/**
 * v1.11.0 (WS-A): boot resume is the AND of the persisted run intent and
 * the explicit resume-after-boot switch.
 */
class BootPolicyTest {

    @Test
    fun `resumes when running intent and switch are both on`() {
        assertEquals(true, BootPolicy.shouldResume(shouldRun = true, resumeAfterBootEnabled = true))
    }

    @Test
    fun `switch off keeps the engine down after boot`() {
        assertEquals(false, BootPolicy.shouldResume(shouldRun = true, resumeAfterBootEnabled = false))
    }

    @Test
    fun `user stop intent still wins over the switch`() {
        assertEquals(false, BootPolicy.shouldResume(shouldRun = false, resumeAfterBootEnabled = true))
    }
}
