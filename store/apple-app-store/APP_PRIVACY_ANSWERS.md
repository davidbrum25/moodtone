# Apple App Store — App Privacy & Privacy Manifest Summary

App: **Moodtone** (`ar.brusan.moodtone`) · Version `1.0.0` (Build `1`)
Developer: **BRUSAN — David Brum** · Contact: `info.brusan@gmail.com`
Privacy Policy URL: `https://brusan.ar/moodtone/privacy/`

---

## 1. App Store Connect — App Privacy Nutrition Label

**Displayed label:** **Data Not Collected** (*Datos no recopilados*)

| App Store Connect Question | Answer |
| :--- | :--- |
| Privacy Policy URL | `https://brusan.ar/moodtone/privacy/` |
| Do you or your third-party partners collect data from this app? | **No, we do not collect data from this app.** |
| Tracking (ATT / App Tracking Transparency prompt needed?) | **No** (zero tracking, zero IDFA, zero third-party ad/analytics SDKs). |

### Why Camera & Photo Library remain "Data Not Collected"

- **Camera (`NSCameraUsageDescription`)**: Live video frames are processed strictly in device memory to calculate sampled HEX/OKLCH colors in real time; optional captured photos stay locally on-device for pin extraction. Nothing is transmitted to any server.
- **Photo Library (`NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription`)**: Selected images are decoded locally to extract color swatches; exported PNG specimens are only written when the user explicitly saves or shares them.
- **Local persistence (`UserDefaults` / `shared_preferences`)**: Palettes, library items, and UI preferences are stored exclusively on the user's device.
- **Optional Moodinfinite link**: Opening `https://brusan.ar/moodinfinite/` launches Safari only when explicitly triggered by the user, encoding palette hex/mode values in the URL without any personal or device identifier.

---

## 2. Privacy Manifest (`mobile/ios/Runner/PrivacyInfo.xcprivacy`)

Verify the bundled Privacy Manifest matches the answers above before submitting:

```xml
NSPrivacyTracking: false
NSPrivacyTrackingDomains: []
NSPrivacyCollectedDataTypes: []
NSPrivacyAccessedAPITypes:
  - NSPrivacyAccessedAPICategoryUserDefaults -> Reason: CA92.1 (access info within the app itself via shared_preferences)
  - NSPrivacyAccessedAPICategoryFileTimestamp -> Reason: C617.1 (if included for local file handling)
```

---

## 3. Export Compliance & Age Rating

| App Store Connect Field | Answer |
| :--- | :--- |
| Does your app use encryption? (`ITSAppUsesNonExemptEncryption`) | **No** (`false` declared in `Info.plist`) |
| Age Rating | **4+** (all content questions = **None**; unrestricted web access = **No**) |
| Made for Kids category | **No** (professional design & color utility) |
| Paid / In-App Purchases | **Free ($0.00)**, zero IAPs, zero subscriptions |
