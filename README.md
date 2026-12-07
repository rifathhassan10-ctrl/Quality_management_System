# Qualiflow QMS (Mobile)

A production-ready Flutter (Material 3) mobile application for **Qualiflow Quality Management System**, mirroring the web application (`https://qualiflow-iota.vercel.app/`) and sharing its Express/MongoDB backend (`https://qualiflow-1cn0.onrender.com/api`).

Designed for shop-floor inspectors, QC engineers, QC managers, and administrators with responsive layouts across phones and tablets (`DM Sans` typography, touch-friendly controls, and camera barcode scanning).

---

## Key Features & Workflows

### 1. Authentication (`lib/screens/login_screen.dart`)
- **Email & Password Sign-In** (`POST /api/auth/login`) with form validation and password visibility toggle.
- **Native Google Sign-In** (`POST /api/auth/google`) using `google_sign_in`, fetching `googleClientId` from `GET /api/auth/config` with `AppConfig.googleWebClientId` fallback.
- **Persistent Session**: Stores the JWT Bearer token in `SharedPreferences` and restores the user via `GET /api/auth/me`.
- **Offline Seeded Fallback**: When the backend is unreachable (e.g. cold start or offline testing) and `ENABLE_OFFLINE_FALLBACK` is `true`, falls back to local seeded data (`poovendranhari@gmail.com` / `123456` as `Administration`).

### 2. Role-Based Access Control (RBAC) (`lib/models/role.dart`)
Enforces the exact permissions matrix across navigation menus, task actions, and user management:

| Role | Task Manager | User Management |
| :--- | :--- | :--- |
| **Administration** | View, Create, Edit & Delete Before Acceptance (`To Do`), Advance & Complete IIR | View, Add User, Edit User, Modify Roles, Remove User |
| **QC Manager** | View, Create, Edit & Delete Before Acceptance (`To Do`), Advance & Complete IIR | No Access |
| **QC Engineer** | View, Create, Edit & Delete Before Acceptance (`To Do`), Advance & Complete IIR | No Access |
| **QC Inspector** | View, Accept Assigned Tasks & Complete IIR | No Access |

### 3. Task Manager & 3-Step Creation Wizard (`lib/screens/task_manager_screen.dart`, `lib/screens/create_task_wizard_screen.dart`)
- Search tasks by title, task code, IIR reference, category, serial number, device model, or vendor.
- Filter by status (`All`, `To Do`, `In Progress`, `Review`, `Complete`).
- **3-Step Task Creation Wizard**:
  1. **Category**: `Inward Inspection`, `Device Inspection`, or `Vendor - line QC` (`Vendor-line Inspection`).
  2. **Sub-category**:
     - *Inward Inspection*: `Mechanical components Inward`, `Electrical & Electronics components Inward`, `Bought - out (Consumables)`, `Sub - Assembly QC`
     - *Device Inspection*: `Intermediate QC`, `Final QC`, `Final Visual Inspection`
     - *Vendor-line Inspection*: `Vendor Visit Inspection`, `CAPA Visit`
  3. **Task Form**: Captures category-specific details (`details` payload) including `Device Model *`, `Serial / Unit Number *`, `Firmware / Build Version`, `Test Rig / Calibration ID *`, `Device Stage`, `Assigned To`, `Due Date`, `Priority Level`, and `Inspection Notes / Scope`.

### 4. Barcode Scanner (`lib/screens/barcode_scanner_screen.dart`)
- Integrated into the **Device Inspection** creation form and inside both **Intermediate QC** and **Final QC** Inspection Report (IIR) screens.
- Uses `mobile_scanner` with flashlight toggle, camera switch, and manual-entry fallback.
- Validates scanned codes with `FormValidators.deviceIdentifier` (3–64 characters: letters, digits, `-`, `_`, `/`, `.`) before populating `Serial / Unit Number *`.

### 5. Inspection Report (IIR) (`lib/screens/iir_screen.dart`)
- Displays task metadata (`Inspector`, `Assigned By`, `IIR Reference`, `Device Model` / `Part Name`, `Test Rig ID` / `Vendor Name`, `Device Stage` / `Received Qty`).
- **Dynamic Parameters**: Add/edit/remove parameter rows with 24 parameters, 23 instruments, 26 UOMs, `Spec` / `Min` / `Max` / `Nominal`, and 1–20 sample observations.
- **Lot Disposition & Sign-Off**: Tracks `Sampled Qty`, `Accepted Qty`, `Rejected Qty`, `Inspection Date`, `Disposition` (`Accepted`, `Accepted with Deviation`, `Rejected`, `On Hold`), and `Inspector Remarks`.
- Supports **Save Draft**, **Send to Review**, and **Complete IIR** (`PUT /api/tasks/:id/iir`).

### 6. User Management, Role Permissions & Account (`lib/screens/`)
- **User Management** (`user_management_screen.dart`): Search, filter by role, add user, edit user, modify roles, and remove user (primary admin account is locked).
- **Role Permissions** (`role_permissions_screen.dart`): Displays the full RBAC matrix.
- **My Account & Password Settings** (`my_account_screen.dart`, `password_settings_dialog.dart`): View profile details and update account password.

---

## Project Structure

```text
lib/
├── config/
│   ├── app_config.dart          # API URL, Google Client IDs, QMS reference lists
│   ├── app_theme.dart           # Material 3 theme & DM Sans typography
│   └── validators.dart          # Form & barcode identifier validators
├── models/
│   ├── iir_report.dart          # IirReport & IirParameterRow models
│   ├── role.dart                # QmsRole enum & RolePermissions RBAC matrix
│   ├── task.dart                # InspectionTask model
│   └── user.dart                # AppUser model
├── services/
│   ├── api_client.dart          # HTTP client with JWT Bearer auth
│   ├── auth_service.dart        # Email/Google auth, health check, password update
│   ├── mock_seed_service.dart   # Local seeded fallback data
│   ├── task_service.dart        # Task & IIR CRUD endpoints
│   └── user_service.dart        # User & role management endpoints
├── state/
│   ├── auth_provider.dart       # Auth & session state (Provider)
│   ├── task_provider.dart       # Task list, filters, & IIR state
│   └── user_provider.dart       # User list & role filter state
├── screens/
│   ├── barcode_scanner_screen.dart
│   ├── create_task_wizard_screen.dart
│   ├── iir_screen.dart
│   ├── login_screen.dart
│   ├── my_account_screen.dart
│   ├── role_permissions_screen.dart
│   ├── shell_screen.dart
│   ├── task_manager_screen.dart
│   └── user_management_screen.dart
├── widgets/
│   ├── password_settings_dialog.dart
│   ├── qualiflow_logo.dart
│   ├── status_badge.dart
│   ├── task_card.dart
│   └── user_form_dialog.dart
└── main.dart
```

---

## Prerequisites & Setup

1. **Tools**:
   - Flutter SDK (`>= 3.35.x`, Dart `^3.9.2`)
   - Android Studio / Xcode for mobile builds
2. **Permissions**:
   - Android `INTERNET` and `CAMERA` permissions are pre-configured in `android/app/src/main/AndroidManifest.xml`.
3. **Install & Run**:
   ```bash
   flutter pub get
   flutter run
   ```
4. **Point at a Different Backend** (default is `https://qualiflow-1cn0.onrender.com/api`):
   ```bash
   flutter run --dart-define=API_BASE_URL=https://your-backend-host/api
   ```
   To disable offline seeded fallback in strict production builds:
   ```bash
   flutter run --dart-define=ENABLE_OFFLINE_FALLBACK=false
   ```
5. **Google Sign-In Setup (Android)**:
   - Register your Android OAuth 2.0 Client ID in Google Cloud Console under the same project as your backend's Web Client ID using package name `com.example.quality_management_system` and your keystore's SHA-1 fingerprint.
   - Optionally override the Web Client ID at build time:
     ```bash
     flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
     ```
6. **Run Tests & Static Analysis**:
   ```bash
   flutter analyze
   flutter test
   ```
7. **Build Release APK**:
   ```bash
   flutter build apk --release
   ```
