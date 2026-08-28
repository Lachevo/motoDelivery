# MotoDelivery

MotoDelivery is an on-demand motorcycle courier platform designed for fast, reliable parcel delivery in Addis Ababa, Ethiopia. Built with Flutter and Supabase, the platform provides separate entry points and user experiences for customers requesting deliveries and courier riders fulfilling them.

---

## Overview

MotoDelivery bridges customers needing prompt package dispatch with nearby motorcycle riders. It leverages real-time database subscriptions and spatial tracking to allow customers to watch their delivery progress live on an interactive map, while riders manage orders, track navigation, and submit digital proof of pickup and delivery.

---

## Key Features

### Customer Experience
* Delivery Requests: Specify pickup and drop-off addresses, geolocation coordinates, and item descriptions.
* Real-Time Live Tracking: View rider location movements live on an interactive map powered by Supabase Realtime and Google Maps.
* Upfront Pricing & Fare Calculation: Automatic fare calculation based on distance and service parameters.
* Delivery History & Status: Monitor active deliveries and review completed delivery logs.
* Visual Proof Inspection: Inspect photo verification attached by the rider at pickup and final delivery.

### Rider Experience
* Online / Offline Toggle: Change availability status to receive nearby job requests.
* Order Acceptance & Dispatch: Browse unassigned delivery requests and accept dispatch assignments.
* Turn-by-Turn Route Guidance: Integrated navigation to pickup and destination points.
* Continuous Location Broadcasting: Background and foreground GPS position streaming to update delivery tracking logs.
* Photo Proof Submission: Capture and upload pickup and delivery photo confirmation directly from the app camera.

### Backend & Security
* PostgreSQL with PostGIS: Geospatial indexing for distance and location querying.
* Row Level Security (RLS): Strict access policies ensuring customers only access their own orders and riders only modify assigned deliveries.
* Realtime Subscriptions: Instant database synchronization for status updates and coordinate streams.
* Object Storage: Secure photo proof media storage via Supabase Storage buckets.

---

## Technology Stack

| Component | Technology / Package | Description |
| :--- | :--- | :--- |
| Core Framework | Flutter (Dart SDK >= 3.0.0 < 4.0.0) | Cross-platform mobile development framework |
| Backend & DB | Supabase (`supabase_flutter`) | Managed PostgreSQL with PostGIS, Auth, and Storage |
| State Management | Riverpod (`flutter_riverpod`, `riverpod_annotation`) | Reactive and compile-safe state management |
| Navigation | GoRouter (`go_router`) | Declarative routing solution |
| Maps & Location | Google Maps, Geolocator, Geocoding | Interactive maps, device location, and reverse geocoding |
| Push Notifications | Firebase Cloud Messaging (`firebase_core`, `firebase_messaging`) | Background notifications for order state changes |
| Environment Config | `flutter_dotenv` | Environment variable parsing |

---

## Project Architecture

```
motoDelivery/
├── android/                   # Android native platform code
├── ios/                       # iOS native platform code
├── lib/
│   ├── app/                   # Root App widget, router, and flavor configuration
│   │   └── app.dart
│   ├── core/                  # Shared utilities, theme tokens, and Supabase client setup
│   │   ├── constants.dart
│   │   ├── supabase_client.dart
│   │   └── theme.dart
│   ├── features/              # Feature modules grouped by domain
│   │   ├── auth/              # Authentication flows and user profile creation
│   │   ├── customer/          # Customer views (home, order creation, tracking, history)
│   │   │   ├── history/
│   │   │   ├── home/
│   │   │   └── tracking/
│   │   └── rider/             # Rider views (home, job list, navigation, proof submission)
│   │       ├── home/
│   │       ├── navigation/
│   │       └── proof/
│   ├── models/                # Data models and serializable structures
│   ├── services/              # API services (Auth, Delivery, Storage, Tracking)
│   │   ├── auth_service.dart
│   │   ├── delivery_service.dart
│   │   ├── storage_service.dart
│   │   └── tracking_service.dart
│   ├── main.dart              # Default entry point (exports main_customer.dart)
│   ├── main_customer.dart     # Customer app entry point
│   └── main_rider.dart        # Rider app entry point
├── supabase/
│   └── schema.sql             # SQL schema, RLS policies, enums, and PostGIS setup
├── pubspec.yaml               # Project dependencies and asset definitions
└── README.md                  # Project documentation
```

---

## Database Schema & Delivery Lifecycle

### Core Tables
* `profiles`: User account details (ID, full name, phone number, role: `customer` or `rider`).
* `riders`: Rider status table (location coordinates, online status, driver rating).
* `deliveries`: Delivery records containing pickup/drop coordinates, addresses, item description, price, and assignment state.
* `tracking_logs`: Historical location breadcrumbs recorded during active deliveries.
* `proofs`: Photo proof records associated with delivery pickup or drop-off events.

### Delivery Status Workflow
1. `requested`: Customer submits delivery request.
2. `accepted`: Rider accepts the unassigned request.
3. `en_route_pickup`: Rider is travelling to the pickup address.
4. `picked_up`: Rider picks up the parcel and submits pickup proof photo.
5. `en_route_delivery`: Rider travels to the destination address.
6. `delivered`: Package delivered, delivery proof photo submitted, delivery marked completed.
7. `cancelled`: Delivery cancelled prior to pickup.

---

## Getting Started

### Prerequisites
* Flutter SDK (version 3.0.0 or higher)
* Dart SDK (version 3.0.0 or higher)
* Android Studio / Xcode (for Android and iOS build environments)
* A Supabase project instance with PostGIS enabled
* Google Maps API Key (with Maps SDK for Android and iOS enabled)

### Database Configuration
1. Open your Supabase Dashboard and select your project.
2. Navigate to the SQL Editor and execute the script located in `supabase/schema.sql`.
3. Ensure PostGIS is active and Realtime replication is enabled for the `riders` and `deliveries` tables under Database -> Replication.

### Environment Setup
Create a `.env` file in the root directory of the project with the following keys:

```env
SUPABASE_URL=https://your-supabase-project-id.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
GOOGLE_MAPS_API_KEY=your-google-maps-api-key
```

### Installation & Build

1. Clone the repository and install dependencies:
   ```bash
   flutter pub get
   ```

2. Run code generation (for Riverpod providers and annotations):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

3. Launch the Customer application:
   ```bash
   flutter run -t lib/main_customer.dart
   ```

4. Launch the Rider application:
   ```bash
   flutter run -t lib/main_rider.dart
   ```

---

## Verification & Testing

To run the widget and unit test suites:

```bash
flutter test
```

---

## License

This project is proprietary software. All rights reserved.
