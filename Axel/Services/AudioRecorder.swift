//
//  AudioRecorder.swift
//  Axel
//
//  Helper to capture microphone input for Gemini Live
//

import Foundation
import AVFoundation

protocol AudioRecorderDelegate: AnyObject {
    func onAudioData(data: Data)
}

class AudioRecorder: NSObject {
    weak var delegate: AudioRecorderDelegate?
    
    private let engine = AVAudioEngine()
    private var isRecording = false
    
    override init() {
        super.init()
        setupSession()
    }
    
    private func setupSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetoothA2DP, .allowAirPlay])
        try? session.setActive(true)
    }
    
    func startRecording() {
        guard !engine.isRunning else { return }
        
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        // Gemini Live expects 16kHz, 1 channel, PCM 16-bit generally, but accepts higher if headers correct.
        // For simplicity, we'll downsample to 16kHz mono if possible, or send raw and let API handle (native audio API is robust).
        // Best practice: Convert to 16kHz, 1 channel, Int16 PCM.
        
        let desiredFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!
        
        // Tap install
        inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] (buffer, time) in
            guard let self = self else { return }
            
            // Convert to 16kHz Int16
            if let convertedBuffer = self.convert(buffer: buffer, to: desiredFormat) {
                let pcmData = self.toPCMData(buffer: convertedBuffer)
                self.delegate?.onAudioData(data: pcmData)
            }
        }
        
        try? engine.start()
        isRecording = true
    }
    
    func stopRecording() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRecording = false
    }
    
    // MARK: - Audio Processing
    
    private func convert(buffer: AVAudioPCMBuffer, to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let converter = AVAudioConverter(from: buffer.format, to: format)!
        let convertedBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(format.sampleRate * 0.1))! // 100ms buffer
        
        var error: NSError? = nil
        let inputBlock: AVAudioConverterInputBlock = { inNumPackets, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }
        
        converter.convert(to: convertedBuffer, error: &error, withInputFrom: inputBlock)
        return convertedBuffer
    }
    
    private func toPCMData(buffer: AVAudioPCMBuffer) -> Data {
        let audioBuffer = buffer.audioBufferList.pointee.mBuffers
        return Data(bytes: audioBuffer.mData!, count: Int(audioBuffer.mDataByteSize))
    }
}
