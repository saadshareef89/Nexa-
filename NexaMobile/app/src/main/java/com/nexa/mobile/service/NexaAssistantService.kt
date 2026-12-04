package com.nexa.mobile.service

import android.content.*
import android.os.Bundle
import android.service.voice.*
import android.speech.*
import android.view.View
import android.widget.*
import com.nexa.mobile.MainActivity

/** The selected assistant stays lightweight; microphone work lives in the user-visible FGS. */
class NexaAssistantService : VoiceInteractionService() {
    override fun onReady() {
        super.onReady()
        if(com.nexa.mobile.core.NexaSettingsStore.get(this).current.wakeWordEnabled) WakeWordService.start(this)
    }
    override fun onLaunchVoiceAssistFromKeyguard() {
        startActivity(Intent(this, NexaLockScreenActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
class NexaVoiceSessionService : VoiceInteractionSessionService() {
    override fun onNewSession(args: Bundle?): VoiceInteractionSession = NexaVoiceSession(this)
}
private class NexaVoiceSession(context: Context) : VoiceInteractionSession(context) {
    override fun onCreateContentView(): View = LinearLayout(context).apply {
        orientation=LinearLayout.VERTICAL;setPadding(32,24,32,24)
        setBackgroundColor(android.graphics.Color.rgb(20,35,47))
        addView(TextView(context).apply { text="Nexa · Android assistant";setTextColor(android.graphics.Color.WHITE);textSize=20f })
        addView(Button(context).apply {text="Talk to Nexa";setOnClickListener{WakeWordService.start(context,true)}})
        addView(Button(context).apply {text="Open Nexa";setOnClickListener{
            startAssistantActivity(Intent(context,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));hide()
        }})
        addView(Button(context).apply {text="Close";setOnClickListener{hide()}})
    }
    override fun onShow(args: Bundle?,showFlags: Int) { super.onShow(args,showFlags);WakeWordService.start(context,true) }
}

/** Assistant metadata requires a recognition service; delegate to an installed system provider. */
class NexaRecognitionService : RecognitionService() {
    private var recognizer: SpeechRecognizer? = null
    override fun onStartListening(recognizerIntent: Intent?, listener: Callback?) {
        val cb=listener ?: return
        recognizer?.destroy()
        val providers=packageManager.queryIntentServices(Intent(RecognitionService.SERVICE_INTERFACE),0)
        val service=providers.firstOrNull{it.serviceInfo.packageName!=packageName}?.serviceInfo
        if(service==null){cb.error(SpeechRecognizer.ERROR_CLIENT);return}
        try {
            val sr=SpeechRecognizer.createSpeechRecognizer(this,ComponentName(service.packageName,service.name))
            recognizer=sr
            sr.setRecognitionListener(object:RecognitionListener {
                override fun onReadyForSpeech(params:Bundle?){cb.readyForSpeech(params ?: Bundle())}
                override fun onBeginningOfSpeech(){cb.beginningOfSpeech()}
                override fun onRmsChanged(rmsdB:Float){cb.rmsChanged(rmsdB)}
                override fun onBufferReceived(buffer:ByteArray?){if(buffer!=null)cb.bufferReceived(buffer)}
                override fun onEndOfSpeech(){cb.endOfSpeech()}
                override fun onError(error:Int){cb.error(error)}
                override fun onResults(results:Bundle?){cb.results(results ?: Bundle())}
                override fun onPartialResults(results:Bundle?){cb.partialResults(results ?: Bundle())}
                override fun onEvent(eventType:Int,params:Bundle?){}
            })
            sr.startListening(recognizerIntent ?: Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH))
        } catch(_:Exception){cb.error(SpeechRecognizer.ERROR_CLIENT)}
    }
    override fun onStopListening(listener:Callback?){recognizer?.stopListening()}
    override fun onCancel(listener:Callback?){recognizer?.cancel();recognizer?.destroy();recognizer=null}
    override fun onDestroy(){recognizer?.destroy();super.onDestroy()}
}
