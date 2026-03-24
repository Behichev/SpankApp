//
//  MotionAccessHelperManager.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import Foundation
import Security
import ServiceManagement

enum MotionAccessAuthorizationError: LocalizedError {
    case authorizationCreationFailed(OSStatus)
    case authorizationDenied(OSStatus)
    case registrationFailed(String)

    var errorDescription: String? {
        switch self {
        case .authorizationCreationFailed(let status):
            return "Unable to initialize macOS authorization services. Status: \(status)."
        case .authorizationDenied(let status):
            return "Administrator authorization was denied or cancelled. Status: \(status)."
        case .registrationFailed(let description):
            return description
        }
    }
}

final class MotionAccessHelperManager {
    @available(macOS 13, *)
    private lazy var service = SMAppService.daemon(
        plistName: MotionAccessConstants.launchDaemonPlistName
    )

    func currentStatus() -> HelperRegistrationStatus {
        guard #available(macOS 13, *) else {
            return .unavailable
        }

        switch service.status {
        case .enabled:
            return .enabled
        case .requiresApproval:
            return .requiresApproval
        case .notRegistered:
            return .notRegistered
        case .notFound:
            return .notFound
        @unknown default:
            return .notFound
        }
    }

    func enableMotionAccess() throws -> HelperRegistrationStatus {
        guard #available(macOS 13, *) else {
            return .unavailable
        }

        try requestAdministratorAuthorization()

        do {
            try service.register()
        } catch {
            let status = currentStatus()
            if status == .requiresApproval {
                return status
            }
            throw MotionAccessAuthorizationError.registrationFailed(error.localizedDescription)
        }

        return currentStatus()
    }

    func openSystemSettings() {
        guard #available(macOS 13, *) else { return }
        SMAppService.openSystemSettingsLoginItems()
    }

    private func requestAdministratorAuthorization() throws {
        var authorizationRef: AuthorizationRef?
        let createStatus = AuthorizationCreate(nil, nil, [], &authorizationRef)
        guard createStatus == errAuthorizationSuccess, let authorizationRef else {
            throw MotionAccessAuthorizationError.authorizationCreationFailed(createStatus)
        }
        defer {
            AuthorizationFree(authorizationRef, .destroyRights)
        }

        let authStatus = kSMRightBlessPrivilegedHelper.withCString { rightName in
            var item = AuthorizationItem(
                name: rightName,
                valueLength: 0,
                value: nil,
                flags: 0
            )
            return withUnsafeMutablePointer(to: &item) { itemPointer in
                var rights = AuthorizationRights(count: 1, items: itemPointer)
                let flags: AuthorizationFlags = [
                    .interactionAllowed,
                    .preAuthorize,
                    .extendRights
                ]
                return AuthorizationCopyRights(
                    authorizationRef,
                    &rights,
                    nil,
                    flags,
                    nil
                )
            }
        }

        guard authStatus == errAuthorizationSuccess else {
            throw MotionAccessAuthorizationError.authorizationDenied(authStatus)
        }
    }
}

final class MotionAccessHelperClient {
    var onTelemetry: ((HelperTelemetryMessage) -> Void)?
    var onDetection: ((HelperDetectionMessage) -> Void)?
    var onState: ((HelperStateMessage) -> Void)?
    var onConnectionInvalidated: (() -> Void)?

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let eventSink = MotionAccessEventSink()
    private var connection: NSXPCConnection?

    init() {
        eventSink.onTelemetry = { [weak self] data in
            self?.consumeTelemetry(data)
        }
        eventSink.onDetection = { [weak self] data in
            self?.consumeDetection(data)
        }
        eventSink.onState = { [weak self] data in
            self?.consumeState(data)
        }
    }

    func ping(completion: @escaping (Result<String, Error>) -> Void) {
        guard let proxy = helperProxy(onError: { completion(.failure($0)) }) else { return }
        proxy.ping { response in
            completion(.success(response as String))
        }
    }

    func startMonitoring(
        with configuration: HelperMonitorConfiguration,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard
            let payload = try? encoder.encode(configuration),
            let proxy = helperProxy(onError: { completion(.failure($0)) })
        else {
            completion(.failure(MotionAccessHelperError.encodingFailed))
            return
        }

        proxy.startMonitoring(with: payload) { error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }

    func updateConfiguration(
        with configuration: HelperMonitorConfiguration,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard
            let payload = try? encoder.encode(configuration),
            let proxy = helperProxy(onError: { completion(.failure($0)) })
        else {
            completion(.failure(MotionAccessHelperError.encodingFailed))
            return
        }

        proxy.updateConfiguration(payload) { error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(()))
            }
        }
    }

    func stopMonitoring(completion: @escaping () -> Void) {
        guard let proxy = helperProxy(onError: { _ in completion() }) else {
            completion()
            return
        }

        proxy.stopMonitoring {
            completion()
        }
    }

    private func helperProxy(
        onError errorHandler: @escaping (Error) -> Void
    ) -> MotionAccessHelperProtocol? {
        guard #available(macOS 13, *) else {
            errorHandler(MotionAccessHelperError.unavailable)
            return nil
        }

        connectIfNeeded()

        guard let connection else {
            errorHandler(MotionAccessHelperError.noConnection)
            return nil
        }

        return connection.remoteObjectProxyWithErrorHandler { error in
            errorHandler(error)
        } as? MotionAccessHelperProtocol
    }

    private func connectIfNeeded() {
        guard connection == nil else { return }
        guard #available(macOS 13, *) else { return }

        let connection = NSXPCConnection(
            machServiceName: MotionAccessConstants.machServiceName,
            options: .privileged
        )
        connection.remoteObjectInterface = NSXPCInterface(
            with: MotionAccessHelperProtocol.self
        )
        connection.exportedInterface = NSXPCInterface(
            with: MotionAccessEventSinkProtocol.self
        )
        connection.exportedObject = eventSink
        connection.invalidationHandler = { [weak self] in
            self?.handleConnectionInvalidation()
        }
        connection.interruptionHandler = { [weak self] in
            self?.handleConnectionInvalidation()
        }
        connection.resume()
        self.connection = connection
    }

    private func handleConnectionInvalidation() {
        connection = nil
        onConnectionInvalidated?()
    }

    private func consumeTelemetry(_ data: Data) {
        guard let message = try? decoder.decode(HelperTelemetryMessage.self, from: data) else {
            return
        }
        onTelemetry?(message)
    }

    private func consumeDetection(_ data: Data) {
        guard let message = try? decoder.decode(HelperDetectionMessage.self, from: data) else {
            return
        }
        onDetection?(message)
    }

    private func consumeState(_ data: Data) {
        guard let message = try? decoder.decode(HelperStateMessage.self, from: data) else {
            return
        }
        onState?(message)
    }
}

private final class MotionAccessEventSink: NSObject, MotionAccessEventSinkProtocol {
    var onTelemetry: ((Data) -> Void)?
    var onDetection: ((Data) -> Void)?
    var onState: ((Data) -> Void)?

    func didEmitTelemetry(_ telemetryData: Data) {
        onTelemetry?(telemetryData)
    }

    func didDetectSlap(_ detectionData: Data) {
        onDetection?(detectionData)
    }

    func didUpdateState(_ stateData: Data) {
        onState?(stateData)
    }
}
