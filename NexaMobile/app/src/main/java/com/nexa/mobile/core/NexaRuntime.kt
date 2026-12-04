package com.nexa.mobile.core

import android.content.Context
import com.nexa.mobile.ai.HybridBrain
import com.nexa.mobile.ai.VoicePipeline
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

/** A single brain and audio owner; opening the activity never replaces the service handler. */
object NexaRuntime {
    val turnMutex = Mutex()
    private var initialized = false
    lateinit var voice: VoicePipeline; private set
    lateinit var brain: HybridBrain; private set
    @Synchronized fun initialize(context: Context) {
        if (initialized) return
        voice = VoicePipeline(context.applicationContext)
        brain = HybridBrain(context.applicationContext, voicePipeline = voice)
        NexaBus.registerQueryHandler { query ->
            turnMutex.withLock {
                val result = brain.processQuery(query)
                voice.awaitIdle()
                result
            }
        }
        initialized = true
    }
}
