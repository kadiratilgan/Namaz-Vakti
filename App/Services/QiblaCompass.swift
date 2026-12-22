import Foundation

/// A heading reading and its reference must always be updated together.
struct CompassReading: Equatable {
    enum Reference: Equatable { case geographic, magnetic }
    let heading: Double?
    let reference: Reference?
    let accuracy: Double
    let magneticHeading: Double?

    init(trueHeading: Double, magneticHeading: Double, accuracy: Double) {
        self.accuracy = accuracy
        self.magneticHeading = Self.valid(magneticHeading) ? Self.normalize(magneticHeading) : nil
        if Self.valid(trueHeading) {
            heading = Self.normalize(trueHeading)
            reference = .geographic
        } else if Self.valid(magneticHeading) {
            heading = Self.normalize(magneticHeading)
            reference = .magnetic
        } else {
            heading = nil
            reference = nil
        }
    }

    /// Losing location authorization must not discard a valid magnetometer measurement.
    func magneticOnly() -> CompassReading {
        CompassReading(trueHeading: -1, magneticHeading: magneticHeading ?? -1, accuracy: accuracy)
    }

    private static func valid(_ value: Double) -> Bool { value.isFinite && (0...360).contains(value) }

    static func normalize(_ value: Double) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }
}

struct QiblaGuidance {
    enum Quality: Equatable { case waiting, unavailable, calibration, correctionUnavailable, approximate, good }
    let quality: Quality
    let heading: Double?
    let difference: Double?
    let usedMagneticCorrection: Bool
    let accuracy: Double?
    /// What the compass dial shows: always the best available direction, even while the sensor
    /// still needs calibration (the 1.4 behaviour). Quality only decides the notices and the haptic.
    let displayHeading: Double?
    let displayDifference: Double?

    /// Facing the qibla within 3° on the dial, as long as the sensor is not uncalibrated.
    var isFacing: Bool {
        guard quality != .calibration, let displayDifference else { return false }
        return abs(displayDifference) <= 3
    }

    /// Approximate magnetic estimates never trigger a precise alignment or haptic confirmation.
    var isNear: Bool {
        guard quality == .good, let difference, let accuracy else { return false }
        return abs(difference) <= 3 && abs(difference) + accuracy <= 10
    }

    /// Signed clockwise turn from the top of the phone to the Kaaba, never the north bearing.
    static func turnAngle(qibla: Double, heading: Double) -> Double {
        CompassReading.normalize(qibla - heading + 180) - 180
    }

    init(reading: CompassReading?, qibla: Double, declination: Double?, supported: Bool = true,
         locationVerified: Bool = true, readingFresh: Bool = true) {
        var quality: Quality = supported ? .waiting : .unavailable
        var heading: Double?
        var difference: Double?
        var usedMagneticCorrection = false
        var accuracy: Double?
        if supported, let reading {
            if !reading.accuracy.isFinite || !(0...90).contains(reading.accuracy) || reading.heading == nil || !qibla.isFinite {
                quality = .calibration
            } else if let raw = reading.heading {
                accuracy = reading.accuracy
                if reading.reference == .geographic {
                    heading = raw
                    quality = reading.accuracy <= 10 && locationVerified && readingFresh ? .good : .approximate
                } else if let declination, declination.isFinite {
                    // True bearing = magnetic bearing + east-positive declination.
                    heading = CompassReading.normalize(raw + declination)
                    usedMagneticCorrection = true
                    quality = .approximate // selected-city position and field model add uncertainty.
                } else {
                    // Do not mix magnetic north with the geographic qibla bearing.
                    quality = .correctionUnavailable
                }
                if let heading {
                    difference = Self.turnAngle(qibla: qibla, heading: heading)
                }
            }
        }
        var displayHeading = heading
        if displayHeading == nil, supported, let reading, let raw = reading.heading {
            // Uncalibrated or uncorrected readings still turn the dial, as in 1.4.
            if reading.reference == .magnetic, let declination, declination.isFinite {
                displayHeading = CompassReading.normalize(raw + declination)
            } else {
                displayHeading = raw
            }
        }
        self.displayHeading = displayHeading
        self.displayDifference = qibla.isFinite ? displayHeading.map { Self.turnAngle(qibla: qibla, heading: $0) } : nil
        self.quality = quality
        self.heading = heading
        self.difference = difference
        self.usedMagneticCorrection = usedMagneticCorrection
        self.accuracy = accuracy
    }
}

/// NOAA/NCEI & BGS World Magnetic Model 2025, degree/order 12, at the selected city's
/// WGS84 coordinates (sea-level altitude by default). No network or location permission.
/// Model valid 2025–2030; declination is not reliable in weak horizontal magnetic fields.
/// Numerical reference: https://www.ncei.noaa.gov/products/world-magnetic-model
/// Coefficients: WMM2025 (epoch 2025.0, release 2024-11-13), public scientific model data.
/// Independent spherical harmonic evaluation; checked against official WMM2025 test values.
enum MagneticDeclination {
    private struct Coefficient {
        let n: Int, m: Int
        let g: Double, h: Double, dg: Double, dh: Double
        var schmidt: Double {
            var ratio = 1.0
            if m > 0 {
                for k in (n - m + 1)...(n + m) { ratio /= Double(k) }
            }
            return sqrt((m == 0 ? 1 : 2) * ratio)
        }
    }

    private static let coefficients: [Coefficient] = """
    1 0 -29351.8 0.0 12.0 0.0
    1 1 -1410.8 4545.4 9.7 -21.5
    2 0 -2556.6 0.0 -11.6 0.0
    2 1 2951.1 -3133.6 -5.2 -27.7
    2 2 1649.3 -815.1 -8.0 -12.1
    3 0 1361.0 0.0 -1.3 0.0
    3 1 -2404.1 -56.6 -4.2 4.0
    3 2 1243.8 237.5 0.4 -0.3
    3 3 453.6 -549.5 -15.6 -4.1
    4 0 895.0 0.0 -1.6 0.0
    4 1 799.5 278.6 -2.4 -1.1
    4 2 55.7 -133.9 -6.0 4.1
    4 3 -281.1 212.0 5.6 1.6
    4 4 12.1 -375.6 -7.0 -4.4
    5 0 -233.2 0.0 0.6 0.0
    5 1 368.9 45.4 1.4 -0.5
    5 2 187.2 220.2 0.0 2.2
    5 3 -138.7 -122.9 0.6 0.4
    5 4 -142.0 43.0 2.2 1.7
    5 5 20.9 106.1 0.9 1.9
    6 0 64.4 0.0 -0.2 0.0
    6 1 63.8 -18.4 -0.4 0.3
    6 2 76.9 16.8 0.9 -1.6
    6 3 -115.7 48.8 1.2 -0.4
    6 4 -40.9 -59.8 -0.9 0.9
    6 5 14.9 10.9 0.3 0.7
    6 6 -60.7 72.7 0.9 0.9
    7 0 79.5 0.0 -0.0 0.0
    7 1 -77.0 -48.9 -0.1 0.6
    7 2 -8.8 -14.4 -0.1 0.5
    7 3 59.3 -1.0 0.5 -0.8
    7 4 15.8 23.4 -0.1 0.0
    7 5 2.5 -7.4 -0.8 -1.0
    7 6 -11.1 -25.1 -0.8 0.6
    7 7 14.2 -2.3 0.8 -0.2
    8 0 23.2 0.0 -0.1 0.0
    8 1 10.8 7.1 0.2 -0.2
    8 2 -17.5 -12.6 0.0 0.5
    8 3 2.0 11.4 0.5 -0.4
    8 4 -21.7 -9.7 -0.1 0.4
    8 5 16.9 12.7 0.3 -0.5
    8 6 15.0 0.7 0.2 -0.6
    8 7 -16.8 -5.2 -0.0 0.3
    8 8 0.9 3.9 0.2 0.2
    9 0 4.6 0.0 -0.0 0.0
    9 1 7.8 -24.8 -0.1 -0.3
    9 2 3.0 12.2 0.1 0.3
    9 3 -0.2 8.3 0.3 -0.3
    9 4 -2.5 -3.3 -0.3 0.3
    9 5 -13.1 -5.2 0.0 0.2
    9 6 2.4 7.2 0.3 -0.1
    9 7 8.6 -0.6 -0.1 -0.2
    9 8 -8.7 0.8 0.1 0.4
    9 9 -12.9 10.0 -0.1 0.1
    10 0 -1.3 0.0 0.1 0.0
    10 1 -6.4 3.3 0.0 0.0
    10 2 0.2 0.0 0.1 -0.0
    10 3 2.0 2.4 0.1 -0.2
    10 4 -1.0 5.3 -0.0 0.1
    10 5 -0.6 -9.1 -0.3 -0.1
    10 6 -0.9 0.4 0.0 0.1
    10 7 1.5 -4.2 -0.1 0.0
    10 8 0.9 -3.8 -0.1 -0.1
    10 9 -2.7 0.9 -0.0 0.2
    10 10 -3.9 -9.1 -0.0 -0.0
    11 0 2.9 0.0 0.0 0.0
    11 1 -1.5 0.0 -0.0 -0.0
    11 2 -2.5 2.9 0.0 0.1
    11 3 2.4 -0.6 0.0 -0.0
    11 4 -0.6 0.2 0.0 0.1
    11 5 -0.1 0.5 -0.1 -0.0
    11 6 -0.6 -0.3 0.0 -0.0
    11 7 -0.1 -1.2 -0.0 0.1
    11 8 1.1 -1.7 -0.1 -0.0
    11 9 -1.0 -2.9 -0.1 0.0
    11 10 -0.2 -1.8 -0.1 0.0
    11 11 2.6 -2.3 -0.1 0.0
    12 0 -2.0 0.0 0.0 0.0
    12 1 -0.2 -1.3 0.0 -0.0
    12 2 0.3 0.7 -0.0 0.0
    12 3 1.2 1.0 -0.0 -0.1
    12 4 -1.3 -1.4 -0.0 0.1
    12 5 0.6 -0.0 -0.0 -0.0
    12 6 0.6 0.6 0.1 -0.0
    12 7 0.5 -0.1 -0.0 -0.0
    12 8 -0.1 0.8 0.0 0.0
    12 9 -0.4 0.1 0.0 -0.0
    12 10 -0.2 -1.0 -0.1 -0.0
    12 11 -1.3 0.1 -0.0 0.0
    12 12 -0.7 0.2 -0.1 -0.1
    """.split(separator: "\n").compactMap { row in
        let values = row.split(whereSeparator: \.isWhitespace).compactMap { Double($0) }
        guard values.count == 6 else { return nil }
        return Coefficient(n: Int(values[0]), m: Int(values[1]), g: values[2], h: values[3], dg: values[4], dh: values[5])
    }

    static func decimalYear(_ date: Date) -> Double? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let year = calendar.component(.year, from: date)
        guard let start = calendar.date(from: DateComponents(year: year)),
              let end = calendar.date(from: DateComponents(year: year + 1)) else { return nil }
        return Double(year) + date.timeIntervalSince(start) / end.timeIntervalSince(start)
    }

    static func degrees(latitude: Double, longitude: Double, date: Date = Date()) -> Double? {
        guard let year = decimalYear(date) else { return nil }
        return degrees(latitude: latitude, longitude: longitude, year: year)
    }

    static func degrees(latitude: Double, longitude: Double, year: Double, altitudeKm: Double = 0) -> Double? {
        guard latitude.isFinite, longitude.isFinite, year.isFinite, altitudeKm.isFinite,
              abs(latitude) < 90, (-180...360).contains(longitude),
              (2025..<2030).contains(year), (-1...850).contains(altitudeKm),
              coefficients.count == 90 else { return nil }

        let radians = Double.pi / 180
        let phi = latitude * radians
        let lambda = longitude * radians
        // WGS84 geodetic coordinates -> geocentric spherical coordinates.
        let a = 6378.137, b = 6356.7523142, referenceRadius = 6371.2
        let e2 = 1 - (b * b) / (a * a)
        let sinPhi = sin(phi), cosPhi = cos(phi)
        let primeVertical = a / sqrt(1 - e2 * sinPhi * sinPhi)
        let horizontalDistance = (primeVertical + altitudeKm) * cosPhi
        let z = (primeVertical * (1 - e2) + altitudeKm) * sinPhi
        let r = hypot(horizontalDistance, z)
        let geocentricLatitude = atan2(z, horizontalDistance)
        let theta = Double.pi / 2 - geocentricLatitude
        let st = sin(theta), ct = cos(theta)
        guard st > 1e-8 else { return nil }

        // Associated Legendre polynomials without the Condon–Shortley phase.
        // Derivatives with respect to colatitude are evaluated by the same recurrence.
        var p = Array(repeating: Array(repeating: 0.0, count: 13), count: 13)
        var dp = p
        p[0][0] = 1
        for n in 1...12 {
            for m in 0...n {
                if n == m {
                    let k = Double(2 * m - 1)
                    p[n][m] = k * st * p[n - 1][m - 1]
                    dp[n][m] = k * (ct * p[n - 1][m - 1] + st * dp[n - 1][m - 1])
                } else if n == m + 1 {
                    let k = Double(2 * m + 1)
                    p[n][m] = k * ct * p[n - 1][m]
                    dp[n][m] = k * (-st * p[n - 1][m] + ct * dp[n - 1][m])
                } else {
                    let k = Double(2 * n - 1), l = Double(n + m - 1), d = Double(n - m)
                    p[n][m] = (k * ct * p[n - 1][m] - l * p[n - 2][m]) / d
                    dp[n][m] = (k * (-st * p[n - 1][m] + ct * dp[n - 1][m]) - l * dp[n - 2][m]) / d
                }
            }
        }

        let years = year - 2025
        var br = 0.0, bt = 0.0, bp = 0.0
        for c in coefficients {
            let g = c.g + years * c.dg, h = c.h + years * c.dh
            let angle = Double(c.m) * lambda
            let co = cos(angle), si = sin(angle)
            let scale = pow(referenceRadius / r, Double(c.n + 2)) * c.schmidt
            let field = g * co + h * si
            br += Double(c.n + 1) * scale * field * p[c.n][c.m]
            bt -= scale * field * dp[c.n][c.m]
            bp += scale * Double(c.m) * (g * si - h * co) * p[c.n][c.m] / st
        }

        // Rotate geocentric north/down back to geodetic north/down.
        let tilt = phi - geocentricLatitude
        let north = -bt * cos(tilt) - br * sin(tilt)
        let east = bp
        // NOAA cautions below 6000 nT (blackout below 2000 nT). Be conservative.
        guard hypot(north, east) >= 6000 else { return nil }
        let declination = atan2(east, north) / radians
        return declination.isFinite ? declination : nil
    }
}
