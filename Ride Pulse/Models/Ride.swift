//
//  Ride.swift
//  Ride Pulse
//
//  Created by Lekha Durge on 02/01/26.
//

import Foundation
import CoreLocation

struct Ride: Codable {
    let rideId: String
    var driverLocation: Location
    var passengerLocation: Location
    var destination: Location
    var eta: ETA
    var status: RideStatus
    
    enum RideStatus: String, Codable {
        case requested = "requested"
        case accepted = "accepted"
        case inProgress = "in_progress"
        case completed = "completed"
        case cancelled = "cancelled"
    }
}

struct Location: Codable {
    let latitude: Double
    let longitude: Double
    var timestamp: Date
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    init(latitude: Double, longitude: Double, timestamp: Date = Date()) {
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
    }
}

struct ETA: Codable {
    var minutes: Int
    var seconds: Int
    var distance: Double // in meters
    
    var formattedTime: String {
        if minutes > 0 {
            return "\(minutes) min \(seconds) sec"
        }
        return "\(seconds) sec"
    }
    
    var formattedDistance: String {
        if distance >= 1000 {
            return String(format: "%.1f km", distance / 1000.0)
        }
        return String(format: "%.0f m", distance)
    }
}

