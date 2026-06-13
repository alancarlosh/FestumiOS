# FestumIOs

Native iOS version of Festum, built with SwiftUI. The app focuses on event-service discovery, cart management, checkout requests and client order tracking.

## Technical Highlights

- SwiftUI app with MVVM and Clean Architecture-inspired layering.
- Clear separation between App, Core, Auth, Client, Provider and DesignSystem modules.
- Dependency injection through `AppDependencies` for testable services and use cases.
- Domain use cases for authentication, service discovery, cart, checkout and orders.
- Async/await networking layer with typed API errors.
- Secure session persistence through Keychain.
- Reusable SwiftUI design-system components for loading, empty, error and content states.
- Preview-ready screens using mock repositories.
- Remote image loading component with in-memory cache.
- Unit tests for core client use cases with mocked repositories.

## Architecture

```text
FestumIOs/
  App/              App entry point, root routing and dependency graph
  Core/             Networking, config, storage, session and localization
  Auth/             Auth models, services, use cases, view models and views
  Client/           Client domain, data mappers, services, view models and views
  Provider/         Provider-facing shell
  DesignSystem/     Shared visual components, formatting and image loading
  Development/      Debug-only mock repositories for previews and testing support
FestumIOsTests/     Unit tests for domain behavior
```

## Requirements

- Xcode 16 or newer
- iOS 17 deployment target
- Swift 5

## Build

```bash
xcodebuild -project FestumIOs.xcodeproj -scheme FestumIOs -destination 'generic/platform=iOS Simulator' build
```

## Tests

```bash
xcodebuild -project FestumIOs.xcodeproj -scheme FestumIOs -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.2' test
```
