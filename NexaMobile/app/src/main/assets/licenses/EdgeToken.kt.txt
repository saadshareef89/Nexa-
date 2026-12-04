package com.nexa.mobile.ai

import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Edge token v2 port from rany2/edge-tts (LGPL-3.0); see THIRD_PARTY_NOTICES.md. */
object EdgeToken {
    private const val MASK = 0xFFFFFFFFL
    private const val TOKEN = ""
    private val initial = longArrayOf(0x6a09e667L,0xbb67ae85L,0x3c6ef372L,0xa54ff53aL,0x510e527fL,0x9b05688cL,0x1f83d9abL,0x5be0cd19L)
    private val seed = longArrayOf(0xfd9fbea2L,0x91243ce7L,0xbe499094L,0xcd2e1e0aL,0x6c006f49L,0x4bd35abL,0xfeb0a7e4L,0x3effbd2L)
    private val schedule = longArrayOf(0xeb24bf9eL,0x1558691fL,0xa0c09ee2L,0xcfa32baL,0xa622ee8cL,0xd1dd9491L,0xc0dd25a0L,0xf9e70ab6L,0xf0c31573L,0x7058ce4eL,0x7188e606L,0xe5ab33L,0xd258b060L,0x72766564L)
    private val constants = longArrayOf(0x428a2f98L,0x71374491L,0xb5c0fbcfL,0xe9b5dba5L,0x3956c25bL,0x59f111f1L,0x923f82a4L,0xab1c5ed5L,0xd807aa98L,0x12835b01L,0x243185beL,0x550c7dc3L,0x72be5d74L,0x80deb1feL,0x9bdc06a7L,0xc19bf174L,0xe49b69c1L,0xefbe4786L,0xfc19dc6L,0x240ca1ccL,0x2de92c6fL,0x4a7484aaL,0x5cb0a9dcL,0x76f988daL,0x983e5152L,0xa831c66dL,0xb00327c8L,0xbf597fc7L,0xc6e00bf3L,0xd5a79147L,0x6ca6351L,0x14292967L,0x27b70a85L,0x2e1b2138L,0x4d2c6dfcL,0x53380d13L,0x650a7354L,0x766a0abbL,0x81c2c92eL,0x92722c85L,0xa2bfe8a1L,0xa81a664bL,0xc24b8b70L,0xc76c51a3L,0xd192e819L,0xd6990624L,0xf40e3585L,0x106aa070L,0x19a4c116L,0x1e376c08L,0x2748774cL,0x34b0bcb5L,0x391c0cb3L,0x4ed8aa4aL,0x5b9cca4fL,0x682e6ff3L,0x748f82eeL,0x78a5636fL,0x84c87814L,0x8cc70208L,0x90befffaL,0xa4506cebL,0xbef9a3f7L,0xc67178f2L)
    private val coefficients = arrayOf(longArrayOf(0xe82e91b1L,0xb32700d0L),longArrayOf(0x44de24c6L,0x88dff51dL),longArrayOf(0x3beb65bcL,0x29514038L),longArrayOf(0xc89c5933L,0xb328cbdfL),longArrayOf(0x8d1ec211L,0xd405b4d5L),longArrayOf(0x314ef5d5L,0x26e55f3cL),longArrayOf(0xe92491b1L,0x607801c6L),longArrayOf(0xf0a5b9d5L,0x82b2c1fbL),longArrayOf(0x6064cf3L,0xfa51a3daL),longArrayOf(0xda79fa60L,0x207cc464L),longArrayOf(0xbed20560L,0x3c3c74f3L),longArrayOf(0x89f9c9f8L,0xd2d14b61L),longArrayOf(0x35fa38c6L,0xbb04a2c1L),longArrayOf(0xcb49e3c6L,0xc5626167L))
    private fun rot(x: Long, n: Int) = ((x ushr n) or (x shl (32-n))) and MASK
    private fun rol16(x: Long) = ((x shl 16) or (x ushr 16)) and MASK
    private fun sigma0(x: Long) = (rot(x,7) xor rot(x,18) xor (x ushr 3)) and MASK
    private fun sigma1(x: Long) = (rot(x,17) xor rot(x,19) xor (x ushr 10)) and MASK
    private fun expand(w: MutableList<Long>, first: Int=16) {
        for(i in first until 64) w.add((sigma1(w[i-2])+w[i-7]+sigma0(w[i-15])+w[i-16]) and MASK)
    }
    private fun rounds(state: LongArray,w: List<Long>,first: Int=0): LongArray {
        var a=state[0];var b=state[1];var c=state[2];var dd=state[3]
        var e=state[4];var f=state[5];var g=state[6];var h=state[7]
        for(i in first until 64) {
            val k=if(first==14 && i==14) 0xC9DC06A7L else constants[i]
            val t1=(h+(rot(e,6) xor rot(e,11) xor rot(e,25))+(g xor (e and (f xor g)))+k+w[i]) and MASK
            val t2=((rot(a,2) xor rot(a,13) xor rot(a,22))+((a and b) or (c and (a or b)))) and MASK
            h=g;g=f;f=e;e=(dd+t1) and MASK;dd=c;c=b;b=a;a=(t1+t2) and MASK
        }
        return longArrayOf(a,b,c,dd,e,f,g,h)
    }
    private fun be(data: ByteArray,from: Int,len: Int): Long {
        var v=0L;for(i in from until from+len)v=(v shl 8) or (data[i].toLong() and 255);return v
    }
    private fun sha(data: ByteArray): ByteArray {
        val w=MutableList(14){0L};w.add(be(data,0,3));w.add(be(data,3,4))
        for(i in 16 until 30) {
            var v=schedule[i-16]
            if(i-2>=14)v+=if(i==16)sigma1(w[i-2]) xor 0x000B92C0L else sigma1(w[i-2])
            if(i-7>=14)v+=w[i-7]
            if(i-15>=14)v+=if(i==29)sigma0(w[i-15]) xor 0x059C0B80L else sigma0(w[i-15])
            w.add(v and MASK)
        }
        w.add((sigma1(w[28])+w[23]+sigma0(w[15])+w[14]+0xC9DC06A7L-constants[14]) and MASK)
        expand(w,31)
        val work=rounds(seed,w,14)
        var state=LongArray(8){(initial[it]+work[it]) and MASK}
        val length=57+data.size
        val pad=((55-length)%64+64)%64
        val padded=ByteBuffer.allocate(data.size-7+1+pad+8).order(ByteOrder.BIG_ENDIAN)
            .put(data,7,data.size-7).put(0x80.toByte()).put(ByteArray(pad)).putLong(length*8L).array()
        for(offset in padded.indices step 64) {
            val words=(0 until 16).map{be(padded,offset+it*4,4)}.toMutableList();expand(words)
            val next=rounds(state,words);state=LongArray(8){(state[it]+next[it]) and MASK}
        }
        val out=ByteBuffer.allocate(32).order(ByteOrder.BIG_ENDIAN);state.forEach{out.putInt(it.toInt())};return out.array()
    }
    private fun cs(data: ByteArray,digest: ByteArray): ByteArray {
        val bb=ByteBuffer.wrap(digest).order(ByteOrder.LITTLE_ENDIAN)
        val ka=(bb.int.toLong() and MASK) or 1L;val kb=(bb.int.toLong() and MASK) or 1L
        val factors=longArrayOf((ka*0x82893933L) and MASK,(kb*0x82893933L) and MASK)
        val terms=coefficients.mapIndexed{i,p->(p[0]*factors[i%2]) and MASK}.toMutableList()
        val offsets=coefficients.map{it[1]}.toMutableList()
        val prefixed=byteArrayOf(0)+data
        val padded=prefixed.copyOf(((prefixed.size+7)/8)*8)
        val words=ByteBuffer.wrap(padded).order(ByteOrder.LITTLE_ENDIAN)
        var index=0
        while(words.remaining()>=4) {
            val word=words.int.toLong() and MASK
            var term=word*(if(index%2==0)ka else kb)
            var offset=rol16(word)*(if(index%2==0)0xEF0569FBL else 0xC31713DBL)
            if(index==0){term+=0xF2F90B1AL*factors[0];offset+=0x0B1A0000L}
            terms.add(term and MASK);offsets.add(offset and MASK);index++
        }
        var swapAcc=0L;var swapLast=0L;var state=0L;var acc=0L
        for(i in terms.indices step 2) {
            val x=terms[i];val y=terms[i+1]
            var t=rol16((offsets[i]+x) and MASK);var q=(t*0x76F50F34L) and MASK
            swapAcc+=((rol16(q)*0xC3EFEA97L+q) and MASK)
            t=rol16((offsets[i+1]+y) and MASK);q=(t*0x1881CE3CL) and MASK
            swapLast=(rol16(q)*0x35BD1EC9L+q) and MASK;swapAcc=(swapAcc+swapLast) and MASK
            state=(state*ka+x) and MASK
            for(k in longArrayOf(0xCF98B111L,0x87085B9FL,0x12CEB96DL,0x257E1D83L))state=(rol16(state)*k) and MASK
            acc+=state;t=(state*kb+y) and MASK
            t=(rol16(t)*0xA27416F5L) and MASK;t=(rol16(t)*0xD38396FFL) and MASK
            state=(rol16((rol16(t)*0x7C932B89L) and MASK)*0xBFA49F69L) and MASK;acc=(acc+state) and MASK
        }
        return ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).putInt((swapLast xor state).toInt()).putInt((swapAcc xor acc).toInt()).array()
    }
    private fun hex(b: ByteArray)=b.joinToString(""){"%02X".format(it.toInt() and 255)}
    fun generate(unixMillis: Long): String {
        val seconds=unixMillis/1000L+11644473600L
        val ticks=(seconds-seconds%300L)*10_000_000L
        val data=(ticks.toString()+TOKEN).toByteArray(Charsets.US_ASCII)
        val digest=sha(data)
        return hex(cs(data,digest))+"-"+hex(digest)
    }
}
