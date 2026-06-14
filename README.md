# Festum iOS

Native iOS app for Festum, an event-services marketplace that connects clients with event providers. The project is built with SwiftUI and focuses on service discovery, cart management, checkout requests, provider service administration, reservations and order tracking.

## 1. Description

Festum iOS is a SwiftUI application designed for two main user roles:

- Clients looking for event services such as venues, furniture, DJs, banquets and entertainment.
- Providers who publish services, manage incoming order requests and review reservations.

The app consumes a REST API and implements a native mobile experience with reusable UI components, secure authentication, async networking and a modular architecture suitable for scaling.

## 2. Objective

The objective of this project is to migrate and improve the mobile experience of Festum into a native iOS app, while demonstrating professional iOS development practices:

- Clean feature organization.
- SwiftUI-first user interface.
- MVVM with use cases and dependency injection.
- API integration with typed networking errors.
- Secure token persistence.
- Unit tests for domain behavior.
- GitHub-ready documentation and screenshots.

## 3. Features

- User authentication and session persistence.
- Role-based navigation for clients and providers.
- Client service catalog grouped by category.
- Service detail screen with image, price, description and cart action.
- Shopping cart with subtotal and checkout flow.
- Order creation with event date and notes.
- Client order list and order detail.
- Provider dashboard with quick statistics.
- Provider service management.
- Provider order requests with accept/reject actions.
- Provider reservation calendar.
- Notification center for incoming requests.
- Loading, empty, error and success states.
- SwiftUI previews backed by mock repositories.

## 4. Technologies

- Swift
- SwiftUI
- Foundation
- URLSession
- async/await
- Keychain
- XCTest
- Xcode
- Git / GitHub

## 5. Architecture

The project follows MVVM with a Clean Architecture-inspired separation between presentation, domain and data responsibilities.

```text
FestumIOs/
  App/
    App entry point, root routing and dependency graph

  Core/
    Networking, configuration, storage, session and localization

  Auth/
    Authentication models, services, use cases, view models and views

  Client/
    Client domain, data mappers, services, view models and views

  Provider/
    Provider-facing views and workflows

  DesignSystem/
    Reusable SwiftUI components, colors, formatting and image loading

  Development/
    Debug-only mock repositories for previews

FestumIOsTests/
  Unit tests for core client use cases
```

Key architectural decisions:

- `AppDependencies` centralizes dependency injection.
- Services conform to protocols to reduce coupling.
- Domain use cases isolate business logic from SwiftUI views.
- ViewModels own presentation state and async user actions.
- Reusable design-system components keep UI consistent.
- Debug mocks power previews without depending on the backend.

## 6. Screenshots

> The current UI screenshots are in Spanish because the app experience is targeted at Spanish-speaking users.

### Client Flow

<table>
  <tr>
    <td><img src="docs/screenshots/client-services.png" width="220" alt="Client services catalog"></td>
    <td><img src="docs/screenshots/client-service-detail.png" width="220" alt="Client service detail"></td>
    <td><img src="docs/screenshots/client-cart.png" width="220" alt="Client cart"></td>
    <td><img src="docs/screenshots/client-checkout.png" width="220" alt="Client checkout"></td>
  </tr>
  <tr>
    <td align="center">Services</td>
    <td align="center">Service Detail</td>
    <td align="center">Cart</td>
    <td align="center">Checkout</td>
  </tr>
</table>

<table>
  <tr>
    <td><img src="docs/screenshots/client-orders.png" width="220" alt="Client orders"></td>
    <td><img src="docs/screenshots/client-order-detail.png" width="220" alt="Client order detail"></td>
  </tr>
  <tr>
    <td align="center">Orders</td>
    <td align="center">Order Detail</td>
  </tr>
</table>

### Provider Flow

<table>
  <tr>
    <td><img src="docs/screenshots/provider-home-empty.png" width="220" alt="Provider empty home"></td>
    <td><img src="docs/screenshots/provider-home-services.png" width="220" alt="Provider home with services"></td>
    <td><img src="docs/screenshots/provider-services.png" width="220" alt="Provider services list"></td>
    <td><img src="docs/screenshots/provider-new-service.png" width="220" alt="Provider new service form"></td>
  </tr>
  <tr>
    <td align="center">Provider Home</td>
    <td align="center">Dashboard</td>
    <td align="center">Services</td>
    <td align="center">New Service</td>
  </tr>
</table>

<table>
  <tr>
    <td><img src="docs/screenshots/provider-notifications.png" width="220" alt="Provider notifications"></td>
    <td><img src="docs/screenshots/provider-requests.png" width="220" alt="Provider order requests"></td>
    <td><img src="docs/screenshots/provider-reservations.png" width="220" alt="Provider reservations"></td>
    <td><img src="docs/screenshots/provider-calendar.png" width="220" alt="Provider reservation calendar"></td>
  </tr>
  <tr>
    <td align="center">Notifications</td>
    <td align="center">Requests</td>
    <td align="center">Reservations</td>
    <td align="center">Calendar</td>
  </tr>
</table>

## 7. API Integration

The app integrates with the Festum backend through a REST API.

Current backend URL:

```text
https://festumapi.onrender.com
```

Networking is handled through a custom `APIClient` built on top of `URLSession` and `async/await`.

API-related responsibilities include:

- Building authenticated requests.
- Encoding request bodies.
- Decoding JSON responses.
- Handling typed API errors.
- Mapping backend payloads into app-specific models.
- Resolving remote image URLs.

## 8. Authentication

Authentication is implemented through the backend API and persisted locally using Keychain.

The authentication flow includes:

- Login.
- Registration.
- Role-based session routing.
- Access-token persistence.
- Session restoration on app launch.
- Sign out.

Relevant modules:

- `AuthService`
- `AuthUseCases`
- `AuthSessionStore`
- `KeychainStore`

## 9. How to Run

### Requirements

- Xcode 16 or newer
- iOS 17 or newer
- macOS with iOS Simulator support

### Clone

```bash
git clone https://github.com/alancarlosh/FestumiOS.git
cd FestumiOS
```

### Open in Xcode

```bash
open FestumIOs.xcodeproj
```

### Build from Terminal

```bash
xcodebuild -project FestumIOs.xcodeproj -scheme FestumIOs -destination 'generic/platform=iOS Simulator' build
```

### Run Tests

```bash
xcodebuild -project FestumIOs.xcodeproj -scheme FestumIOs -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.2' test
```

If your simulator name or OS version is different, list available destinations with:

```bash
xcodebuild -project FestumIOs.xcodeproj -scheme FestumIOs -showdestinations
```

## 10. Status / Roadmap

### Current Status

- Native SwiftUI app structure is in place.
- Client service discovery, cart, checkout and order flows are implemented.
- Provider dashboard, services, requests and reservations flows are in progress.
- API integration points are connected to the Render backend.
- Unit tests are available for selected client use cases.
- README and screenshots are prepared for GitHub portfolio presentation.

### Roadmap

- Improve null handling for incomplete backend service fields.
- Add stronger validation for provider service creation.
- Expand unit test coverage for authentication, orders and provider flows.
- Add UI tests for the main client and provider journeys.
- Add localization files for English and Spanish.
- Improve accessibility labels and Dynamic Type support.
- Add CI workflow for build and test validation.
- Polish App Store metadata and production configuration.

## 11. Author

**Alan Carlos Hernandez Hernandez**

- GitHub: [@alancarlosh](https://github.com/alancarlosh)
- Project: [Festum iOS](https://github.com/alancarlosh/FestumiOS)
