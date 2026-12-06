#!/usr/bin/env python3
"""Generate Android Project Handover Document (DOCX + PDF)."""

from __future__ import annotations

from datetime import date
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Pt
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import inch
from reportlab.platypus import PageBreak, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

PROJECT_ROOT = Path(__file__).resolve().parents[1]
DOCX_PATH = PROJECT_ROOT / "Center_Grade_Android_Project_Handover.docx"
PDF_PATH = PROJECT_ROOT / "Center_Grade_Android_Project_Handover.pdf"
TODAY = date.today().strftime("%B %d, %Y")


def build_sections() -> list[tuple[str, list[tuple[str, object]]]]:
    return [
        (
            "1. Project Overview",
            [
                ("para", "Project Name: Center Grade (package name: card_centering)"),
                ("para", "Document Scope: Android-specific handover for the Flutter codebase on branch flutter_code."),
                (
                    "para",
                    "Purpose: Center Grade is an AI-assisted trading card centering and grading preparation app. "
                    "It helps collectors and sellers evaluate card centering before submitting to graders such as PSA, CGC, TAG, Beckett, and SGC.",
                ),
                ("heading2", "Goals"),
                (
                    "bullets",
                    [
                        "Provide fast AI-powered card centering analysis from camera or gallery images.",
                        "Support manual grading workflows with visual border guides.",
                        "Enable card collection management, favorites, and price lookup.",
                        "Monetize via Google Play subscriptions (RevenueCat) and ads (AdMob via Firebase Remote Config).",
                        "Offer multilingual experience and light/dark themes.",
                    ],
                ),
                ("heading2", "Target Platforms"),
                (
                    "bullets",
                    [
                        "Android (primary scope of this document): phones, portrait-only, minSdk 24, targetSdk from Flutter toolchain, compileSdk 36.",
                        "iOS: Present in shared Flutter code but documented separately (flutter_ios_code branch).",
                        "Web / Desktop: Not configured in this repository.",
                    ],
                ),
                ("heading2", "Key Features Summary"),
                (
                    "bullets",
                    [
                        "Email registration/login with OTP verification and Google Sign-In (no Sign in with Apple on Android).",
                        "Live card scanner with ML Kit object detection, spirit level, and Hugging Face card detection API.",
                        "Manual grading with draggable borders and grade calculation charts.",
                        "Collections, favorites, scan history, and card detail views.",
                        "Price checker via PriceCharting API.",
                        "In-app subscriptions via RevenueCat (Google Play Billing).",
                        "Firebase Auth, Crashlytics, and Remote Config.",
                        "AdMob banners/interstitials/native ads (configurable remotely).",
                        "Onboarding, scan guide, tutorials, FAQ, support tickets, and profile management.",
                    ],
                ),
            ],
        ),
        (
            "2. Technology Stack",
            [
                ("table", [
                    ["Component", "Version / Detail"],
                    ["Flutter", "3.44.1 (stable channel)"],
                    ["Dart SDK", "^3.7.2 (project constraint); runtime 3.12.1"],
                    ["Android minSdk", "24 (Android 7.0)"],
                    ["Android compileSdk", "36"],
                    ["Android targetSdk", "flutter.targetSdkVersion (from Flutter SDK)"],
                    ["NDK Version", "28.2.13676358"],
                    ["ABI Filters (release)", "arm64-v8a only"],
                    ["Gradle", "8.14 (wrapper)"],
                    ["Android Gradle Plugin", "8.11.1"],
                    ["Kotlin", "2.2.20"],
                    ["Application ID", "com.center.grade"],
                    ["App Version (pubspec)", "2.0.5+5"],
                    ["State Management", "GetX (get package)"],
                    ["Networking", "logic_go_network (RestClient) + http/dio"],
                ]),
                ("heading2", "Key Packages and Purpose"),
                (
                    "bullets",
                    [
                        "get — routing, dependency injection, reactive state (GetxController, Obx, .obs).",
                        "flutter_screenutil — responsive UI scaling (design size 430×932).",
                        "camera, google_mlkit_object_detection, opencv_dart, image — card scanning pipeline.",
                        "sensors_plus — accelerometer-based spirit level on scanner screen.",
                        "firebase_core, firebase_auth, firebase_crashlytics, firebase_remote_config — backend services.",
                        "google_sign_in — Google authentication (v7.x authenticate flow).",
                        "purchases_flutter — RevenueCat in-app purchases/subscriptions.",
                        "google_mobile_ads — AdMob integration.",
                        "permission_handler — camera, photos, storage, notifications.",
                        "device_info_plus — Android SDK version checks for runtime permissions.",
                        "shared_preferences — local persistence via PrefManager.",
                        "vibration — haptic feedback on manual grading (Android vibrator API).",
                        "logic_go_network (private Bitbucket) — standardized REST client wrapper.",
                    ],
                ),
            ],
        ),
        (
            "3. Project Architecture",
            [
                (
                    "para",
                    "Architecture Pattern: Feature-oriented MVC with GetX. The project does NOT use Clean Architecture "
                    "folders (core/features/data/domain). Code is organized by technical layer and feature area.",
                ),
                ("heading2", "Layers"),
                (
                    "bullets",
                    [
                        "Presentation: lib/pages/ (screens), lib/widgets/ (reusable UI).",
                        "Controllers: lib/controllers/ (GetxController business logic and UI state).",
                        "Data/Models: lib/model/ (JSON serializable models).",
                        "Services: lib/apiservice/, lib/networkservice/, lib/firebaseservice/, lib/inapppurchase/, lib/adhelper/.",
                        "Theme & Constants: lib/apptheme/.",
                        "Localization: lib/localization/.",
                        "Persistence: lib/prefmanage/pref_manage.dart (SharedPreferences wrapper).",
                    ],
                ),
                ("heading2", "Android Native Integration"),
                (
                    "bullets",
                    [
                        "MainActivity.kt extends FlutterFragmentActivity (required for certain Flutter plugins).",
                        "MethodChannel com.example.app/media_scanner — scanFile broadcasts MEDIA_SCANNER_SCAN_FILE so saved images appear in gallery.",
                        "google-services.json — Firebase Android configuration.",
                        "AndroidManifest.xml — permissions, AdMob app ID, cleartext traffic, UCrop activity entry.",
                    ],
                ),
            ],
        ),
        (
            "4. Folder Structure Breakdown",
            [
                ("para", "Note: core/, features/, data/, domain/ directories are NOT present. Below reflects the actual structure."),
                ("heading2", "lib/ — Application source code"),
                (
                    "bullets",
                    [
                        "main.dart — app entry, Firebase/RevenueCat/Ads init, GetMaterialApp setup.",
                        "pages/ — all UI screens (splash, auth, dashboard, scanning, settings, etc.).",
                        "controllers/ — GetX controllers per feature.",
                        "model/ — API response and domain models.",
                        "apiservice/ — REST API methods and endpoint constants.",
                        "apptheme/ — colors, typography, assets paths, constants, themes.",
                        "widgets/ — shared UI components.",
                        "localization/ — GetX translations (en, es, ja, zh).",
                    ],
                ),
                ("heading2", "android/ — Android native project"),
                (
                    "bullets",
                    [
                        "app/build.gradle.kts — application module config, SDK versions, signing, ABI filters.",
                        "app/src/main/AndroidManifest.xml — permissions, activities, AdMob meta-data.",
                        "app/src/main/kotlin/com/center/grade/MainActivity.kt — Flutter entry + MethodChannel.",
                        "app/google-services.json — Firebase Android app config.",
                        "app/src/main/res/ — launcher icons, launch_background, styles (values, values-night, values-v35).",
                        "gradle.properties — JVM args, AndroidX, Jetifier settings.",
                        "settings.gradle.kts — AGP/Kotlin plugin versions, Flutter plugin loader.",
                    ],
                ),
                ("heading2", "Not Available in this project"),
                (
                    "bullets",
                    [
                        "lib/core/ — Not Available",
                        "lib/features/ (Clean Architecture style) — Not Available",
                        "lib/data/ — Not Available",
                        "lib/domain/ — Not Available",
                        "android/app/proguard-rules.pro — Not Available (no ProGuard/R8 custom rules file)",
                    ],
                ),
            ],
        ),
        (
            "5. Setup & Installation Guide (Android)",
            [
                ("heading2", "Prerequisites"),
                (
                    "bullets",
                    [
                        "Flutter SDK 3.44.x stable, Dart 3.12.x.",
                        "Android Studio with Android SDK 36, NDK 28.2.x, and platform tools.",
                        "JDK 11 (matches compileOptions in build.gradle.kts).",
                        "Physical arm64 device or emulator (release builds filter to arm64-v8a only).",
                        "Google Play Console access for subscription testing.",
                    ],
                ),
                ("heading2", "Installation Steps"),
                (
                    "bullets",
                    [
                        "1. Clone repository: git clone https://github.com/nikunjgoyani5/Center-Grade.git",
                        "2. Checkout Android branch: git checkout flutter_code",
                        "3. Install Flutter dependencies: flutter pub get",
                        "4. Copy env.json.example to env.json and fill Hugging Face API values.",
                        "5. Ensure android/local.properties contains flutter.sdk and sdk.dir paths.",
                        "6. Run on device/emulator: flutter run --dart-define-from-file=env.json -d <android-device>",
                    ],
                ),
                ("heading2", "Environment Configuration"),
                (
                    "bullets",
                    [
                        "env.json (gitignored) — HF_API_TOKEN, HF_SPACE_BASE_URL, HF_DETECT_CARD_ENDPOINT.",
                        "Build with: flutter run --dart-define-from-file=env.json",
                        "Backend API base URL: lib/apptheme/app_constants.dart (baseUrl).",
                        "Firebase: lib/firebase_options.dart + android/app/google-services.json.",
                        "RevenueCat Android key: lib/apptheme/app_strings.dart (revenueCatAndroidKey).",
                        "Google Sign-In: configured via Firebase/google-services.json and SHA-1 in Firebase Console.",
                        "Release signing: key.properties + signingConfigs (NOT configured — see Code Review).",
                    ],
                ),
            ],
        ),
        (
            "6. Build & Deployment (Android)",
            [
                ("heading2", "Debug Build"),
                ("para", "flutter run --dart-define-from-file=env.json -d <device>"),
                ("heading2", "Release APK"),
                (
                    "bullets",
                    [
                        "flutter build apk --dart-define-from-file=env.json --release",
                        "Output: build/app/outputs/flutter-apk/app-release.apk",
                        "Note: Only arm64-v8a ABI is included per ndk.abiFilters.",
                    ],
                ),
                ("heading2", "Release App Bundle (Play Store)"),
                (
                    "bullets",
                    [
                        "flutter build appbundle --dart-define-from-file=env.json --release",
                        "Output: build/app/outputs/bundle/release/app-release.aab",
                        "Upload to Google Play Console → Production or Internal testing track.",
                    ],
                ),
                ("heading2", "Release Configuration Checklist"),
                (
                    "bullets",
                    [
                        "Configure release signing in android/app/build.gradle.kts (currently uses debug keys).",
                        "Create key.properties with storePassword, keyPassword, keyAlias, storeFile.",
                        "Replace test AdMob APPLICATION_ID in AndroidManifest.xml with production ID.",
                        "Disable android:usesCleartextTraffic or migrate API to HTTPS before production.",
                        "Verify Google Play Billing products match RevenueCat offerings.",
                        "Add SHA-1/SHA-256 fingerprints to Firebase for Google Sign-In release builds.",
                    ],
                ),
            ],
        ),
        (
            "7. State Management Explanation",
            [
                (
                    "para",
                    "State management uses GetX — not Bloc/Cubit/Provider. Controllers extend GetxController; "
                    "reactive fields use Rx types (.obs); UI rebuilds via GetBuilder or Obx.",
                ),
                ("heading2", "Example Flow: Login (Android)"),
                (
                    "bullets",
                    [
                        "UI: lib/pages/authscreens/login_page.dart — user taps Sign In.",
                        "Controller: AuthController.loginTapped() validates inputs.",
                        "API: ApiService.loginApi() → RestClient POST to /auth/login-by-email.",
                        "Persistence: PrefManager stores access token and login flag.",
                        "Navigation: Get.offAll(() => DashboardScreen()) on success.",
                    ],
                ),
                ("heading2", "Example Flow: Google Sign-In (Android-specific path)"),
                (
                    "bullets",
                    [
                        "UI: auth_screen.dart — Continue with Google button (always visible on Android).",
                        "GoogleSignIn.instance.initialize() → authenticate() → authorizationForScopes().",
                        "Firebase Auth signInWithCredential with access/id tokens.",
                        "Backend POST /auth/google-login with email, fullname, profileImage.",
                        "PrefManager persists token; navigates to Dashboard.",
                    ],
                ),
                ("heading2", "Bloc/Cubit"),
                ("para", "Not Available — project uses GetX exclusively."),
            ],
        ),
        (
            "8. API Integration",
            [
                ("heading2", "API Structure"),
                (
                    "bullets",
                    [
                        "Base URL: http://139.59.67.2:8090/api/v1 (app_constants.dart).",
                        "Cleartext HTTP allowed via android:usesCleartextTraffic=\"true\" in AndroidManifest.",
                        "Endpoints: lib/apiservice/api_end_points.dart.",
                        "Service layer: lib/apiservice/api_service.dart.",
                        "HTTP client: logic_go_network RestClient (initialized in main.dart).",
                    ],
                ),
                ("heading2", "Authentication Flow (Android)"),
                (
                    "bullets",
                    [
                        "Email/password login with OTP verification on registration.",
                        "Google Sign-In via google_sign_in v7.x + Firebase Auth + backend /auth/google-login.",
                        "Sign in with Apple: Not Available on Android (UI hidden via Platform.isIOS checks).",
                        "Protected APIs use Bearer token from SharedPreferences.",
                    ],
                ),
                ("heading2", "Third-Party APIs"),
                (
                    "bullets",
                    [
                        "Ximilar Card Grader: gradingUrl with apiKey.",
                        "PriceCharting: search and product price endpoints.",
                        "Hugging Face Space: card detection via env.json dart-defines.",
                    ],
                ),
                ("heading2", "Error Handling"),
                (
                    "bullets",
                    [
                        "ApiService catches Failure from RestClient and surfaces message via showToast().",
                        "Firebase Crashlytics records unhandled errors in main.dart.",
                        "NetworkConnectionService validates connectivity before Remote Config.",
                    ],
                ),
            ],
        ),
        (
            "9. Key Modules / Features",
            [
                ("heading2", "Authentication"),
                (
                    "bullets",
                    [
                        "Files: pages/authscreens/*, controllers/authcontroller/auth_controller.dart.",
                        "Android: Google Sign-In only (no Apple button). Standard bottom padding (no iOS safe-area extras).",
                    ],
                ),
                ("heading2", "Card Scanner (AI)"),
                (
                    "bullets",
                    [
                        "Files: cardscanning/*, card_scanner_controller.dart, camera_stream_capture.dart.",
                        "Android: Camera uses ImageFormatGroup.nv21; frame decode via NV21/YUV420 paths.",
                        "ML Kit stream detection + spirit level gating + HF API upload.",
                    ],
                ),
                ("heading2", "Image Download / Gallery"),
                (
                    "bullets",
                    [
                        "Files: home_controller.dart downloadImage(), MainActivity.kt scanFile channel.",
                        "SDK >= 33: Permission.photos → save to /storage/emulated/0/Pictures.",
                        "SDK < 33: Permission.storage → save to /storage/emulated/0/DCIM/Camera.",
                        "Native scanFile intent refreshes MediaStore so gallery apps see new files.",
                    ],
                ),
                ("heading2", "Subscriptions (Android)"),
                (
                    "bullets",
                    [
                        "Files: revenue_cat_purchase_service.dart, iap_controller.dart, paywall_screen.dart.",
                        "RevenueCat key: revenueCatAndroidKey (goog_***).",
                        "Product ID: monthly_subscription (monthlyBaseKeyAndroid).",
                        "Billing permission: com.android.vending.BILLING in manifest.",
                    ],
                ),
                ("heading2", "Settings & Share"),
                (
                    "bullets",
                    [
                        "Share link: https://play.google.com/store/apps/details?id=com.center.grade",
                        "Theme, language, password, FAQ, support, account deletion.",
                    ],
                ),
            ],
        ),
        (
            "10. UI/UX Structure",
            [
                ("heading2", "Navigation"),
                (
                    "bullets",
                    [
                        "GetX navigation: Get.to(), Get.off(), Get.offAll().",
                        "GetMaterialApp home: SplashScreen → Auth or Dashboard.",
                        "Dashboard bottom nav: Home, Collection, Search, Settings + drawer.",
                    ],
                ),
                ("heading2", "Theme Management"),
                (
                    "bullets",
                    [
                        "lightTheme / darkTheme in lib/apptheme/theme_data.dart.",
                        "Android LaunchTheme/NormalTheme in res/values/styles.xml.",
                        "values-v35/styles.xml opts out of edge-to-edge enforcement for Android 15.",
                    ],
                ),
                ("heading2", "Responsive Design"),
                (
                    "bullets",
                    [
                        "flutter_screenutil design size 430×932.",
                        "Android forms use smaller bottom padding than iOS (Platform.isIOS checks return false).",
                        "Portrait locked via SystemChrome.setPreferredOrientations in main.dart.",
                    ],
                ),
                ("heading2", "Android-Specific UX"),
                (
                    "bullets",
                    [
                        "No App Tracking Transparency flow (iOS-only in splash_screen.dart).",
                        "Notification permission requested on splash for all platforms after delay.",
                        "Vibration/haptic via vibration package on manual grading interactions.",
                        "Material Design widgets throughout (no Cupertino-specific auth flows).",
                    ],
                ),
            ],
        ),
        (
            "11. Assets & Resources",
            [
                ("heading2", "Images & Icons"),
                (
                    "bullets",
                    [
                        "assets/icons/, assets/images/, assets/darktheme/ — registered in pubspec.yaml.",
                        "Android launcher: android/app/src/main/res/mipmap-*/ic_launcher.png.",
                        "Launch splash: drawable/launch_background.xml.",
                    ],
                ),
                ("heading2", "Fonts"),
                (
                    "bullets",
                    [
                        "Primary: Overused Grotesk (weights 400–800).",
                        "Poppins font files present but not registered in pubspec fonts section.",
                    ],
                ),
                ("heading2", "Localization"),
                (
                    "bullets",
                    [
                        "English (en_US), Spanish (es_ES), Japanese (ja_JP), Chinese (zh_CN).",
                        "GetX Translations with keys in app_strings.dart.",
                    ],
                ),
            ],
        ),
        (
            "12. Testing & QA",
            [
                ("heading2", "Unit Tests"),
                ("para", "Not Available — no meaningful unit test suite."),
                ("heading2", "Widget Tests"),
                (
                    "bullets",
                    [
                        "test/widget_test.dart is outdated counter-app template — will fail if run as-is.",
                    ],
                ),
                ("heading2", "Recommended Android QA Checklist"),
                (
                    "bullets",
                    [
                        "Camera + ML Kit scanner on physical arm64 device (multiple OEMs).",
                        "Storage permission flows on Android 13+ (SDK 33) and Android 12 and below.",
                        "Google Sign-In with debug and release SHA fingerprints.",
                        "RevenueCat sandbox purchase, restore, and entitlement refresh.",
                        "Image download → gallery visibility via media scanner channel.",
                        "Cleartext HTTP API calls on Android 9+ devices.",
                        "Ad loading with production vs test ad unit IDs.",
                        "Dark/light theme and all four locales.",
                    ],
                ),
            ],
        ),
        (
            "13. Performance Considerations",
            [
                (
                    "bullets",
                    [
                        "ML Kit processing throttled to ~100ms intervals in card_scanner_controller.dart.",
                        "NV21 single-plane decode optimized for Android camera stream.",
                        "opencv_dart: pubspec hooks prefer_android_cmake for native OpenCV builds.",
                        "NDK abiFilters arm64-v8a only — smaller APK, no 32-bit device support.",
                        "cached_network_image and shimmer for list performance.",
                        "Camera/disposal cleanup in controller onClose().",
                    ],
                ),
            ],
        ),
        (
            "14. Known Issues / Limitations",
            [
                ("heading2", "Code Review Findings (Android)"),
                (
                    "bullets",
                    [
                        "CRITICAL: Release buildType uses signingConfig = debug — not production-ready.",
                        "CRITICAL: Backend API uses HTTP; cleartext traffic explicitly enabled in manifest.",
                        "API keys hardcoded in app_constants.dart and api_config.dart default values.",
                        "AdMob APPLICATION_ID in manifest is Google test ID (ca-app-pub-3940256099942544~3347511713).",
                        "ABI filter arm64-v8a only — excludes armeabi-v7a and x86_64 emulators for release APK.",
                        "Hardcoded storage path /storage/emulated/0 may fail on devices with non-standard storage.",
                        "UCropActivity declared in manifest but image_cropper is commented out in pubspec.",
                        "WRITE_EXTERNAL_STORAGE on SDK 33+ is deprecated; scoped storage patterns partially used.",
                        "Widget test obsolete.",
                    ],
                ),
            ],
        ),
        (
            "15. Future Improvements",
            [
                (
                    "bullets",
                    [
                        "Configure proper release signing (key.properties + upload keystore).",
                        "Migrate backend to HTTPS and remove usesCleartextTraffic.",
                        "Move all secrets to env.json or CI-injected dart-defines.",
                        "Use MediaStore API / scoped storage instead of hardcoded paths.",
                        "Add ProGuard/R8 rules for release obfuscation.",
                        "Remove unused UCrop manifest entry or re-enable image_cropper.",
                        "Add instrumented and unit tests for permission and scanner flows.",
                        "Support x86_64 for emulator testing or document arm64 emulator requirement.",
                        "Align Android and iOS handover branches and reduce Platform.is* duplication.",
                    ],
                ),
            ],
        ),
        (
            "16. Credentials & Access",
            [
                ("para", "Sensitive values are masked. Obtain full credentials from project owner / secure vault."),
                ("table", [
                    ["Credential", "Location", "Value (Masked)"],
                    ["Application ID", "build.gradle.kts", "com.center.grade"],
                    ["RevenueCat Android Key", "app_strings.dart", "goog_***************"],
                    ["Subscription Product", "app_strings.dart", "monthly_subscription"],
                    ["Firebase Android App", "firebase_options.dart", "1:499269900230:android:d88a***"],
                    ["Firebase API Key", "firebase_options.dart", "AIza****************"],
                    ["Grading API Key", "app_constants.dart", "27ba********************"],
                    ["PriceCharting API Key", "app_constants.dart", "c54e********************"],
                    ["HF API Token", "env.json (local)", "hf_*** (not in repo)"],
                    ["Backend API", "app_constants.dart", "http://139.59.67.2:8090/api/v1"],
                    ["Play Store URL", "setting_screen.dart", "play.google.com/.../id=com.center.grade"],
                ]),
                ("heading2", "Admin / Dashboard Access"),
                ("para", "Not Available in repository — refer to backend team documentation."),
            ],
        ),
        (
            "17. Handover Notes",
            [
                ("heading2", "Critical Developer Notes"),
                (
                    "bullets",
                    [
                        "Branch flutter_code is the Android handover baseline.",
                        "Always pass --dart-define-from-file=env.json for card detection.",
                        "Do not commit env.json or key.properties (gitignored).",
                        "MainActivity must remain FlutterFragmentActivity for plugin compatibility.",
                        "RevenueCat goog_ key used when Platform.isAndroid in revenue_cat_purchase_service.dart.",
                    ],
                ),
                ("heading2", "Android vs iOS Differences (Summary)"),
                (
                    "bullets",
                    [
                        "Camera format: NV21 (Android) vs BGRA8888 (iOS).",
                        "Native channel: scanFile (Android) vs saveVideoToGallery (iOS).",
                        "Auth: Google only on Android; Apple Sign-In iOS-only.",
                        "Permissions: storage/photos split by SDK 33 on Android.",
                        "ATT: iOS only; not applicable on Android.",
                        "IAP product IDs differ: monthly_subscription vs com.center.grade.monthly.",
                        "Share URL: Play Store on Android settings screen.",
                    ],
                ),
                ("heading2", "Repository"),
                (
                    "bullets",
                    [
                        "Remote: https://github.com/nikunjgoyani5/Center-Grade.git",
                        "Android Branch: flutter_code",
                        "iOS Branch: flutter_ios_code (separate handover document)",
                        "Document Generated: " + TODAY,
                    ],
                ),
            ],
        ),
    ]


def add_heading(doc: Document, text: str, level: int = 1) -> None:
    doc.add_heading(text, level=level)


def add_para(doc: Document, text: str) -> None:
    p = doc.add_paragraph(text)
    p.paragraph_format.space_after = Pt(6)


def add_bullets(doc: Document, items: list[str]) -> None:
    for item in items:
        doc.add_paragraph(item, style="List Bullet")


def build_docx(sections: list, path: Path) -> None:
    doc = Document()
    style = doc.styles["Normal"]
    style.font.name = "Calibri"
    style.font.size = Pt(11)

    title = doc.add_heading("Center Grade — Android Project Handover Document", 0)
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    sub = doc.add_paragraph(f"Version 1.0  |  Generated: {TODAY}  |  Platform: Android  |  Post Code Review")
    sub.alignment = WD_ALIGN_PARAGRAPH.CENTER
    doc.add_paragraph()

    doc.add_paragraph("Table of Contents").runs[0].bold = True
    for sec_title, _ in sections:
        doc.add_paragraph(sec_title, style="List Number")
    doc.add_page_break()

    for sec_title, blocks in sections:
        add_heading(doc, sec_title, 1)
        for block_type, content in blocks:
            if block_type == "heading2":
                add_heading(doc, content, 2)
            elif block_type == "para":
                add_para(doc, content)
            elif block_type == "bullets":
                add_bullets(doc, content)
            elif block_type == "table":
                rows = content
                table = doc.add_table(rows=len(rows), cols=len(rows[0]))
                table.style = "Table Grid"
                for r, row in enumerate(rows):
                    for c, cell in enumerate(row):
                        table.rows[r].cells[c].text = cell
                        if r == 0:
                            for p in table.rows[r].cells[c].paragraphs:
                                for run in p.runs:
                                    run.bold = True
                doc.add_paragraph()
        doc.add_paragraph()
    doc.save(path)


def build_pdf(sections: list, path: Path) -> None:
    doc = SimpleDocTemplate(
        str(path),
        pagesize=A4,
        rightMargin=0.75 * inch,
        leftMargin=0.75 * inch,
        topMargin=0.75 * inch,
        bottomMargin=0.75 * inch,
        title="Center Grade Android Project Handover",
    )
    styles = getSampleStyleSheet()
    styles.add(ParagraphStyle(name="DocTitle", parent=styles["Title"], fontSize=20,
                              textColor=colors.HexColor("#1a1a2e"), alignment=TA_CENTER, spaceAfter=12))
    styles.add(ParagraphStyle(name="Section", parent=styles["Heading1"], fontSize=14,
                              textColor=colors.HexColor("#1b5e20"), spaceBefore=14, spaceAfter=8))
    styles.add(ParagraphStyle(name="SubSection", parent=styles["Heading2"], fontSize=12,
                              textColor=colors.HexColor("#333333"), spaceBefore=10, spaceAfter=6))
    styles.add(ParagraphStyle(name="Body", parent=styles["Normal"], fontSize=10, leading=14,
                              alignment=TA_JUSTIFY, spaceAfter=6))
    styles.add(ParagraphStyle(name="DocBullet", parent=styles["Normal"], fontSize=10, leading=13,
                              leftIndent=18, spaceAfter=3))

    story = []
    story.append(Paragraph("Center Grade — Android Project Handover Document", styles["DocTitle"]))
    story.append(Paragraph(
        f"Version 1.0 &nbsp;|&nbsp; Generated: {TODAY} &nbsp;|&nbsp; Platform: Android &nbsp;|&nbsp; Post Code Review",
        styles["Body"],
    ))
    story.append(Spacer(1, 0.2 * inch))
    story.append(Paragraph("Table of Contents", styles["SubSection"]))
    for sec_title, _ in sections:
        story.append(Paragraph(f"• {sec_title}", styles["DocBullet"]))
    story.append(PageBreak())

    for sec_title, blocks in sections:
        story.append(Paragraph(sec_title, styles["Section"]))
        for block_type, content in blocks:
            if block_type == "heading2":
                story.append(Paragraph(content, styles["SubSection"]))
            elif block_type == "para":
                story.append(Paragraph(content, styles["Body"]))
            elif block_type == "bullets":
                for item in content:
                    story.append(Paragraph(f"• {item}", styles["DocBullet"]))
            elif block_type == "table":
                t = Table(content, repeatRows=1)
                t.setStyle(TableStyle([
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#e8f5e9")),
                    ("TEXTCOLOR", (0, 0), (-1, 0), colors.HexColor("#1b5e20")),
                    ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                    ("FONTSIZE", (0, 0), (-1, -1), 9),
                    ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
                    ("VALIGN", (0, 0), (-1, -1), "TOP"),
                    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#fafafa")]),
                ]))
                story.append(t)
                story.append(Spacer(1, 0.1 * inch))
        story.append(Spacer(1, 0.08 * inch))
    doc.build(story)


def main() -> None:
    sections = build_sections()
    build_docx(sections, DOCX_PATH)
    build_pdf(sections, PDF_PATH)
    print(f"Created: {DOCX_PATH}")
    print(f"Created: {PDF_PATH}")


if __name__ == "__main__":
    main()
