# Vyaxis (formerly Axel) - Unified Automotive AI Platform

> **Status**: 🚧 Active Development | **Build**: Stable (iOS 15+) | **Deployment**: Local Testing

**Vyaxis** is the evolution of the "Axel" project—a unified AI operating system designed for modern automotive dealerships. It bridges the gap between sales, service, and finance by deploying specialized AI agents directly onto the showroom floor via iPad.

---

## 🛑 Current Critical Issues
### ⚠️ Gemini Live Socket Error
**Status**: UNRESOLVED
**Description**: The "Voice" mode in the Veeelox module fails to establish a WebSocket connection.
- **Error**: `The operation couldn’t be completed. Socket is not connected` / `NSPOSIXErrorDomain Code=50 "Network is down"` or generic handshake failures.
- **Investigation Log**:
    1. **API Key**: Verified as correct (Production key from `GoogleService-Info.plist` ending in `...FMU`).
    2. **Model Name**: Updated to match the working TypeScript implementation: `gemini-2.5-flash-native-audio-preview-12-2025`.
    3. **Network**: Standard REST API calls (Chat, Text Translation) **are working**. Only the WebSocket connection for real-time audio is failing.
    4. **Hypothesis**: The experimental/preview WebSocket endpoint may require specific headers (e.g., `user-agent` spoofing), cookies, or is geoblocked/restricted on this specific network configuration. It may also be a mismatch between the `URLSessionWebSocketTask` implementation and the specific protocol requirements of the Gemini Multimodal Live API (BidiGenerateContent).

---

## 📜 Project History & Evolution

### Phase 1: "Axel" (The Chatbot)
- **Goal**: Create a simple AI assistant for sales reps.
- **Tech**: Basic Gemini 1.5 Pro wrapper.
- **Features**: Single-turn chat, basic vehicle Q&A.

### Phase 2: "Veeelox" Integration (The Tool)
- **Goal**: Solve the language barrier in dealerships.
- **Action**: Ported the standalone "Veeelox" web app into a native SwiftUI module.
- **Features**: Text translation (Markdown support), bidirectional voice mode (concept).

### Phase 3: The "HMLR" Memory System
- **Goal**: Make the AI "remember" customers and context.
- **Tech**: Firestore-backed "Hybrid Memory Layered Retrieval".
- **Features**: Long-term customer profiles service history tracking, specialized personas (Sales vs. Service).

### Phase 4: Rebranding to "Vyaxis" (The Platform)
- **Goal**: Unify disparate tools (Chat, Translation, Gallery, Catalogue) into a single OS.
- **Action**: Complete UI overhaul using the **Vyaxis Design System** (Integral CF font, Deep Indigo/Red palette, Glassmorphism).
- **Date**: January 2026.
- **Technical**:
    - **Repo Migration**: Moved from a cluttered `Axel` folder to a clean `Vyaxis` repository to resolve Xcode crashing and corrupted DerivedData.
    - **Dependency Cleanup**: Suppressed aggressive CocoaPods warnings (via `GCC_WARN_INHIBIT_ALL_WARNINGS`).

---

## 🏛 Architecture & Scope

### 📱 iOS Client (iPad)
The Sales Consultant's primary tool.
- **Core Modules**:
    - **Agentic Chat**: The central hub for AI interaction.
    - **Veeelox**: Real-time translation suite.
    - **Catalogue**: Live inventory and vehicle specs (CDJR data).
    - **Gallery**: Asset management for AI-generated marketing content.
- **Tech Stack**:
    - Swift 5.9 / SwiftUI
    - MVVM + Services Pattern
    - Firebase (Auth, Firestore, Storage, Functions)
    - Google Generative AI SDK (native)

### ☁️ Backend (Firebase)
- **Functions**: Serverless orchestration for complex tasks (thumbnail generation, cross-referencing inventory).
- **Firestore**: Source of truth for User Sessions, Chat History, and Vehicle Data.

---

## 🛠 Setup & Installation

**Prerequisites**:
- Xcode 15+
- CocoaPods

**Quick Start**:
1. Open terminal in `Vyaxis/`.
2. Run `open Axel.xcworkspace`.
3. Select your target (iPad Simulator or Device).
4. **Run**.

**Directory Structure**:
```
Vyaxis/
├── Axel/
│   ├── Services/       # Core Logic (GeminiLive, Auth, etc.)
│   ├── Views/          # SwiftUI Interfaces (Chat, Gallery, etc.)
│   ├── Models/         # Data definitions
│   └── Assets/         # Vyaxis Design Tokens
└── Pods/               # Managed Dependencies
```

---
*Maintained by the Agentic Coding Team.*
