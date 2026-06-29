# clasificador_bichos — App de clasificación con modelo propio on-device

App Flutter que ejecuta un **modelo de imágenes entrenado a medida**
directamente en el teléfono (sin servidor, sin conexión). Clasifica cinco
categorías —aloe vera, cucaracha, mandarina, mosca y paloma— tanto desde una
foto de la galería como con la **cámara en vivo** en tiempo real.

Toda la inferencia ocurre en el dispositivo mediante TensorFlow Lite (LiteRT).

## Qué demuestra

- Integración de un modelo propio (`.tflite`) en una app Flutter real
- Inferencia **on-device** con `flutter_litert`, sin conexión ni servidor
- Dos modos de uso: foto fija (galería) y cámara en vivo
- Procesamiento de fotogramas en tiempo real con filtro de estabilidad
  (confirma una predicción solo tras 3 lecturas consecutivas iguales)
- Conversión manual del formato de cámara (YUV420 → RGB) y preprocesado
  de imagen acorde al modelo

## El modelo

El modelo se entrenó por separado mediante transfer learning sobre MobileNetV2,
alcanzando un 95% de precisión en validación. El proceso completo de
entrenamiento (dataset, notebook y exportación a TensorFlow Lite) está aquí:

**→ [clasificador-imagenes-tflite](https://github.com/josueaponte7/clasificador-imagenes-tflite)**

Esta separación es intencional: un repositorio entrena el modelo, este lo
ejecuta en producción sobre un dispositivo móvil.

## Stack

- Flutter / Dart
- `flutter_litert` (TensorFlow Lite / LiteRT en dispositivo)
- `camera` (captura en vivo) · `image_picker` (galería) · `image` (procesado)
- Modelo MobileNetV2 reentrenado (5 categorías), formato `.tflite` cuantizado

## Cómo ejecutarlo

1. Tener Flutter instalado ([guía oficial](https://docs.flutter.dev/get-started/install))
2. Clonar el repositorio
3. `flutter pub get`
4. Conectar un dispositivo Android (mínimo Android 5.0 / API 21)
5. `flutter run`

## Categorías reconocidas

aloe vera · cucaracha · mandarina · mosca · paloma