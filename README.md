# SiriAI (`com.terenceethan33.siriai`)

A rootless iOS jailbreak tweak (`iphoneos-arm64`, tested on **iOS 15.8.8 / iPhone 7 Plus A1784**) that routes complex Siri questions to the **Google Gemini API** while keeping easy utility commands (timers, alarms, calls, texts, device toggles) on **Apple's Siri servers**.

## Features
- **Smart Intent Routing:** Automatically keeps local actions (`timer`, `alarm`, `reminder`, `call`, `text`, `volume`, `brightness`, `wifi`, `bluetooth`, `flashlight`, `weather`, `music`) on native Siri.
- **Gemini AI Fallback:** Sends general knowledge, explanations, math, and open-ended questions to Google Gemini (`gemini-2.5-flash` by default).
- **Spoken + Visual Reply:** Reads the answer aloud using `AVSpeechSynthesizer` and displays a clean popup card.
- **Native Settings Panel:** Configure your Google AI Studio API key, select your preferred Gemini model, and respring directly from **Settings → SiriAI**.

## Automatic `.deb` Compilation via GitHub Actions
This repository includes `.github/workflows/build.yml`. Every time you push code to `main`, GitHub automatically builds the signed rootless `.deb` on a macOS runner:
1. Open your repository (`terenceethan33/siri-ai-for-rootless-ios`) on GitHub.
2. Go to the **Actions** tab → click the latest **Build Rootless DEB** run.
3. Download **`com.terenceethan33.siriai-rootless-deb`** under **Artifacts**.
4. Unzip and install the `.deb` via **Sileo** or **Filza**, then respring.

## Manual Compilation (Theos)
```bash
make package FINALPACKAGE=1
```
