//
//  LiveRideTrackerViewController.swift
//  Ride Pulse
//
//  Created by Lekha Durge on 02/01/26.
//

import UIKit
import MapKit
import CoreLocation

class LiveRideTrackerViewController: UIViewController {
    
    // MARK: - IBOutlets
    @IBOutlet weak var mapView: MKMapView!
    @IBOutlet weak var etaLabel: UILabel!
    @IBOutlet weak var distanceLabel: UILabel!
    @IBOutlet weak var connectionStatusLabel: UILabel!
    @IBOutlet weak var driverInfoView: UIView!
    @IBOutlet weak var driverNameLabel: UILabel!
    @IBOutlet weak var vehicleInfoLabel: UILabel!
    @IBOutlet weak var reconnectButton: UIButton!
    
    // MARK: - Properties
    private var currentRide: Ride?
    private var routePolyline: MKPolyline?
    private var driverAnnotation: MKPointAnnotation?
    private var destinationAnnotation: MKPointAnnotation?
    private var passengerAnnotation: MKPointAnnotation?
    private let locationManager = CLLocationManager()
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupMapView()
        setupLocationManager()
        setupSocketManager()
        startRideTracking()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        SocketManager.shared.disconnect()
    }
    
    // MARK: - Setup Methods
    
    private func setupUI() {
        title = "Live Ride Tracker"
        
        // Style connection status label
        connectionStatusLabel.layer.cornerRadius = 8
        connectionStatusLabel.clipsToBounds = true
        connectionStatusLabel.text = "Connecting..."
        connectionStatusLabel.backgroundColor = .systemOrange
        connectionStatusLabel.textColor = .white
        connectionStatusLabel.textAlignment = .center
        connectionStatusLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        
        // Style driver info view
        driverInfoView.layer.cornerRadius = 12
        driverInfoView.layer.shadowColor = UIColor.black.cgColor
        driverInfoView.layer.shadowOffset = CGSize(width: 0, height: 2)
        driverInfoView.layer.shadowRadius = 4
        driverInfoView.layer.shadowOpacity = 0.1
        
        // Style reconnect button
        reconnectButton.layer.cornerRadius = 8
        reconnectButton.isHidden = true
        
        // Initial labels
        etaLabel.text = "--"
        distanceLabel.text = "--"
        driverNameLabel.text = "Driver: John Doe"
        vehicleInfoLabel.text = "Vehicle: Toyota Camry • ABC-1234"
    }
    
    private func setupMapView() {
        mapView.delegate = self
        mapView.showsUserLocation = true
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.mapType = .standard
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
    }
    
    private func setupSocketManager() {
        SocketManager.shared.delegate = self
        // Configure with your Socket.IO server URL
        // SocketManager.shared.configure(socketURL: "https://your-socket-server.com")
        // For demo, using simulation mode
        SocketManager.shared.configure(socketURL: "http://localhost:3000", simulationMode: true)
    }
    
    private func startRideTracking() {
        // Generate or use existing ride ID
        let rideId = currentRide?.rideId ?? UUID().uuidString
        SocketManager.shared.connect(rideId: rideId)
    }
    
    // MARK: - Map Update Methods
    
    private func updateMap(with ride: Ride) {
        // Update driver location
        updateDriverAnnotation(location: ride.driverLocation)
        
        // Update destination annotation
        updateDestinationAnnotation(location: ride.destination)
        
        // Update passenger annotation
        updatePassengerAnnotation(location: ride.passengerLocation)
        
        // Update route
        updateRoute(from: ride.driverLocation, to: ride.destination)
        
        // Center map on driver
        centerMapOnLocation(ride.driverLocation.coordinate)
    }
    
    private func updateDriverAnnotation(location: Location) {
        if let existingAnnotation = driverAnnotation {
            mapView.removeAnnotation(existingAnnotation)
        }
        
        let annotation = MKPointAnnotation()
        annotation.coordinate = location.coordinate
        annotation.title = "Driver"
        driverAnnotation = annotation
        mapView.addAnnotation(annotation)
    }
    
    private func updateDestinationAnnotation(location: Location) {
        if let existingAnnotation = destinationAnnotation {
            mapView.removeAnnotation(existingAnnotation)
        }
        
        let annotation = MKPointAnnotation()
        annotation.coordinate = location.coordinate
        annotation.title = "Destination"
        destinationAnnotation = annotation
        mapView.addAnnotation(annotation)
    }
    
    private func updatePassengerAnnotation(location: Location) {
        if let existingAnnotation = passengerAnnotation {
            mapView.removeAnnotation(existingAnnotation)
        }
        
        let annotation = MKPointAnnotation()
        annotation.coordinate = location.coordinate
        annotation.title = "Pickup Location"
        passengerAnnotation = annotation
        mapView.addAnnotation(annotation)
    }
    
    private func updateRoute(from: Location, to: Location) {
        // Remove existing route
        if let existingPolyline = routePolyline {
            mapView.removeOverlay(existingPolyline)
        }
        
        // Create route request
        let sourcePlacemark = MKPlacemark(coordinate: from.coordinate)
        let destinationPlacemark = MKPlacemark(coordinate: to.coordinate)
        
        let sourceMapItem = MKMapItem(placemark: sourcePlacemark)
        let destinationMapItem = MKMapItem(placemark: destinationPlacemark)
        
        let directionRequest = MKDirections.Request()
        directionRequest.source = sourceMapItem
        directionRequest.destination = destinationMapItem
        directionRequest.transportType = .automobile
        
        let directions = MKDirections(request: directionRequest)
        directions.calculate { [weak self] response, error in
            guard let self = self,
                  let route = response?.routes.first,
                  error == nil else {
                return
            }
            
            self.routePolyline = route.polyline
            self.mapView.addOverlay(route.polyline, level: .aboveRoads)
        }
    }
    
    private func centerMapOnLocation(_ coordinate: CLLocationCoordinate2D) {
        let region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 2000,
            longitudinalMeters: 2000
        )
        mapView.setRegion(region, animated: true)
    }
    
    // MARK: - UI Update Methods
    
    private func updateConnectionStatus(_ isConnected: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if isConnected {
                self.connectionStatusLabel.text = "Connected"
                self.connectionStatusLabel.backgroundColor = .systemGreen
                self.reconnectButton.isHidden = true
            } else {
                self.connectionStatusLabel.text = "Disconnected"
                self.connectionStatusLabel.backgroundColor = .systemRed
                self.reconnectButton.isHidden = false
            }
        }
    }
    
    private func updateETA(_ eta: ETA) {
        DispatchQueue.main.async { [weak self] in
            self?.etaLabel.text = eta.formattedTime
            self?.distanceLabel.text = eta.formattedDistance
        }
    }
    
    // MARK: - IBActions
    
    @IBAction func reconnectButtonTapped(_ sender: UIButton) {
        if let rideId = currentRide?.rideId {
            SocketManager.shared.connect(rideId: rideId)
        } else {
            startRideTracking()
        }
    }
}

// MARK: - SocketManagerDelegate

extension LiveRideTrackerViewController: SocketManagerDelegate {
    func socketDidConnect() {
        updateConnectionStatus(true)
    }
    
    func socketDidDisconnect(reason: String) {
        updateConnectionStatus(false)
    }
    
    func socketDidReceiveRideUpdate(_ ride: Ride) {
        currentRide = ride
        updateMap(with: ride)
        updateETA(ride.eta)
    }
    
    func socketDidReceiveLocationUpdate(_ location: Location) {
        if var ride = currentRide {
            ride.driverLocation = location
            currentRide = ride
            updateDriverAnnotation(location: location)
            centerMapOnLocation(location.coordinate)
        }
    }
    
    func socketDidReceiveETAUpdate(_ eta: ETA) {
        updateETA(eta)
        if var ride = currentRide {
            ride.eta = eta
            currentRide = ride
        }
    }
    
    func socketDidReceiveError(_ error: Error) {
        DispatchQueue.main.async { [weak self] in
            let alert = UIAlertController(
                title: "Connection Error",
                message: error.localizedDescription,
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }
}

// MARK: - MKMapViewDelegate

extension LiveRideTrackerViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let polyline = overlay as? MKPolyline {
            let renderer = MKPolylineRenderer(polyline: polyline)
            renderer.strokeColor = .systemBlue
            renderer.lineWidth = 4.0
            renderer.lineCap = .round
            renderer.lineJoin = .round
            return renderer
        }
        return MKOverlayRenderer(overlay: overlay)
    }
    
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard !(annotation is MKUserLocation) else {
            return nil
        }
        
        let identifier = "LocationAnnotation"
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
        
        if annotationView == nil {
            annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            annotationView?.canShowCallout = true
        } else {
            annotationView?.annotation = annotation
        }
        
        // Customize annotation based on type
        if let markerView = annotationView as? MKMarkerAnnotationView {
            if annotation.title == "Driver" {
                markerView.markerTintColor = .systemGreen
                markerView.glyphImage = UIImage(systemName: "car.fill")
            } else if annotation.title == "Destination" {
                markerView.markerTintColor = .systemRed
                markerView.glyphImage = UIImage(systemName: "mappin.circle.fill")
            } else if annotation.title == "Pickup Location" {
                markerView.markerTintColor = .systemBlue
                markerView.glyphImage = UIImage(systemName: "person.fill")
            }
        }
        
        return annotationView
    }
}

// MARK: - CLLocationManagerDelegate

extension LiveRideTrackerViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Handle user location updates if needed
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            locationManager.startUpdatingLocation()
        }
    }
}

