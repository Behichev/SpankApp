//
//  AudioResponseEngine.swift
//  SpankApp
//
//  Created by Ivan Behichev on 24.03.2026.
//

import AVFoundation
import Foundation

final class AudioResponseEngine {
    private let speechSynthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?

    func play(
        response: ResponseDescriptor,
        amplitude: Double,
        speed: Double,
        volumeScaling: Bool
    ) {
        let volume = volumeScaling ? mappedVolume(for: amplitude) : 1.0

        if let audioURL = response.audioURL {
            playAudioFile(audioURL, speed: speed, volume: volume)
            return
        }

        if let spokenText = response.spokenText {
            speak(spokenText, speed: speed, volume: volume)
        }
    }

    private func speak(_ text: String, speed: Double, volume: Double) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = Float(clamped(speed * 0.38, min: 0.18, max: 0.62))
        utterance.volume = Float(clamped(volume, min: 0.05, max: 1.0))

        speechSynthesizer.stopSpeaking(at: .immediate)
        speechSynthesizer.speak(utterance)
    }

    private func playAudioFile(_ url: URL, speed: Double, volume: Double) {
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.enableRate = true
            player.rate = Float(clamped(speed, min: 0.5, max: 2.0))
            player.volume = Float(clamped(volume, min: 0.05, max: 1.0))
            player.prepareToPlay()
            player.play()
            audioPlayer = player
        } catch {
            speak("Failed to play custom clip.", speed: 1.0, volume: 0.8)
        }
    }

    private func mappedVolume(for amplitude: Double) -> Double {
        let minAmplitude = 0.05
        let maxAmplitude = 0.80

        if amplitude <= minAmplitude {
            return 0.125
        }

        if amplitude >= maxAmplitude {
            return 1.0
        }

        let normalized = (amplitude - minAmplitude) / (maxAmplitude - minAmplitude)
        let curved = log(1 + (normalized * 99)) / log(100)
        return 0.125 + (curved * 0.875)
    }

    private func clamped(_ value: Double, min lowerBound: Double, max upperBound: Double) -> Double {
        Swift.max(lowerBound, Swift.min(value, upperBound))
    }
}

enum ResponseLibrary {
    static let pain = [
        "Ow.",
        "Hey, easy.",
        "That was rude.",
        "Please stop hitting the laptop.",
        "I felt that.",
        "Not the aluminum shell.",
        "That one landed.",
        "This machine did nothing wrong.",
        "Calm down.",
        "That is enough."
    ]

    static let sexy = [
        "Oh.",
        "Again?",
        "That got my attention.",
        "You are escalating this quickly.",
        "We are not de-escalating.",
        "That was deliberate.",
        "You really committed to that one.",
        "Okay, this is getting intense.",
        "You are fully in the bit now.",
        "This has become a pattern.",
        "That was absurdly confident.",
        "You are maxing out the curve."
    ]

    static let halo = [
        "Spartan down.",
        "Respawn pending.",
        "Mission failed.",
        "Shield collapse confirmed.",
        "Vital signs critical.",
        "Combat loss recorded.",
        "Armor integrity gone.",
        "Unit eliminated.",
        "Round over.",
        "Try again, soldier."
    ]

    static func randomLine(for mode: SpankMode) -> String {
        switch mode {
        case .pain:
            pain.randomElement() ?? "Ow."
        case .halo:
            halo.randomElement() ?? "Spartan down."
        case .sexy:
            sexy.first ?? "Oh."
        case .custom:
            "Custom clip"
        }
    }
}
