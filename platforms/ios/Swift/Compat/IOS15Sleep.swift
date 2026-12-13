// IOS15Sleep.swift
// Compatibility helpers for iOS 15.2+

import Foundation

enum IOS15Sleep {

    enum SleepError: Error {
        case invalidDuration
    }

    private static func nanoseconds(
        _ value: Double,
        multiplier: Double
    ) throws -> UInt64 {

        guard value.isFinite,
              value >= 0 else {
            throw SleepError.invalidDuration
        }

        let result = value * multiplier

        guard result.isFinite,
              result >= 0,
              result < Double(UInt64.max) else {
            throw SleepError.invalidDuration
        }

        return UInt64(result.rounded(.up))
    }

    static func milliseconds<T: BinaryInteger>(
        _ value: T
    ) async throws {
        try await milliseconds(Double(value))
    }

    static func milliseconds<T: BinaryFloatingPoint>(
        _ value: T
    ) async throws {
        try await Task.sleep(
            nanoseconds: nanoseconds(
                Double(value),
                multiplier: 1_000_000
            )
        )
    }

    static func seconds<T: BinaryInteger>(
        _ value: T
    ) async throws {
        try await seconds(Double(value))
    }

    static func seconds<T: BinaryFloatingPoint>(
        _ value: T
    ) async throws {
        try await Task.sleep(
            nanoseconds: nanoseconds(
                Double(value),
                multiplier: 1_000_000_000
            )
        )
    }
}

extension IOS15Sleep {

    static func duration(_ value: Duration) async throws {

        let components = value.components

        let seconds = Double(components.seconds)
        let fractionalSeconds =
            Double(components.attoseconds) / 1_000_000_000_000_000_000

        let totalSeconds = seconds + fractionalSeconds

        guard totalSeconds.isFinite,
              totalSeconds >= 0,
              totalSeconds < Double(UInt64.max) / 1_000_000_000 else {
            throw SleepError.invalidDuration
        }

        let nanoseconds = UInt64(
            (totalSeconds * 1_000_000_000).rounded(.up)
        )

        try await Task.sleep(nanoseconds: nanoseconds)
    }
}
