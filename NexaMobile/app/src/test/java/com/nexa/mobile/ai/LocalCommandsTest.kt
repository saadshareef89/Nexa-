package com.nexa.mobile.ai

import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class LocalCommandsTest {
    private fun command(text: String) = JSONObject(requireNotNull(LocalCommands.route(text)))
    @Test fun compoundTimerUnits() {
        val obj=command("set a timer for 1 hour 5 minutes 20 seconds")
        assertEquals("set_timer",obj.getString("tool"))
        assertEquals(3920,obj.getJSONObject("args").getInt("seconds"))
    }
    @Test fun supportsDurationBeforeTimerAndSpokenNumbers() {
        assertEquals(300,command("set a five minute timer").getJSONObject("args").getInt("seconds"))
    }
    @Test fun unmuteDoesNotMute() {assertEquals(50,command("unmute").getJSONObject("args").getInt("level"))}
    @Test fun validatesTimersRatherThanSilentlyClamping() {
        assertFalse(command("set timer for 0 seconds").has("tool"))
        assertFalse(command("set timer for 99999999 hours").has("tool"))
    }
    @Test fun validatesAlarmAndRequestsAmPm() {
        assertEquals(19,command("set alarm for 7:30 pm").getJSONObject("args").getInt("hour"))
        assertEquals(0,command("set alarm for 12 am").getJSONObject("args").getInt("hour"))
        assertFalse(command("set alarm for 7").has("tool"))
        assertFalse(command("set alarm for 25:99").has("tool"))
    }
    @Test fun doesNotRouteAmbiguousOrMultiStepRequests() {
        assertNull(LocalCommands.route("don't turn flashlight on"))
        assertNull(LocalCommands.route("cancel timer for 5 minutes"))
        assertNull(LocalCommands.route("what happens if I set alarm for 7 am"))
        assertNull(LocalCommands.route("open chrome then turn volume to 20"))
        assertNull(LocalCommands.route("explain how a flashlight works"))
        assertNull(LocalCommands.route("what is the capital of Japan"))
        assertNull(LocalCommands.route("set alarm every monday at 7 am"))
    }
    @Test fun validatesPercentages() {
        assertEquals(40,command("set volume to 40 percent").getJSONObject("args").getInt("level"))
        assertFalse(command("set volume to 101").has("tool"))
    }
}
