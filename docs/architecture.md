# Architecture

How the code of both apps is split into targets, modules and folders. It follows `docs/architecture.md` of `lumio-android`, so that a feature is in the same place in both repositories.

A folder or module is created with its first code. What exists today is `App/` and `Resources/` in each app, `Features/SignIn/Data/` in the owner app, and the modules `LumioDesignSystem` and `LumioNetwork`.

## Targets and modules

Both apps are targets of `Lumio.xcodeproj`. The code they share goes into `LumioKit`, a local Swift package.

| Name | Kind | Holds |
|---|---|---|
| `LumioOwner` | app | The owner app |
| `LumioCashier` | app | The cashier app, with its database, sync and printing |
| `LumioOwnerTests` | tests | The tests of the owner app. They run inside the app, because the Keychain refuses a test without one |
| `LumioDesignSystem` | module of `LumioKit` | Design tokens, fonts, icons and shared components |
| `LumioModel` | module of `LumioKit` | Pure Swift: money, business date, tender type |
| `LumioNetwork` | module of `LumioKit` | The API client, the models from `openapi.json`, and the session with its token refresh |

Code goes into `LumioKit` only when both apps use it. `LumioNetwork` also holds the API calls that only one app makes, so that every call shares one client and one way to report errors. The database, the outbox and the sync stay in `LumioCashier`.

## Folders

```
LumioCashier/
├── App/               the entry point, navigation, and where the dependencies are put together
├── Features/
│   ├── Enrolment/
│   ├── Staff/         profile pick, PIN, role permissions
│   ├── Shift/         open, cash in and out, close, day close
│   ├── Sale/
│   │   ├── UI/        Order/ Payment/ History/ Refund/
│   │   ├── Domain/    cart totals, PBJT, discounts
│   │   └── Data/      the repository and its tables
│   ├── Waste/
│   ├── Sync/          status, blocked screen, 7-day lock rule
│   └── Printer/       connect and test a printer
├── Shared/            Database/ Outbox/ Catalogue/ Stock/ Printing/
└── Resources/         assets and texts
```

`LumioOwner` has the same pattern, with the features `SignIn`, `Dashboard`, `Report`, `Stock` and `Alert`.

The folders are synchronised with Xcode. A file added to the folder of an app is built with that app, with no change to the project file.

## Rules

- **A feature is cut by the data it owns, not by screen.** Order, payment, history and refund use the same sales tables, so they are one feature, `Sale`.
- **Each feature has its own `UI/`, `Domain/` and `Data/`.** `Domain/` exists only when the feature has business rules or another feature calls it. It imports no SwiftUI, database or network code.
- **Inside a feature, `Domain/` uses neither `UI/` nor `Data/`, and `Data/` does not use `UI/`.**
- **A feature may use the `Domain/` of another feature, never its `UI/` or `Data/`.** A repository that another feature calls has its protocol in `Domain/` and its implementation in `Data/`.
- **Uses between features never form a cycle.**
- **`Shared/` holds what several features of one app use, and uses no feature.** The exception is `Shared/Database/`, which lists the tables of every feature.
- **A view shows state and sends actions.** The logic is in an `@Observable` view model, which calls a repository, never the database or the API client.
- **Dependencies come in through `init` and are put together in `App/`.** No singletons of our own.
- **A local write that has to sync puts its outbox row in the same transaction.**

The compiler checks the borders between the modules of `LumioKit`. It does not check those between the folders of an app, because they are in one module. The review does.
