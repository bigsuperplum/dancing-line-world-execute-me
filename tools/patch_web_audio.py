"""Patch Godot 4.7.2 Web Audio (PLAYBACK_TYPE_SAMPLE) in exported index.js.

Fixes three upstream Godot Web export bugs that desync Web audio and stall at playback start:
1. Sample._duplicateAudioBuffer() copied ~163 MB of PCM on every play(), causing ~100ms stutters.
2. SampleNode.getPositionWorklet() held reset=1 for 1.0 full second (ctx.currentTime + 1), freezing
   get_playback_position() for 1s and permanently lagging 1s+ behind audio.
3. Asynchronous worklet attachment & broken _pause/_unpause/_restart offset accumulation.

Also exposes window.__wemAudio backed by AudioContext.currentTime + getOutputTimestamp() +
baseLatency/outputLatency for sub-frame audible clock tracking.
"""

from __future__ import annotations

import pathlib
import sys


def replace_exact(text: str, target: str, replacement: str, label: str) -> str:
    count = text.count(target)
    if count != 1:
        raise RuntimeError(f"{label}: expected 1 match, found {count}")
    return text.replace(target, replacement, 1)


PATCH1_TARGET = "getAudioBuffer(){return this._duplicateAudioBuffer()}"
PATCH1_REPLACEMENT = "getAudioBuffer(){return this._audioBuffer}"

PATCH1B_TARGET = "audioBuffer.copyToChannel(new Float32Array(subLeft),0,0);audioBuffer.copyToChannel(new Float32Array(subRight),1,0);"
PATCH1B_REPLACEMENT = "audioBuffer.getChannelData(0).set(subLeft);audioBuffer.getChannelData(1).set(subRight);"

SAMPLE_NODE_START = "SampleNode:class SampleNode{"
SAMPLE_NODE_END = ",deleteSampleNode:"

SAMPLE_NODE_REPLACEMENT = """SampleNode:class SampleNode{\
static getSampleNode(id){if(!GodotAudio.sampleNodes.has(id)){throw new ReferenceError(`Could not find sample node "${id}"`)}return GodotAudio.sampleNodes.get(id)}\
static getSampleNodeOrNull(id){return GodotAudio.sampleNodes.get(id)??null}\
static stopSampleNode(id){const sampleNode=GodotAudio.SampleNode.getSampleNodeOrNull(id);if(sampleNode==null){return}sampleNode.stop()}\
static pauseSampleNode(id,enable){const sampleNode=GodotAudio.SampleNode.getSampleNodeOrNull(id);if(sampleNode==null){return}sampleNode.pause(enable)}\
static create(params,options={}){const sampleNode=new GodotAudio.SampleNode(params,options);GodotAudio.sampleNodes.set(params.id,sampleNode);return sampleNode}\
static delete(id){GodotAudio.deleteSampleNode(id)}\
constructor(params,options={}){\
this.id=params.id;\
this.streamObjectId=params.streamObjectId;\
this.offset=options.offset??0;\
this._accumulatedOffset=this.offset;\
this._playbackPosition=this.offset;\
this.startTime=options.startTime??0;\
this.isPaused=false;\
this.isStarted=false;\
this.isCanceled=false;\
this.pauseTime=0;\
this._playbackRate=1;\
this.loopMode=options.loopMode??this.getSample().loopMode??"disabled";\
this._pitchScale=options.pitchScale??1;\
this._sourceStartTime=0;\
this._sampleNodeBuses=new Map;\
this._source=GodotAudio.ctx.createBufferSource();\
this._onended=null;\
this._positionWorklet=null;\
this.setPlaybackRate(options.playbackRate??1);\
const buf=(GodotAudio._musicStreamId&&String(this.streamObjectId)===GodotAudio._musicStreamId&&GodotAudio._decodedMusicBuffer)?GodotAudio._decodedMusicBuffer:this.getSample().getAudioBuffer();\
this._source.buffer=buf;\
this._addEndedListener();\
const bus=GodotAudio.Bus.getBus(params.busIndex);\
const sampleNodeBus=this.getSampleNodeBus(bus);\
sampleNodeBus.setVolume(options.volume);\
if(options.start){this.start()}\
}\
getPlaybackRate(){return this._playbackRate}\
_getBufferDuration(){const b=this._source&&this._source.buffer;return b?b.duration:1e9}\
getPlaybackPosition(){\
if(!this.isStarted||this.isPaused||!GodotAudio.ctx){return this._accumulatedOffset}\
const elapsed=Math.max(0,GodotAudio.ctx.currentTime-this._sourceStartTime)*this.getPlaybackRate()*this.getPitchScale();\
return Math.min(this._getBufferDuration(),this._accumulatedOffset+elapsed)\
}\
getAudiblePosition(){\
if(!this.isStarted||this.isPaused||!GodotAudio.ctx){return this._accumulatedOffset}\
const t=GodotAudio._getLiveAudioTiming();\
const elapsed=(t.audibleTime-this._sourceStartTime)*this.getPlaybackRate()*this.getPitchScale();\
return Math.min(this._getBufferDuration(),this._accumulatedOffset+elapsed)\
}\
setPlaybackRate(val){\
if(this.isStarted&&!this.isPaused&&GodotAudio.ctx){\
this._accumulatedOffset=this.getPlaybackPosition();\
this._sourceStartTime=GodotAudio.ctx.currentTime\
}\
this._playbackRate=val;\
this._syncPlaybackRate()\
}\
getPitchScale(){return this._pitchScale}\
setPitchScale(val){\
if(this.isStarted&&!this.isPaused&&GodotAudio.ctx){\
this._accumulatedOffset=this.getPlaybackPosition();\
this._sourceStartTime=GodotAudio.ctx.currentTime\
}\
this._pitchScale=val;\
this._syncPlaybackRate()\
}\
getSample(){return GodotAudio.Sample.getSample(this.streamObjectId)}\
getOutputNode(){return this._source}\
start(){\
if(this.isStarted||this.isCanceled||!GodotAudio.ctx){return}\
if(GodotAudio.ctx.state==="suspended"&&typeof GodotAudio.ctx.resume==="function"){try{GodotAudio.ctx.resume()}catch(_){}}\
const dur=this._getBufferDuration();\
const startOff=Math.max(0,Math.min(this._accumulatedOffset,Math.max(0,dur-0.005)));\
this._accumulatedOffset=startOff;\
const now=GodotAudio.ctx.currentTime;\
const when=this.startTime>now?this.startTime:now;\
this._sourceStartTime=when;\
this._syncPlaybackRate();\
this._source.start(when,startOff);\
this.isStarted=true;\
if(dur>10){GodotAudio._activeMusicNode=this}\
}\
stop(){this.clear()}\
restart(){\
this.isPaused=false;\
this.pauseTime=0;\
this._accumulatedOffset=this.offset;\
this._restart()\
}\
pause(enable=true){if(enable){this._pause();return}this._unpause()}\
connect(node){return this.getOutputNode().connect(node)}\
setVolumes(buses,volumes){\
for(let busIdx=0;busIdx<buses.length;busIdx++){\
const sampleNodeBus=this.getSampleNodeBus(buses[busIdx]);\
sampleNodeBus.setVolume(volumes.slice(busIdx*GodotAudio.MAX_VOLUME_CHANNELS,busIdx*GodotAudio.MAX_VOLUME_CHANNELS+GodotAudio.MAX_VOLUME_CHANNELS))\
}\
}\
getSampleNodeBus(bus){\
if(!this._sampleNodeBuses.has(bus)){\
const sampleNodeBus=GodotAudio.SampleNodeBus.create(bus);\
this._sampleNodeBuses.set(bus,sampleNodeBus);\
this._source.connect(sampleNodeBus.getInputNode())\
}\
return this._sampleNodeBuses.get(bus)\
}\
clear(){\
this.isCanceled=true;\
this.isPaused=false;\
this.pauseTime=0;\
if(GodotAudio._activeMusicNode===this){GodotAudio._activeMusicNode=null}\
if(this._source!=null){\
if(this._onended!=null){this._source.removeEventListener("ended",this._onended);this._onended=null}\
if(this.isStarted){try{this._source.stop()}catch(_){}}\
try{this._source.disconnect()}catch(_){}\
this._source=null\
}\
for(const sampleNodeBus of this._sampleNodeBuses.values()){sampleNodeBus.clear()}\
this._sampleNodeBuses.clear();\
GodotAudio.SampleNode.delete(this.id)\
}\
_resetSourceStartTime(){this._sourceStartTime=GodotAudio.ctx?GodotAudio.ctx.currentTime:0}\
_syncPlaybackRate(){if(this._source){this._source.playbackRate.value=this.getPlaybackRate()*this.getPitchScale()}}\
_restart(){\
if(this.isCanceled||!GodotAudio.ctx){return}\
if(GodotAudio.ctx.state==="suspended"&&typeof GodotAudio.ctx.resume==="function"){try{GodotAudio.ctx.resume()}catch(_){}}\
if(this._source!=null){\
if(this._onended!=null){this._source.removeEventListener("ended",this._onended);this._onended=null}\
if(this.isStarted){try{this._source.stop()}catch(_){}}\
try{this._source.disconnect()}catch(_){}\
}\
this._source=GodotAudio.ctx.createBufferSource();\
const buf=(GodotAudio._musicStreamId&&String(this.streamObjectId)===GodotAudio._musicStreamId&&GodotAudio._decodedMusicBuffer)?GodotAudio._decodedMusicBuffer:this.getSample().getAudioBuffer();\
this._source.buffer=buf;\
this._syncPlaybackRate();\
for(const sampleNodeBus of this._sampleNodeBuses.values()){this.connect(sampleNodeBus.getInputNode())}\
this._addEndedListener();\
const dur=buf?buf.duration:1e9;\
const startOff=Math.max(0,Math.min(this._accumulatedOffset,Math.max(0,dur-0.005)));\
this._accumulatedOffset=startOff;\
const when=GodotAudio.ctx.currentTime;\
this._sourceStartTime=when;\
this._source.start(when,startOff);\
this.isStarted=true;\
if(dur>10){GodotAudio._activeMusicNode=this}\
}\
_pause(){\
if(!this.isStarted||this.isPaused){return}\
this._accumulatedOffset=Math.max(this._accumulatedOffset,this.getAudiblePosition());\
this.isPaused=true;\
if(this._source!=null){\
if(this._onended!=null){this._source.removeEventListener("ended",this._onended);this._onended=null}\
try{this._source.stop()}catch(_){}\
try{this._source.disconnect()}catch(_){}\
this._source=null\
}\
this.isStarted=false\
}\
_unpause(){\
if(!this.isPaused){return}\
this.isPaused=false;\
this._restart()\
}\
_addEndedListener(){\
if(this._onended!=null&&this._source!=null){this._source.removeEventListener("ended",this._onended)}\
const self=this;\
this._onended=_=>{\
if(self.isPaused||self.isCanceled){return}\
switch(self.getSample().loopMode){\
case"disabled":self.stop();break;\
case"forward":case"backward":self.restart();break;\
default:\
}\
};\
if(this._source!=null){this._source.addEventListener("ended",this._onended)}\
}}"""

PATCH3_TARGET = (
    'ctx.onstatechange=function(){let state=0;switch(ctx.state){case"suspended":state=0;break;'
    'case"running":state=1;break;case"closed":state=2;break;default:}onstatechange(state)};'
    'ctx.onstatechange();'
    'GodotAudio.interval=setInterval(function(){let computed_latency=0;'
    'if(ctx.baseLatency){computed_latency+=GodotAudio.ctx.baseLatency}'
    'if(ctx.outputLatency){computed_latency+=GodotAudio.ctx.outputLatency}'
    'onlatencyupdate(computed_latency)},1e3);'
)

PATCH3_REPLACEMENT = """GodotAudio._activeMusicNode=null;\
GodotAudio._musicStreamId=null;\
GodotAudio._decodedMusicBuffer=null;\
GodotAudio._musicDecodeStarted=false;\
GodotAudio._musicDecodeFailed=false;\
GodotAudio._startNativeMusicDecode=function(){\
if(GodotAudio._musicDecodeStarted||!GodotAudio.ctx){return}\
if(!window.__wemAudioFetch&&typeof window.__wemStartAudioFetch==="function"){window.__wemStartAudioFetch()}\
if(!window.__wemAudioFetch){return}\
GodotAudio._musicDecodeStarted=true;\
window.__wemAudioFetch.then(function(ab){\
if(!ab||!GodotAudio.ctx){GodotAudio._musicDecodeFailed=true;return null}\
return GodotAudio.ctx.decodeAudioData(ab.slice(0))\
}).then(function(audioBuf){\
if(!audioBuf){GodotAudio._musicDecodeFailed=true;return}\
GodotAudio._decodedMusicBuffer=audioBuf;\
if(GodotAudio._musicStreamId){\
const s=GodotAudio.Sample.getSampleOrNull(GodotAudio._musicStreamId);\
if(s){s.setAudioBuffer(audioBuf)}\
}\
}).catch(function(err){\
console.error("[wemAudio] decodeAudioData failed:",err);\
GodotAudio._musicDecodeFailed=true\
})\
};\
GodotAudio._startNativeMusicDecode();\
GodotAudio._lastCtxTime=-1;\
GodotAudio._lastCtxPerfMs=0;\
GodotAudio._getLiveAudioTiming=function(){\
const c=GodotAudio.ctx;\
if(!c){return{ctxTime:0,audibleTime:0,latency:0,tsLat:0,propLat:0,baseLat:0,outLat:0,source:"none",state:"none",sampleRate:0}}\
const now=Number(c.currentTime)||0;\
if(now!==GodotAudio._lastCtxTime){GodotAudio._lastCtxTime=now;GodotAudio._lastCtxPerfMs=performance.now()}\
const subQ=(c.state==="running"&&GodotAudio._lastCtxPerfMs>0)?Math.min(0.025,Math.max(0,(performance.now()-GodotAudio._lastCtxPerfMs)/1000)):0;\
const smoothNow=now+subQ;\
const baseLat=(typeof c.baseLatency==="number"&&isFinite(c.baseLatency)&&c.baseLatency>0)?c.baseLatency:0;\
const outLat=(typeof c.outputLatency==="number"&&isFinite(c.outputLatency)&&c.outputLatency>0)?c.outputLatency:0;\
const propLat=Math.min(1.2,baseLat+outLat);\
let audibleTime=smoothNow-propLat;\
let latency=propLat;\
let tsLat=0;\
let source=propLat>0?"prop":"zero";\
if(propLat<=0&&typeof c.getOutputTimestamp==="function"){\
try{\
const ts=c.getOutputTimestamp();\
if(ts&&typeof ts.contextTime==="number"&&typeof ts.performanceTime==="number"&&ts.contextTime>0&&ts.performanceTime>0){\
const perfDelta=(performance.now()-ts.performanceTime)/1000;\
if(perfDelta>=-0.05&&perfDelta<=1.2){\
const rawAudible=ts.contextTime+perfDelta;\
const rawTsLat=smoothNow-rawAudible;\
if(rawTsLat>=-0.005&&rawTsLat<=1.2){\
tsLat=Math.max(0,rawTsLat);\
audibleTime=rawAudible;\
latency=tsLat;\
source="ts"\
}\
}\
}\
}catch(_){}\
}\
return{ctxTime:smoothNow,audibleTime,latency,tsLat,propLat,baseLat,outLat,source,state:c.state||"unknown",sampleRate:c.sampleRate||0}\
};\
window.__wemAudio={\
bindMusicStream:function(id){\
GodotAudio._musicStreamId=String(id);\
GodotAudio._startNativeMusicDecode();\
if(GodotAudio._decodedMusicBuffer){\
const s=GodotAudio.Sample.getSampleOrNull(GodotAudio._musicStreamId);\
if(s){s.setAudioBuffer(GodotAudio._decodedMusicBuffer)}\
}\
},\
isMusicReady:function(){\
if(!window.__wemAudioFetch||GodotAudio._musicDecodeFailed){return true}\
return GodotAudio._decodedMusicBuffer!==null\
},\
getLatency:function(){return GodotAudio._getLiveAudioTiming().latency},\
getMusicAudibleTime:function(){return GodotAudio._activeMusicNode?GodotAudio._activeMusicNode.getAudiblePosition():-999},\
getMusicRenderedTime:function(){return GodotAudio._activeMusicNode?GodotAudio._activeMusicNode.getPlaybackPosition():-999},\
syncMusicPause:function(paused,exactOffset){const n=GodotAudio._activeMusicNode;if(!n){return}if(paused){n.pause(true);if(typeof exactOffset==="number"&&isFinite(exactOffset)&&exactOffset>=0){n._accumulatedOffset=exactOffset}}else{n.pause(false)}},\
getDebugInfo:function(){\
const t=GodotAudio._getLiveAudioTiming();\
if(t.state==="none"){return"lat:none"}\
return"lat:"+Math.round(t.latency*1000)+"ms("+t.source+") b:"+Math.round(t.baseLat*1000)+" o:"+Math.round(t.outLat*1000)+" ts:"+Math.round(t.tsLat*1000)+" sr:"+Math.round(t.sampleRate/1000)+"k"\
}\
};\
ctx.onstatechange=function(){\
let state=0;\
switch(ctx.state){case"suspended":state=0;break;case"running":state=1;break;case"closed":state=2;break;default:}\
onstatechange(state);\
if(ctx.state==="running"){onlatencyupdate(GodotAudio._getLiveAudioTiming().latency)}\
};\
ctx.onstatechange();\
GodotAudio.interval=setInterval(function(){\
if(GodotAudio.ctx){onlatencyupdate(GodotAudio._getLiveAudioTiming().latency)}\
},250);"""


def patch_index_js(path: pathlib.Path) -> None:
    text = path.read_text(encoding="utf-8")
    text = replace_exact(text, PATCH1_TARGET, PATCH1_REPLACEMENT, "Patch 1 (Sample.getAudioBuffer)")
    text = replace_exact(text, PATCH1B_TARGET, PATCH1B_REPLACEMENT, "Patch 1b (zero-copy register_stream)")

    if text.count(SAMPLE_NODE_START) != 1:
        raise RuntimeError(f"Patch 2: expected 1 '{SAMPLE_NODE_START}', found {text.count(SAMPLE_NODE_START)}")
    start_idx = text.index(SAMPLE_NODE_START)
    end_idx = text.find(SAMPLE_NODE_END, start_idx)
    if end_idx == -1:
        raise RuntimeError(f"Patch 2: could not find '{SAMPLE_NODE_END}' after '{SAMPLE_NODE_START}'")
    text = text[:start_idx] + SAMPLE_NODE_REPLACEMENT + text[end_idx:]

    text = replace_exact(text, PATCH3_TARGET, PATCH3_REPLACEMENT, "Patch 3 (GodotAudio.init + __wemAudio)")
    path.write_text(text, encoding="utf-8")
    print(f"WEB_AUDIO_PATCH_OK path={path}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python patch_web_audio.py <path/to/index.js>")
    patch_index_js(pathlib.Path(sys.argv[1]))
