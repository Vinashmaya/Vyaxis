# Axel - AI Automotive Platform
 
![Axel Banner](https://via.placeholder.com/1200x400?text=Axel+Automotive+AI)
 
**Axel** is a unified AI platform for automotive dealerships, integrating advanced Generative AI (Gemini, Imagen, Veo) directly into sales and service workflows. It consists of a native iOS iPad application and a companion Web Extension/App.
 
## 🚀 Features
 
### 📱 Axel iOS (iPad)
The primary interface for sales agents and managers.
- **Chat Assistant**: Context-aware AI chat with "HMLR" Memory (Short-termm, Long-term, Reinforcement).
- **Media Gallery**: Centralized asset management for generated marketing materials (Images, Videos).
- **Veeelox Suite**: Native integration of the Veeelox translation tool.
    - **Text**: Gemini-powered translation with Markdown formatting.
    - **Voice**: Real-time bi-directional translation for customer interactions using Gemini Live.
- **Personas**: Specialized AI agents (Sales Expert, Finance Wizard, Service Advisor).
- **Catalogue**: CDJR vehicle database integration.
 
### 🌐 Axel Web (Firebase)
Backend services and web companion.
- **Auth**: Unified Firebase Authentication.
- **Firestore**: Real-time database for users, sessions, memory, and gallery assets.
- **Cloud Functions**: Serverless backend for complex AI orchestration.
 
## 🛠 Tech Stack
 
**iOS**:
- **Language**: Swift 5.9 (SwiftUI)
- **Architecture**: MVVM + Services
- **Dependencies**: Firebase (Auth, Firestore, Storage), GoogleGenerativeAI, MarkdownUI (removed in favor of native).
- **Minimum Target**: iPadOS 16.0
 
**Backend**:
- **Platform**: Google Firebase
- **AI Models**: Gemini 1.5 Pro, Gemini 3 Pro (Preview), Gemini Live (Realtime API).
 
## 📦 Setup Instructions
 
### Prerequisites
- Xcode 15+
- CocoaPods (`sudo gem install cocoapods`)
- Node.js 18+ (for Cloud Functions)
 
### iOS Installation
1.  Clone the repository.
2.  Navigate to `Axel iOS/Dev/Axel`.
3.  Run `pod install --repo-update`.
4.  Open `Axel.xcworkspace`.
5.  Ensure `GoogleService-Info.plist` is present in the `Axel` target.
6.  Build and Run on iPad Simulator or Device.
 
### Important Usage Notes
- **Microphone**: The app requires microphone access for Veeelox Voice Mode.
- **Gemini API**: The project uses a restricted demo API key. For production, configuring Firebase App Check is recommended.
 
## 🎨 Design System ("Vyaxis")
Axel uses the **Vyaxis** design language, featuring:
- **Typography**: Integral CF (Brand), Inter (Body).
- **Colors**: Deep Indigo (`#6366f1`) and Veeelox Red (`#ef4444`).
- **Styling**: Glassmorphism, smooth gradients, and haptic feedback.
 
## 📁 Project Structure
```
Axel/
├── Models/         # Data structures (User, Message, Asset)
├── Views/          # SwiftUI Views
│   ├── Chat/       # Chat interface & Settings
│   ├── Gallery/    # Media asset management
│   ├── Translation/# Veeelox (TranslationView, LiveListenView)
│   └── Main/       # Navigation & TabView
├── Services/       # Business Logic (Auth, Gemini, Audio)
├── ViewModels/     # State management
└── Extensions/     # Helpers (Color, Font+Vyaxis)
```
 
---
*Built by [Your Team Name] for Advanced Agentic Coding.*
