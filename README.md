## Ride Pulse – Live Ride Tracker (UIKit + Storyboard + MVC)

Real-time ride tracking module with MapKit, Socket.IO-ready networking, and a built-in simulation mode (no server required).

### Features
- Live map with driver, pickup, and destination pins
- Route rendering via MapKit and ETA/distance display
- Connection status + reconnect UI
- Simulation mode for offline demo/testing
- Socket.IO hooks ready for a real backend

### Project Structure
- `Models/` — `Ride`, `Location`, `ETA`, `SocketEvent`
- `Services/` — `SocketManager` (simulation + reconnect logic; ready for Socket.IO)
- `Controllers/` — `LiveRideTrackerViewController` (MapKit/CLLocation UI)
- `Base.lproj/Main.storyboard` — Map + info panel + reconnect button

### Requirements
- Xcode 15+ (iOS 15+ target recommended)
- Internet for MapKit routing
- Location permissions enabled (`Info.plist` already configured)

### Running (Simulation Mode - No Backend Needed)
1. Open `Ride Pulse.xcodeproj` in Xcode.
2. Build & run on Simulator or device.
3. The app simulates a driver moving in San Francisco with live ETA/distance updates.

### Enabling Real Socket.IO Backend (Optional)
1. Add Socket.IO client:
   - **SPM:** File → Add Packages… → `https://github.com/socketio/socket.io-client-swift`
   - **CocoaPods:** `pod 'Socket.IO-Client-Swift'`
2. In `SocketManager.configure(...)`, set `simulationMode: false` and point `socketURL` to your server.
3. Implement `connectToSocket()` and `setupSocketHandlers()` (see `SOCKET_IO_SETUP.md` for snippets and expected events: `ride_update`, `location_update`, `eta_update`).

### Key Files to Adjust
- `Services/SocketManager.swift` — swap simulation for real socket connection.
- `Controllers/LiveRideTrackerViewController.swift` — UI bindings for map/ETA/status.
- `SOCKET_IO_SETUP.md` — step-by-step Socket.IO wiring notes.

### Notes
- Default driver info is mocked; replace with real driver/vehicle data from your backend.
- Reconnect logic uses exponential backoff; tune `maxReconnectAttempts` and `reconnectDelay` as needed.
