# CLICK & TAP | Flutter mobile application

---
# Academic data

## Tecnológico de Software
## Frontend development and mobile applications
## Teacher Rodrigo Gaxiola
## Student Giovana Díaz

---

Flutter mobile frontend for **Click & Tap**, built for the **Project of Unit 3** delivery and connected to a **Spring Boot + PostgreSQL** backend, **Supabase Storage**, and **Firebase Authentication**.

## Overview
Click & Tap is a mobile storefront and management application for customizable products (**NFC**, **QR**, or **Both**, across materials such as **Acrylic**, **MDF**, and **Other**). It includes customer catalog browsing, search and category filtering, product customization, a WhatsApp order handoff flow, Firebase/Google Sign-In with a profile badge in Settings, and an admin CRUD workflow.

## Key Features

- **Brand System & Localization:** Custom Click & Tap visual identity (`Plus Jakarta Sans`, navy/blue palette, custom brand marks, **Tapi** character, and Rive animations) with light/dark theme switching and Spanish/English support[cite: 1, 2, 13].
- **Product Catalog & Search:** Grid catalog displaying product images from Supabase Storage (`imageUrl` with fallback handling), formatted pricing, stock indicators (including low-stock alerts), real-time search, category filtering, and a retryable server-unavailable state[cite: 1, 2].
- **Product Customization & WhatsApp Handoff:** Configure material, technology (`NFC`, `QR`, or `Both`), and custom notes on product detail, review items in the cart, and launch a pre-filled WhatsApp order summary before clearing the cart[cite: 1].
- **Authentication & Profile Badge:** Email/password and Google Sign-In via Firebase Authentication, plus a Settings screen showing the authenticated user's profile badge (`FirebaseAuth.instance.currentUser`) and session controls[cite: 1, 3].
- **Admin Product CRUD:** Create, read, update, and delete products connected to the Spring Boot API and PostgreSQL database[cite: 1, 2].
- **Bonus Features:** Voice search support and Rive animation integration[cite: 1].


## Project Structure

```text
lib/
├── core/         # App state, configuration, and localized strings
├── models/       # Domain & API models (e.g., Product)
├── screens/      # Welcome, Auth, Home shell, Catalog, Detail, Cart, Scan, Settings, Admin
├── services/     # Backend API client and cart state/service
├── theme/        # Light and dark theme definitions (CTTheme)
└── widgets/      # Brand marks, Tapi, Rive animations, product grid, and shared UI
```

## Prerequisites & Setup

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Firebase Configuration:**
   - Ensure Firebase is configured for your target platform (`firebase_options.dart` and Android/iOS files) and **Google** sign-in is enabled in Firebase Authentication[cite: 1, 3, 13].
   - For Android Google Sign-In, register your app's SHA-1 fingerprint in Firebase and run `flutterfire configure` if needed[cite: 1].
3. **Backend & Supabase Storage:**
   - Start the Spring Boot backend connected to PostgreSQL (with `V4` migrations applied) and verify the base API URL configured in `lib/core/` or `lib/services/`[cite: 1, 13].
   - Ensure product images are hosted in the public `productos` bucket in Supabase Storage and referenced via `imageUrl`[cite: 1].

## Running the App

Run on an Android emulator or physical mobile device (recommended for Hito 2 mobile demonstration)[cite: 1]:

```bash
flutter analyze
flutter test
flutter run
```

## Academic Context

Developed as part of the **Desarrollo de Software y Negocios Digitales** coursework at **Tecnológico de Software** (**Hito 2: Entrega final**).