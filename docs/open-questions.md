# Open questions

Points that are not decided yet and that affect the owner app, the cashier app or both. How an open question is handled is set in [CONTRIBUTING.md, section Docs](../CONTRIBUTING.md#docs).

The letter in a question ID says who decides: O the owner, D the iOS developer, T the team. The IDs belong to this repository.

## The owner decides

### O1. Which release brings the iOS apps?

The release 1 clients decided on 11 December 2026 are the Android cashier app, the Android owner app and the web back office. No decision names iOS.

- **Options:**
  - Both iOS apps after release 1.
  - The owner app in release 1, the cashier app later.
  - Both in release 1.
- **Recommendation:** Assessment: the owner app first. It is read-only, so it needs no local database, sync or printing.
- **Waits on it:** Every feature of both apps.

### O2. Which bundle ids and which Apple developer team do the apps use?

The project has `com.app.lumio` for the owner app, the id of the Android owner app, and the placeholder `com.app.lumio.cashier` for the cashier app. No team is set. A bundle id cannot change after the first build is uploaded to App Store Connect.

- **Options:**
  - Keep both ids.
  - Choose other ids, together with the id of the Android cashier app (O8 in `lumio-android`).
- **Recommendation:** Assessment: decide it together with O8 in `lumio-android`, so that both platforms follow one pattern.
- **Waits on it:** Running on a real device under the final id, TestFlight and the App Store.
