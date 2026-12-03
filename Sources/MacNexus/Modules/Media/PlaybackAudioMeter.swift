import AudioToolbox
import CoreAudio
import Foundation
import Synchronization

/// A private, unmuted tap for one app's playback. Only two meter values leave the I/O callback.
public final class PlaybackAudioMeter: Sendable {
    public struct Reading: Equatable, Sendable {
        public let level: Float
        public let bass: Float
    }

    private let signal: PlaybackSignal
    private let tap: AudioObjectID
    private let device: AudioObjectID
    private let ioProc: AudioDeviceIOProcID

    public static func open(bundleIdentifier: String) async throws -> PlaybackAudioMeter {
        try await Task.detached(priority: .userInitiated) {
            try PlaybackAudioMeter(bundleIdentifier: bundleIdentifier)
        }.value
    }

    private init(bundleIdentifier: String) throws {
        let processes = try Self.processes(matching: bundleIdentifier)
        guard !processes.isEmpty else { throw MeterError.noAudioProcess }

        let description = CATapDescription(monoMixdownOfProcesses: processes)
        description.name = "Mac Nexus Playback Meter"
        description.isPrivate = true
        description.muteBehavior = .unmuted

        var tap = AudioObjectID(kAudioObjectUnknown)
        try Self.check(AudioHardwareCreateProcessTap(description, &tap))
        var device = AudioObjectID(kAudioObjectUnknown)
        var proc: AudioDeviceIOProcID?
        do {
            var address = Self.address(kAudioTapPropertyFormat)
            var format = AudioStreamBasicDescription()
            var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            try Self.check(AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format))
            guard format.mFormatID == kAudioFormatLinearPCM,
                  format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
                  format.mBitsPerChannel == 32, format.mChannelsPerFrame == 1,
                  format.mSampleRate > 0 else { throw MeterError.unsupportedFormat }

            let properties: [String: Any] = [
                kAudioAggregateDeviceNameKey: "Mac Nexus Playback Meter",
                kAudioAggregateDeviceUIDKey: UUID().uuidString,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceTapAutoStartKey: false,
                kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString]]
            ]
            try Self.check(AudioHardwareCreateAggregateDevice(properties as CFDictionary, &device))

            let signal = PlaybackSignal(sampleRate: format.mSampleRate)
            try Self.check(AudioDeviceCreateIOProcIDWithBlock(&proc, device, nil) { _, input, _, _, _ in
                guard input.pointee.mNumberBuffers > 0,
                      let data = input.pointee.mBuffers.mData else { return }
                let frames = Int(input.pointee.mBuffers.mDataByteSize) / MemoryLayout<Float>.stride
                signal.process(UnsafeBufferPointer(start: data.assumingMemoryBound(to: Float.self), count: frames))
            })
            guard let proc else { throw MeterError.unsupportedFormat }
            try Self.check(AudioDeviceStart(device, proc))
            self.signal = signal
            self.ioProc = proc
            self.device = device
            self.tap = tap
        } catch {
            if let proc { AudioDeviceDestroyIOProcID(device, proc) }
            if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
            AudioHardwareDestroyProcessTap(tap)
            throw error
        }
    }

    deinit {
        AudioDeviceStop(device, ioProc)
        AudioDeviceDestroyIOProcID(device, ioProc)
        AudioHardwareDestroyAggregateDevice(device)
        AudioHardwareDestroyProcessTap(tap)
    }

    public func reading() -> Reading {
        signal.reading()
    }

    private static func processes(matching bundleIdentifier: String) throws -> [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var listAddress = address(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        try check(AudioObjectGetPropertyDataSize(system, &listAddress, 0, nil, &size))
        guard Int(size) >= MemoryLayout<AudioObjectID>.stride else { return [] }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.stride)
        try check(processes.withUnsafeMutableBytes { bytes in
            guard let address = bytes.baseAddress else { return noErr }
            return AudioObjectGetPropertyData(system, &listAddress, 0, nil, &size, address)
        })

        return processes.prefix(Int(size) / MemoryLayout<AudioObjectID>.stride).filter { process in
            var bundleAddress = address(kAudioProcessPropertyBundleID)
            var identifier: Unmanaged<CFString>?
            var size = UInt32(MemoryLayout.size(ofValue: identifier))
            let status = AudioObjectGetPropertyData(process, &bundleAddress, 0, nil, &size, &identifier)
            guard status == noErr, let identifier else { return false }
            let name = identifier.takeRetainedValue() as String
            return name == bundleIdentifier || name.hasPrefix(bundleIdentifier + ".")
        }
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        .init(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    private static func check(_ status: OSStatus) throws {
        guard status == noErr else { throw MeterError.coreAudio(status) }
    }

    public enum MeterError: LocalizedError {
        case noAudioProcess
        case unsupportedFormat
        case coreAudio(OSStatus)

        public var errorDescription: String? {
            switch self {
            case .noAudioProcess: return "Waiting for audio from this player."
            case .unsupportedFormat: return "This player’s audio format is unavailable to the timeline."
            case .coreAudio(let status): return "Playback audio is unavailable (\(status)). Check System Settings → Privacy & Security → Screen & System Audio Recording."
            }
        }
    }
}

/// Core Audio is the sole writer. The UI reads a packed pair of values through an atomic.
final class PlaybackSignal: @unchecked Sendable {
    private let coefficient: Float
    private let levels = Atomic<UInt64>(0)
    private var lowPass: Float = 0
    private var smoothedLevel: Float = 0
    private var smoothedBass: Float = 0

    init(sampleRate: Double) {
        coefficient = Float(1 - exp(-2 * .pi * 180 / sampleRate))
    }

    func process(_ samples: UnsafeBufferPointer<Float>) {
        guard !samples.isEmpty else { return }
        var total: Float = 0
        var low: Float = 0
        for sample in samples {
            let input = sample.isFinite ? sample : 0
            lowPass += coefficient * (input - lowPass)
            total += input * input
            low += lowPass * lowPass
        }
        let rms = sqrt(total / Float(samples.count))
        let level = rms < 0.001 ? 0 : min(1, pow(rms, 0.48) * 1.7)
        let bass = total > 0.0001 ? min(1, sqrt(low / total)) : 0
        smoothedLevel += (level - smoothedLevel) * (level > smoothedLevel ? 0.55 : 0.18)
        smoothedBass += (bass - smoothedBass) * 0.18
        let bits = UInt64(smoothedLevel.bitPattern) << 32 | UInt64(smoothedBass.bitPattern)
        levels.store(bits, ordering: .relaxed)
    }

    func reading() -> PlaybackAudioMeter.Reading {
        let bits = levels.load(ordering: .relaxed)
        return .init(level: Float(bitPattern: UInt32(bits >> 32)),
                     bass: Float(bitPattern: UInt32(truncatingIfNeeded: bits)))
    }
}
