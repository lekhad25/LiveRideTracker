//
//  SocketManager.swift
//  Ride Pulse
//
//  Created by Lekha Durge on 02/01/26.
//

import Foundation
import MapKit

protocol SocketManagerDelegate: AnyObject {
    func socketDidConnect()
    func socketDidDisconnect(reason: String)
    func socketDidReceiveRideUpdate(_ ride: Ride)
    func socketDidReceiveLocationUpdate(_ location: Location)
    func socketDidReceiveETAUpdate(_ eta: ETA)
    func socketDidReceiveError(_ error: Error)
}

class SocketManager {
    static let shared = SocketManager()
    
    weak var delegate: SocketManagerDelegate?
    
    private var socketURL: String = "http://localhost:3000" // Default, should be configured
    private var isConnected: Bool = false
    private var reconnectAttempts: Int = 0
    private var maxReconnectAttempts: Int = 5
    private var reconnectDelay: TimeInterval = 2.0
    private var reconnectTimer: Timer?
    private var heartbeatTimer: Timer?
    private var currentRideId: String?
    
    // Socket.IO client would be initialized here
    // For now, we'll use a simulation mode
    private var simulationMode: Bool = true
    private var simulationTimer: Timer?
    
    private init() {
        // Private initializer for singleton
    }
    
    // MARK: - Public Methods
    
    func configure(socketURL: String, simulationMode: Bool = false) {
        self.socketURL = socketURL
        self.simulationMode = simulationMode
    }
    
    func connect(rideId: String) {
        currentRideId = rideId
        
        if simulationMode {
            startSimulation()
        } else {
            // TODO: Initialize Socket.IO client and connect
            // socket = SocketIOClient(socketURL: URL(string: socketURL)!)
            // setupSocketHandlers()
            // socket.connect()
            connectToSocket()
        }
    }
    
    func disconnect() {
        stopSimulation()
        reconnectTimer?.invalidate()
        heartbeatTimer?.invalidate()
        
        // TODO: socket.disconnect()
        isConnected = false
        reconnectAttempts = 0
        delegate?.socketDidDisconnect(reason: "User disconnected")
    }
    
    func reconnect() {
        guard reconnectAttempts < maxReconnectAttempts else {
            delegate?.socketDidReceiveError(NSError(
                domain: "SocketManager",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Max reconnection attempts reached"]
            ))
            return
        }
        
        reconnectAttempts += 1
        let delay = reconnectDelay * pow(2.0, Double(reconnectAttempts - 1)) // Exponential backoff
        
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.connectToSocket()
        }
    }
    
    // MARK: - Private Methods
    
    private func connectToSocket() {
        // TODO: Implement actual Socket.IO connection
        // For now, simulate connection
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isConnected = true
            self?.reconnectAttempts = 0
            self?.delegate?.socketDidConnect()
            self?.startHeartbeat()
        }
    }
    
    private func startHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            // Send heartbeat to keep connection alive
            // socket.emit("ping")
        }
    }
    
    // MARK: - Simulation Mode (for testing without actual Socket.IO server)
    
    private func startSimulation() {
        stopSimulation()
        
        // Simulate connection
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.isConnected = true
            self?.delegate?.socketDidConnect()
        }
        
        // Simulate ride updates
        var driverLat = 37.7749 // San Francisco
        var driverLon = -122.4194
        let destinationLat = 37.7849
        let destinationLon = -122.4094
        let passengerLat = 37.7649
        let passengerLon = -122.4294
        
        var updateCount = 0
        
        simulationTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            
            updateCount += 1
            
            // Simulate driver moving towards destination
            let latDiff = destinationLat - driverLat
            let lonDiff = destinationLon - driverLon
            let step = 0.001 // Small step for smooth movement
            
            if abs(latDiff) > step || abs(lonDiff) > step {
                driverLat += latDiff * step
                driverLon += lonDiff * step
            }
            
            // Create location update
            let location = Location(
                latitude: driverLat,
                longitude: driverLon,
                timestamp: Date()
            )
            self.delegate?.socketDidReceiveLocationUpdate(location)
            
            // Calculate ETA (simplified)
            let distance = self.calculateDistance(
                from: CLLocation(latitude: driverLat, longitude: driverLon),
                to: CLLocation(latitude: destinationLat, longitude: destinationLon)
            )
            let estimatedTime = Int(distance / 500.0) // Assuming 500 m/min speed
            let eta = ETA(
                minutes: estimatedTime / 60,
                seconds: estimatedTime % 60,
                distance: distance
            )
            self.delegate?.socketDidReceiveETAUpdate(eta)
            
            // Create ride update
            if let rideId = self.currentRideId {
                let ride = Ride(
                    rideId: rideId,
                    driverLocation: location,
                    passengerLocation: Location(latitude: passengerLat, longitude: passengerLon),
                    destination: Location(latitude: destinationLat, longitude: destinationLon),
                    eta: eta,
                    status: .inProgress
                )
                self.delegate?.socketDidReceiveRideUpdate(ride)
            }
            
            // Simulate connection issues occasionally
            if updateCount % 20 == 0 {
                self.simulateConnectionLoss()
            }
        }
    }
    
    private func stopSimulation() {
        simulationTimer?.invalidate()
        simulationTimer = nil
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }
    
    private func simulateConnectionLoss() {
        isConnected = false
        delegate?.socketDidDisconnect(reason: "Simulated connection loss")
        
        // Auto-reconnect after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.reconnect()
        }
    }
    
    private func calculateDistance(from: CLLocation, to: CLLocation) -> Double {
        return from.distance(from: to)
    }
}

