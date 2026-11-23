# scAIn

> **Scan your notes once. Ask anywhere, even offline.**

scAIn is an iOS study app for students who want doubt-solving grounded in their own material. Scan or import textbook pages and class notes while online. Later — with no signal — ask questions and get answers drawn from your own notes, with the source shown. Complex questions fall back to the cloud only when needed.

## ✨ Features

- **📸 Scan & Import** — Use VisionKit camera or PDF import to capture your study material
- **🔍 Smart Chunking** — Cloud-powered extraction breaks pages into searchable chunks
- **✈️ Offline Q&A** — Ask questions in airplane mode using Apple's on-device Foundation Model
- **☁️ Cloud Fallback** — Hard questions automatically route to Gemini Flash in the cloud
- **📎 Source Grounding** — Every answer shows exactly which chunk from your notes it came from
- **🏷️ Model Badge** — See at a glance whether on-device or cloud answered your question

## 🏗️ How Firebase AI Logic Is Used

scAIn uses **Firebase AI Logic** for hybrid inference — the core of the app:

1. **On-Device Inference** (Apple Foundation Models via Firebase AI Logic SDK)
   - BM25 retrieves relevant chunks from SwiftData
   - Prompt builder stays under the token limit
   - On-device model generates grounded answers — zero cost, full privacy, works offline

2. **Cloud Fallback** (Gemini 2.5 Flash via Firebase AI Logic)
   - Complex questions that exceed on-device capability route to the cloud
   - PDF page extraction uses cloud Gemini with structured JSON output
   - Firebase App Check secures all cloud calls

3. **Remote Config** — Model name, chunk count, routing threshold, and kill switch are all tunable from the Firebase console without an app update

## 🚀 Setup

### Prerequisites
- Xcode 27.0+
- iPhone with iOS 27+ (Apple Intelligence supported recommended)
- Free Apple Developer account
- Firebase project with AI Logic enabled

### Steps

1. **Clone the repo**
   ```bash
   git clone https://github.com/YOUR_USERNAME/scAIn.git
   cd scAIn
   ```

2. **Firebase setup**
   - Create a project at [console.firebase.google.com](https://console.firebase.google.com)
   - Enable **AI Logic** → **Gemini Developer API**
   - Enable **App Check** and register your debug token
   - Download `GoogleService-Info.plist` and place it in `scAIn/scAIn/`

3. **Open in Xcode**
   ```bash
   open scAIn/scAIn.xcodeproj
   ```
   - SPM dependencies resolve automatically
   - Set your signing team under Signing & Capabilities
   - Build and run on a physical device

## 📋 Requirements

| Component | Minimum |
|-----------|---------|
| iOS | 27.0 |
| Xcode | 27.0 |
| Swift | 6.4 |
| Firebase iOS SDK | 12.13.0+ |

## 📄 License

This project is licensed under the Apache License 2.0 — see the [LICENSE](LICENSE) file for details.
