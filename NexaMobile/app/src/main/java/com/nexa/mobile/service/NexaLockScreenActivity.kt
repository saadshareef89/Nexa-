package com.nexa.mobile.service

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.nexa.mobile.MainActivity

/** Lock-screen entry exposes no stored chat, keys, settings or personal results. */
class NexaLockScreenActivity : Activity() {
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or WindowManager.LayoutParams.FLAG_SECURE)
        setContentView(LinearLayout(this).apply {
            orientation=LinearLayout.VERTICAL
            setPadding(32,48,32,24)
            setBackgroundColor(android.graphics.Color.rgb(20,35,47))
            addView(TextView(this@NexaLockScreenActivity).apply {
                text="Nexa voice\nSpeak a command. Unlock for chat and settings."
                setTextColor(android.graphics.Color.WHITE);textSize=20f
            })
            addView(Button(this@NexaLockScreenActivity).apply { text="Listen again";setOnClickListener{WakeWordService.start(this@NexaLockScreenActivity,true)} })
            addView(Button(this@NexaLockScreenActivity).apply { text="Unlock & open Nexa";setOnClickListener{
                val guard=getSystemService(KeyguardManager::class.java)
                guard.requestDismissKeyguard(this@NexaLockScreenActivity,object:KeyguardManager.KeyguardDismissCallback(){
                    override fun onDismissSucceeded(){
                        startActivity(Intent(this@NexaLockScreenActivity,MainActivity::class.java));finish()
                    }
                })
            } })
            addView(Button(this@NexaLockScreenActivity).apply {text="Close";setOnClickListener{finish()}})
        })
        WakeWordService.start(this,true)
    }
}
