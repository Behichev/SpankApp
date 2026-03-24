//
//  SPUSensorMonitor.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import CoreFoundation
import Foundation
import IOKit
import IOKit.hid

struct RawAccelerometerSample {
    let timestamp: Date
    let xRaw: Int32
    let yRaw: Int32
    let zRaw: Int32

    var xG: Double { Double(xRaw) / 65_536.0 }
    var yG: Double { Double(yRaw) / 65_536.0 }
    var zG: Double { Double(zRaw) / 65_536.0 }
}

enum SPUSensorMonitorError: LocalizedError {
    case requiresRoot
    case noAccelerometerFound
    case driverWakeFailed(kern_return_t)
    case matchingFailed(kern_return_t)
    case hidOpenFailed(IOReturn)

    var errorDescription: String? {
        switch self {
        case .requiresRoot:
            return "Direct Apple SPU HID access requires root privileges. Launch the app via a privileged helper or run it as root for this MVP."
        case .noAccelerometerFound:
            return "No Apple SPU accelerometer device was found. This app expects a supported Apple Silicon MacBook."
        case .driverWakeFailed(let code):
            return "Unable to wake Apple SPU sensor drivers. IOKit returned \(code)."
        case .matchingFailed(let code):
            return "IOKit device enumeration failed with code \(code)."
        case .hidOpenFailed(let code):
            return "Unable to open the HID device. IOKit returned \(code)."
        }
    }
}

final class SPUSensorMonitor: NSObject {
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
            throw SPUSensorMonitorError.requiresRoot
        }

        stateLock.lock()
        defer { stateLock.unlock() }

        guard workerThread == nil else { return }

        let thread = Thread { [weak self] in
            self?.runWorker()
        }
        thread.name = "com.behichev.spankapp.sensor"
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
            throw SPUSensorMonitorError.noAccelerometerFound
        }

        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard result == KERN_SUCCESS else {
            throw SPUSensorMonitorError.driverWakeFailed(result)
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
            throw SPUSensorMonitorError.noAccelerometerFound
        }

        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard result == KERN_SUCCESS else {
            throw SPUSensorMonitorError.matchingFailed(result)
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
                throw SPUSensorMonitorError.hidOpenFailed(openResult)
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
            throw SPUSensorMonitorError.noAccelerometerFound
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
    guard let context else {
        return
    }

    let callbackContext = Unmanaged<AccelerometerCallbackContext>
        .fromOpaque(context)
        .takeUnretainedValue()

    callbackContext.owner.handleInputReport(report: report, length: reportLength)
}
