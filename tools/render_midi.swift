import Foundation
import AVFoundation
import AudioToolbox
let input = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])
let engine = AVAudioEngine()
let synth = AVAudioUnitMIDIInstrument(audioComponentDescription: AudioComponentDescription(componentType: kAudioUnitType_MusicDevice, componentSubType: kAudioUnitSubType_DLSSynth, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0))
engine.attach(synth)
let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
engine.connect(synth, to: engine.mainMixerNode, format: format)
engine.mainMixerNode.outputVolume = CommandLine.arguments.count > 3 ? Float(CommandLine.arguments[3])! : 0.5
let sequencer = AVAudioSequencer(audioEngine: engine)
do {
    try sequencer.load(from: input, options: [])
    for track in sequencer.tracks { track.destinationAudioUnit = synth }
    let seconds = sequencer.tracks.map { $0.lengthInSeconds }.max() ?? 0
    guard seconds > 0 && seconds < 1200 else { fatalError("Invalid MIDI duration") }
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 1024)
    try engine.start()
    sequencer.prepareToPlay()
    try sequencer.start()
    let file = try AVAudioFile(forWriting: output, settings: [AVFormatIDKey:kAudioFormatLinearPCM, AVSampleRateKey:44100, AVNumberOfChannelsKey:2, AVLinearPCMBitDepthKey:16, AVLinearPCMIsFloatKey:false, AVLinearPCMIsNonInterleaved:false])
    let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 1024)!
    let total = AVAudioFramePosition(ceil(seconds * 44100))
    var retries = 0
    while engine.manualRenderingSampleTime < total {
        let count = AVAudioFrameCount(min(1024, total-engine.manualRenderingSampleTime))
        let status = try engine.renderOffline(count, to: buffer)
        if status == .success { try file.write(from:buffer); retries = 0 }
        else { retries += 1; if retries > 1000 { fatalError("Offline renderer stalled") } }
    }
    sequencer.stop(); engine.stop()
    print("MIDI_RENDER_OK seconds=\(seconds) frames=\(total)")
} catch { fputs("\(error)\n", stderr); exit(1) }
