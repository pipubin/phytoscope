# 🌱 Phytoscope

AI app for plant disease detection.  
Built with Flutter and YOLOv11 TFLite for real-time image analysis.

## Features

- 📸 Camera integration for real-time plant photography
- 🤖 YOLOv11 TFLite model for disease detection
- 📱 Modern Material Design 3 UI
- 🔍 Detailed diagnosis results with confidence scores
- 💡 Treatment recommendations
- 📋 Support for 38 different plant diseases

## Supported Plant Diseases

The app can detect diseases in:

- Apple, Blueberry, Cherry, Corn, Grape, Orange, Peach
- Pepper, Potato, Raspberry, Soybean, Squash, Strawberry, Tomato

## Requirements

- Flutter SDK >= 3.4.0
- Android SDK 21+ (Android 5.0+)
- Camera permission
- Internet connection (for potential model updates)

## Installation & Setup

1. **Clone the repository**

   ```bash
   git clone <repository-url>
   cd phytoscop
   ```

2. **Install Flutter dependencies**

   ```bash
   flutter pub get
   ```

3. **Verify assets are properly configured**
   - Ensure `assets/models/yolov11_plant.tflite` exists
   - Ensure `assets/models/labels.txt` exists

4. **Build for Android**

   ```bash
   flutter build apk --release
   ```

## Project Structure

```text
lib/
├── main.dart                          # App entry point
├── models/
│   └── diagnosis_result.dart          # Result data model
├── screens/
│   ├── camera_screen.dart            # Camera interface
│   └── result_screen.dart            # Results display
└── services/
    └── image_processing_service.dart  # TFLite model integration

android/
├── app/
│   ├── build.gradle                  # Android build configuration
│   └── src/main/
│       ├── AndroidManifest.xml       # App permissions and config
│       └── kotlin/com/photoscop/app/
│           └── MainActivity.kt       # Android activity
└── build.gradle                      # Root Gradle config

assets/
└── models/
    ├── yolov11_plant.tflite          # YOLOv11 TFLite model
    └── labels.txt                    # Disease class labels
```

## Key Dependencies

- `camera: ^0.10.5+5` - Camera functionality
- `tflite_flutter: ^0.10.4` - TensorFlow Lite integration
- `tflite_flutter_helper: ^0.4.2` - TFLite utilities
- `image: ^4.1.7` - Image processing
- `permission_handler: ^11.3.1` - Permission management
- `path_provider: ^2.1.2` - File system access

## Android Configuration

- **Package Name**: `com.photoscop.app`
- **Min SDK**: 21 (Android 5.0)
- **Target SDK**: 34 (Android 14)
- **Compile SDK**: 34
- **Permissions**: Camera, Internet, Write External Storage

## Usage

1. Launch the app
2. Grant camera permission when prompted
3. Point the camera at a plant leaf
4. Tap the capture button to take a photo
5. View the disease detection results
6. Read treatment recommendations

## Building for Google Play

1. **Generate signed APK**

   ```bash
   flutter build apk --release --split-per-abi
   ```

2. **Generate App Bundle (recommended)**

   ```bash
   flutter build appbundle --release
   ```

3. **Upload to Google Play Console**
   - Use the generated `.aab` file for production
   - Start with Internal Testing track

## Troubleshooting

### Camera Issues

- Ensure camera permission is granted
- Check if device has a working camera
- Restart the app if camera fails to initialize

### Model Loading Issues

- Verify `yolov11_plant.tflite` is in `assets/models/`
- Check that the model file is not corrupted
- Ensure sufficient device memory

### Build Issues

- Run `flutter clean` and `flutter pub get`
- Check Android SDK and build tools versions
- Verify Gradle configuration

## Disclaimer

This app provides preliminary plant disease detection for educational purposes only. Results should not be considered as professional medical or agricultural advice. Always consult with qualified plant experts for accurate diagnosis and treatment.

## License

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

   http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.


This project is for educational and research purposes.
