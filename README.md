# VisionVoice AI 🎨🔊🎬

A Flutter mobile application that combines AI-powered **Text-to-Speech**, **Image Generation**, and **Text-to-Video** generation into one sleek, dark-themed interface.

---

## Features

### 🔊 Text to Speech (TTS)
- Convert any text to natural-sounding speech using the device's built-in TTS engine
- Adjustable **speech rate** and **pitch** controls
- Multi-language support: English (US/UK), Urdu, Arabic, French, German, Spanish
- Voice selection from available system voices
- Play, pause, and stop controls

### 🎨 AI Image Generation
- Generate high-quality images from text prompts via the **Hugging Face API**
- Multiple model options:
  - **FLUX** – Best quality (default)
  - **FLUX Realism** – Photorealistic output
  - **FLUX Anime** – Anime & illustration style
  - **FLUX 3D** – 3D render style
  - **Turbo** – Fastest generation
- Style presets: Photorealistic, Anime, Oil Painting, Pixel Art, Watercolor, 3D Render
- Aspect ratio selector: Landscape, Portrait, Square, Wide
- Negative prompt support
- One-tap save to device gallery

### 🎬 Text to Video
- Generate short AI videos from text prompts using the **Replicate API** (MiniMax Video-01 model)
- Built-in video player with play/pause and replay controls
- Optional **prompt optimizer** for better results
- Save generated videos directly to gallery
- Prompt example suggestions

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| TTS Engine | `flutter_tts ^4.0.2` |
| HTTP Client | `http ^1.2.0` |
| Video Playback | `video_player ^2.9.2` |
| File Storage | `path_provider ^2.1.4` |
| Gallery Save | `gal ^2.3.0` |
| Permissions | `permission_handler ^11.3.0` |
| Image Generation API | Hugging Face Inference API |
| Video Generation API | Replicate API (MiniMax Video-01) |

---

## Project Structure

```
lib/
├── main.dart                  # App entry point, theme, tab navigation
└── screens/
    ├── splash_screen.dart     # Animated splash screen
    ├── tts_screen.dart        # Text-to-Speech screen
    ├── image_gen_screen.dart  # AI Image Generation screen
    └── text_to_video.dart     # Text-to-Video screen

assets/
└── splash/
    └── splash_bg.png          # Splash screen background
```

---

## Getting Started

### Prerequisites
- Flutter SDK `>=3.0.0 <4.0.0`
- Dart SDK
- Android Studio or VS Code with Flutter extension
- A device or emulator running Android or iOS

### Installation

1. **Clone the repository**
   ```bash
   git clone <repo-url>
   cd visionvoiceAI
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure API Keys**

   Open `lib/screens/text_to_video.dart` and replace the Replicate API token:
   ```dart
   static const String _replicateApiToken = 'YOUR_REPLICATE_API_TOKEN';
   ```

   For image generation, update the Hugging Face API token in `lib/screens/image_gen_screen.dart`.

4. **Run the app**
   ```bash
   flutter run
   ```

---

## API Configuration

### Hugging Face (Image Generation)
- Sign up at [huggingface.co](https://huggingface.co)
- Generate an API token from your account settings
- Used for FLUX and Turbo image generation models

### Replicate (Text-to-Video)
- Sign up at [replicate.com](https://replicate.com)
- Get your API token from the dashboard
- Uses the `minimax/video-01` model

---

## Platform Support

| Platform | Supported |
|---|---|
| Android | ✅ |
| iOS | ✅ |
| Web | ✅ |
| Windows | ✅ |
| macOS | ✅ |
| Linux | ✅ |

---

## Permissions

The app requires the following permissions:

- **Storage / Media Library** – To save generated images and videos to the gallery
- **Internet** – To call Hugging Face and Replicate APIs

---

## Screenshots

The app features a dark, purple-accented UI (`#0F0F1A` background, `#6C63FF` primary) with three main tabs accessible from the home screen:
- **TTS** tab
- **Image Gen** tab  
- **Video** tab

---

## License

This project is for personal/educational use. 

Developed by

Muhammad Atif Javeid
