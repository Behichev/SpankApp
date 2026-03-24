import Foundation
import IOKit
import IOKit.hid

private enum HelperConstants {
    static let machServiceName = "com.behichev.SpankApp.MotionAccessXPC"
}

private struct HelperMonitorConfiguration: Codable, Equatable {
    var minAmplitude: Double
    var cooldownMilliseconds: Int
}

private struct HelperTelemetryMessage: Codable, Equatable {
    var x: Double
    var y: Double
    var z: Double
    var delta: Double
    var timestamp: Date
}

private struct HelperDetectionMessage: Codable, Equatable {
    var amplitude: Double
    var severity: SlapSeverity
    var timestamp: Date
}

private struct HelperStateMessage: Codable, Equatable {
    var message: String
    var isError: Bool
    var isMonitoring: Bool
}

private struct HelperVector {
    var x: Double
    var y: Double
    var z: Double

    static let zero = HelperVector(x: 0, y: 0, z: 0)

    var magnitude: Double {
        sqrt((x * x) + (y * y) + (z * z))
    }

    static func + (lhs: HelperVector, rhs: HelperVector) -> HelperVector {
        HelperVector(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
    }

    static func - (lhs: HelperVector, rhs: HelperVector) -> HelperVector {
        HelperVector(x: lhs.x - rhs.x, y: lhs.y - rhs.y, z: lhs.z - rhs.z)
    }

    static func * (lhs: HelperVector, rhs: Double) -> HelperVector {
        HelperVector(x: lhs.x * rhs, y: lhs.y * rhs, z: lhs.z * rhs)
    }
}

private enum SlapSeverity: String, Codable {
    case light
    case medium
    case hard
}

@objc private protocol MotionAccessHelperProtocol {
    func ping(withReply reply: @escaping (NSString) -> Void)
    func startMonitoring(with configurationData: Data, withReply reply: @escaping (NSError?) -> Void)
    func updateConfiguration(_ configurationData: Data, withReply reply: @escaping (NSError?) -> Void)
    func stopMonitoring(withReply reply: @escaping () -> Void)
}

@objc private protocol MotionAccessEventSinkProtocol {
    func didEmitTelemetry(_ telemetryData: Data)
    func didDetectSlap(_ detectionData: Data)
    func didUpdateState(_ stateData: Data)
}

private struct RawAccelerometerSample {
    let timestamp: Date
    let xRaw: Int32
    let yRaw: Int32
    let zRaw: Int32

    var xG: Double { Double(xRaw) / 65_536.0 }
    var yG: Double { Double(yRaw) / 65_536.0 }
    var zG: Double { Double(zRaw) / 65_536.0 }
}

private enum SensorMonitorError: LocalizedError {
    case requiresRoot
    case noAccelerometerFound
    case driverWakeFailed(kern_return_t)
    case matchingFailed(kern_return_t)
    case hidOpenFailed(IOReturn)

    var errorDescription: String? {
        switch self {
        case .requiresRoot:
            return "The privileged helper is not running as root."
        case .noAccelerometerFound:
            return "No Apple SPU accelerometer device was found."
        case .driverWakeFailed(let code):
            return "Unable to wake Apple SPU sensor drivers. IOKit returned \(code)."
        case .matchingFailed(let code):
            return "IOKit device enumeration failed with code \(code)."
        case .hidOpenFailed(let code):
            return "Unable to open the HID device. IOKit returned \(code)."
        }
    }
}

private final class HelperSlapDetector {
    private var minAmplitude: Double
    private var cooldown: TimeInterval
    private var baseline = HelperVector.zero
    private var hasBaseline = false
    private var sampleCount = 0
    private var lastTriggerAt = Date.distantPast

    init(minAmplitude: Double, cooldown: TimeInterval) {
        self.minAmplitude = minAmplitude
        self.cooldown = cooldown
    }

    func update(minAmplitude: Double, cooldown: TimeInterval) {
        self.minAmplitude = minAmplitude
        self.cooldown = cooldown
    }

    func reset() {
        baseline = .zero
        hasBaseline = false
        sampleCount = 0
        lastTriggerAt = .distantPast
    }

    func process(_ sample: RawAccelerometerSample) -> (HelperTelemetryMessage, HelperDetectionMessage?) {
        let vector = HelperVector(x: sample.xG, y: sample.yG, z: sample.zG)
        sampleCount += 1

        if !hasBaseline {
            baseline = vector
            hasBaseline = true
            return (
                HelperTelemetryMessage(
                    x: vector.x,
                    y: vector.y,
                    z: vector.z,
                    delta: 0,
                    timestamp: sample.timestamp
                ),
                nil
            )
        }

        baseline = (baseline * 0.92) + (vector * 0.08)
        let deltaVector = vector - baseline
        let amplitude = deltaVector.magnitude
        let telemetry = HelperTelemetryMessage(
            x: vector.x,
            y: vector.y,
            z: vector.z,
            delta: amplitude,
            timestamp: sample.timestamp
        )

        guard sampleCount > 24 else {
            return (telemetry, nil)
        }

        guard amplitude >= minAmplitude else {
            return (telemetry, nil)
        }

        guard sample.timestamp.timeIntervalSince(lastTriggerAt) >= cooldown else {
            return (telemetry, nil)
        }

        lastTriggerAt = sample.timestamp
        let severity: SlapSeverity
        if amplitude < minAmplitude * 1.8 {
            severity = .light
        } else if amplitude < minAmplitude * 3.2 {
            severity = .medium
        } else {
            severity = .hard
        }

        return (
            telemetry,
            HelperDetectionMessage(
                amplitude: amplitude,
                severity: severity,
                timestamp: sample.timestamp
            )
        )
    }
}

private final class SPUSensorMonitor: NSObject {
    var onSample: ((RawAccelerometerSample) -> Void)?
    var onError: ((Error) -> Void)?

    private let stateLock = NSLock()
    private var workerThread: Thread?
    private var workerRunLoop: CFRunLoop?
    private var registrations: [DeviceRegistration] = []
    private var callbackContext: Unmanaged<AccelerometerCallbackContext>?
    private var decimationCounter = 0

    func start() throws {
        guard geteuid() == 0 else {
            throw SensorMonitorError.requiresRoot
        }

        stateLock.lock()
        defer { stateLock.unlock() }

        guard workerThread == nil else { return }

        let thread = Thread { [weak self] in
            self?.runWorker()
        }
        thread.name = "com.behichev.spankapp.helper.sensor"
        thread.qualityOfService = .userInitiated
        workerThread = thread
        thread.start()
    }

    func stop() {
        stateLock.lock()
        let runLoop = workerRunLoop
        workerThread = nil
        stateLock.unlock()

        guard let runLoop else { return }

        CFRunLoopPerformBlock(runLoop, CFRunLoopMode.defaultMode.rawValue) {
            CFRunLoopStop(runLoop)
        }
        CFRunLoopWakeUp(runLoop)
    }

    private func runWorker() {
        autoreleasepool {
            callbackContext = Unmanaged.passRetained(AccelerometerCallbackContext(owner: self))
            let runLoop = CFRunLoopGetCurrent()

            stateLock.lock()
            workerRunLoop = runLoop
            stateLock.unlock()

            do {
                try wakeSPUDrivers()
                try registerAccelerometerDevices(context: callbackContext?.toOpaque())
                CFRunLoopRun()
            } catch {
                onError?(error)
            }

            cleanupRegisteredDevices()

            if let callbackContext {
                callbackContext.release()
                self.callbackContext = nil
            }

            stateLock.lock()
            workerRunLoop = nil
            stateLock.unlock()
        }
    }

    private func wakeSPUDrivers() throws {
        guard let matching = IOServiceMatching("AppleSPUHIDDriver") else {
            throw SensorMonitorError.noAccelerometerFound
        }

        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard result == KERN_SUCCESS else {
            throw SensorMonitorError.driverWakeFailed(result)
        }
        defer { IOObjectRelease(iterator) }

        while true {
            let service = IOIteratorNext(iterator)
            guard service != 0 else { break }
            defer { IOObjectRelease(service) }

            IORegistryEntrySetCFProperty(service, "SensorPropertyReportingState" as CFString, NSNumber(value: 1) as CFTypeRef)
            IORegistryEntrySetCFProperty(service, "SensorPropertyPowerState" as CFString, NSNumber(value: 1) as CFTypeRef)
            IORegistryEntrySetCFProperty(service, "ReportInterval" as CFString, NSNumber(value: 1_000) as CFTypeRef)
        }
    }

    private func registerAccelerometerDevices(context: UnsafeMutableRawPointer?) throws {
        guard let matching = IOServiceMatching("AppleSPUHIDDevice") else {
            throw SensorMonitorError.noAccelerometerFound
        }

        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard result == KERN_SUCCESS else {
            throw SensorMonitorError.matchingFailed(result)
        }
        defer { IOObjectRelease(iterator) }

        var found = false

        while true {
            let service = IOIteratorNext(iterator)
            guard service != 0 else { break }
            defer { IOObjectRelease(service) }

            guard
                integerProperty(named: "PrimaryUsagePage", service: service) == 0xFF00,
                integerProperty(named: "PrimaryUsage", service: service) == 3
            else {
                continue
            }

            guard let hidDevice = IOHIDDeviceCreate(kCFAllocatorDefault, service) else {
                continue
            }

            let openResult = IOHIDDeviceOpen(hidDevice, IOOptionBits(kIOHIDOptionsTypeNone))
            guard openResult == kIOReturnSuccess else {
                throw SensorMonitorError.hidOpenFailed(openResult)
            }

            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4_096)
            buffer.initialize(repeating: 0, count: 4_096)

            IOHIDDeviceRegisterInputReportCallback(
                hidDevice,
                buffer,
                4_096,
                accelerometerReportCallback,
                context
            )
            IOHIDDeviceScheduleWithRunLoop(
                hidDevice,
                CFRunLoopGetCurrent(),
                CFRunLoopMode.defaultMode.rawValue
            )

            registrations.append(
                DeviceRegistration(device: hidDevice, buffer: buffer)
            )
            found = true
        }

        if !found {
            throw SensorMonitorError.noAccelerometerFound
        }
    }

    private func integerProperty(named key: String, service: io_service_t) -> Int64? {
        guard
            let property = IORegistryEntryCreateCFProperty(
                service,
                key as CFString,
                kCFAllocatorDefault,
                0
            )?.takeRetainedValue()
        else {
            return nil
        }

        return (property as? NSNumber)?.int64Value
    }

    fileprivate func handleInputReport(
        report: UnsafeMutablePointer<UInt8>,
        length: Int
    ) {
        guard length == 22 else { return }

        decimationCounter += 1
        guard decimationCounter >= 8 else { return }
        decimationCounter = 0

        let x = parseLittleEndianInt32(from: report, offset: 6)
        let y = parseLittleEndianInt32(from: report, offset: 10)
        let z = parseLittleEndianInt32(from: report, offset: 14)

        onSample?(
            RawAccelerometerSample(
                timestamp: Date(),
                xRaw: x,
                yRaw: y,
                zRaw: z
            )
        )
    }

    private func parseLittleEndianInt32(
        from pointer: UnsafeMutablePointer<UInt8>,
        offset: Int
    ) -> Int32 {
        let b0 = UInt32(pointer[offset])
        let b1 = UInt32(pointer[offset + 1]) << 8
        let b2 = UInt32(pointer[offset + 2]) << 16
        let b3 = UInt32(pointer[offset + 3]) << 24
        return Int32(bitPattern: b0 | b1 | b2 | b3)
    }

    private func cleanupRegisteredDevices() {
        for registration in registrations {
            IOHIDDeviceUnscheduleFromRunLoop(
                registration.device,
                CFRunLoopGetCurrent(),
                CFRunLoopMode.defaultMode.rawValue
            )
            IOHIDDeviceClose(registration.device, IOOptionBits(kIOHIDOptionsTypeNone))
            registration.buffer.deinitialize(count: 4_096)
            registration.buffer.deallocate()
        }
        registrations.removeAll()
    }
}

private final class DeviceRegistration {
    let device: IOHIDDevice
    let buffer: UnsafeMutablePointer<UInt8>

    init(device: IOHIDDevice, buffer: UnsafeMutablePointer<UInt8>) {
        self.device = device
        self.buffer = buffer
    }
}

private final class AccelerometerCallbackContext {
    unowned let owner: SPUSensorMonitor

    init(owner: SPUSensorMonitor) {
        self.owner = owner
    }
}

private func accelerometerReportCallback(
    context: UnsafeMutableRawPointer?,
    _: IOReturn,
    _: UnsafeMutableRawPointer?,
    _: IOHIDReportType,
    _: UInt32,
    report: UnsafeMutablePointer<UInt8>,
    reportLength: CFIndex
) {
    guard let context else { return }

    let callbackContext = Unmanaged<AccelerometerCallbackContext>
        .fromOpaque(context)
        .takeUnretainedValue()

    callbackContext.owner.handleInputReport(report: report, length: reportLength)
}

private final class MotionAccessHelperService: NSObject, NSXPCListenerDelegate, MotionAccessHelperProtocol {
    private let listener = NSXPCListener(machServiceName: HelperConstants.machServiceName)
    private let sensorMonitor = SPUSensorMonitor()
    private let detector = HelperSlapDetector(minAmplitude: 0.12, cooldown: 0.75)
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let connections = NSHashTable<NSXPCConnection>.weakObjects()

    private var isMonitoring = false
    private var lastTelemetryTimestamp = Date.distantPast

    override init() {
        super.init()

        sensorMonitor.onSample = { [weak self] sample in
            self?.consume(sample)
        }
        sensorMonitor.onError = { [weak self] error in
            self?.isMonitoring = false
            self?.broadcastState(
                HelperStateMessage(
                    message: error.localizedDescription,
                    isError: true,
                    isMonitoring: false
                )
            )
        }
    }

    func run() {
        listener.delegate = self
        listener.resume()
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection newConnection: NSXPCConnection) -> Bool {
        newConnection.exportedInterface = NSXPCInterface(with: MotionAccessHelperProtocol.self)
        newConnection.exportedObject = self
        newConnection.remoteObjectInterface = NSXPCInterface(with: MotionAccessEventSinkProtocol.self)
        newConnection.invalidationHandler = { [weak self, weak newConnection] in
            guard let self, let newConnection else { return }
            self.connections.remove(newConnection)
        }
        connections.add(newConnection)
        newConnection.resume()
        return true
    }

    func ping(withReply reply: @escaping (NSString) -> Void) {
        reply("MotionAccessHelper alive")
    }

    func startMonitoring(with configurationData: Data, withReply reply: @escaping (NSError?) -> Void) {
        do {
            let configuration = try decoder.decode(HelperMonitorConfiguration.self, from: configurationData)
            detector.reset()
            detector.update(
                minAmplitude: configuration.minAmplitude,
                cooldown: Double(configuration.cooldownMilliseconds) / 1_000
            )

            if !isMonitoring {
                try sensorMonitor.start()
                isMonitoring = true
            }

            broadcastState(
                HelperStateMessage(
                    message: "Privileged motion monitor active.",
                    isError: false,
                    isMonitoring: true
                )
            )
            reply(nil)
        } catch {
            reply(error as NSError)
        }
    }

    func updateConfiguration(_ configurationData: Data, withReply reply: @escaping (NSError?) -> Void) {
        do {
            let configuration = try decoder.decode(HelperMonitorConfiguration.self, from: configurationData)
            detector.update(
                minAmplitude: configuration.minAmplitude,
                cooldown: Double(configuration.cooldownMilliseconds) / 1_000
            )
            reply(nil)
        } catch {
            reply(error as NSError)
        }
    }

    func stopMonitoring(withReply reply: @escaping () -> Void) {
        sensorMonitor.stop()
        detector.reset()
        isMonitoring = false
        broadcastState(
            HelperStateMessage(
                message: "Privileged motion monitor stopped.",
                isError: false,
                isMonitoring: false
            )
        )
        reply()
    }

    private func consume(_ sample: RawAccelerometerSample) {
        guard isMonitoring else { return }

        let (telemetry, detection) = detector.process(sample)

        if telemetry.timestamp.timeIntervalSince(lastTelemetryTimestamp) >= 0.1 {
            lastTelemetryTimestamp = telemetry.timestamp
            broadcastTelemetry(telemetry)
        }

        if let detection {
            broadcastDetection(detection)
        }
    }

    private func broadcastTelemetry(_ message: HelperTelemetryMessage) {
        guard let payload = try? encoder.encode(message) else { return }
        for connection in connections.allObjects {
            let sink = connection.remoteObjectProxyWithErrorHandler { _ in } as? MotionAccessEventSinkProtocol
            sink?.didEmitTelemetry(payload)
        }
    }

    private func broadcastDetection(_ message: HelperDetectionMessage) {
        guard let payload = try? encoder.encode(message) else { return }
        for connection in connections.allObjects {
            let sink = connection.remoteObjectProxyWithErrorHandler { _ in } as? MotionAccessEventSinkProtocol
            sink?.didDetectSlap(payload)
        }
    }

    private func broadcastState(_ message: HelperStateMessage) {
        guard let payload = try? encoder.encode(message) else { return }
        for connection in connections.allObjects {
            let sink = connection.remoteObjectProxyWithErrorHandler { _ in } as? MotionAccessEventSinkProtocol
            sink?.didUpdateState(payload)
        }
    }
}

private let service = MotionAccessHelperService()
service.run()
RunLoop.current.run()
