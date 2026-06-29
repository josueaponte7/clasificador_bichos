import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_litert/flutter_litert.dart';

class PantallaCamara extends StatefulWidget {
  final Interpreter interprete;
  final List<String> etiquetas;

  const PantallaCamara({
    super.key,
    required this.interprete,
    required this.etiquetas,
  });

  @override
  State<PantallaCamara> createState() => _PantallaCamaraState();
}

class _PantallaCamaraState extends State<PantallaCamara> {
  CameraController? _controlador;
  bool _ocupado = false;
  List<String> _resultados = [];
  String _ultimaTop = '';
  String _candidata = '';
  int _vecesSeguidas = 0;

  @override
  void initState() {
    super.initState();
    _iniciarCamara();
  }

  Future<void> _iniciarCamara() async {
    final camaras = await availableCameras();
    final trasera = camaras.first;
    _controlador = CameraController(
      trasera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _controlador!.initialize();
    if (!mounted) return;
    await _controlador!.startImageStream(_procesarFotograma);
    setState(() {});
  }

  void _procesarFotograma(CameraImage imagen) async {
    if (_ocupado) return;
    _ocupado = true;

    try {
      final rgb = _convertirYUVaRGB(imagen);
      final redim = img.copyResize(rgb, width: 224, height: 224);

      // Pixeles CRUDOS a float (0..255). El modelo normaliza por dentro.
      final input = Float32List(1 * 224 * 224 * 3);
      int i = 0;
      for (int y = 0; y < 224; y++) {
        for (int x = 0; x < 224; x++) {
          final p = redim.getPixel(x, y);
          input[i++] = p.r.toDouble();
          input[i++] = p.g.toDouble();
          input[i++] = p.b.toDouble();
        }
      }
      final entrada = input.reshape([1, 224, 224, 3]);
      final salida = List.filled(1 * 5, 0.0).reshape([1, 5]);
      widget.interprete.run(entrada, salida);

      final probs = List<double>.from(salida[0]);
      final indices = List<int>.generate(5, (k) => k);
      indices.sort((a, b) => probs[b].compareTo(probs[a]));

      final lista = <String>[];
      for (final idx in indices) {
        final pct = (probs[idx] * 100).toStringAsFixed(1);
        lista.add('${widget.etiquetas[idx]}: $pct%');
      }

      // Estabilizador: solo actualiza si la top se repite 3 veces
      final topActual = widget.etiquetas[indices[0]];
      if (topActual == _ultimaTop) {
        // ya se muestra, no hacemos nada
      } else if (topActual == _candidata) {
        _vecesSeguidas++;
        if (_vecesSeguidas >= 3) {
          _ultimaTop = topActual;
          if (mounted) setState(() => _resultados = lista);
        }
      } else {
        _candidata = topActual;
        _vecesSeguidas = 1;
      }
    } catch (e) {
      // ignora un fotograma suelto que falle
    }

    _ocupado = false;
  }

  img.Image _convertirYUVaRGB(CameraImage imagen) {
    final ancho = imagen.width;
    final alto = imagen.height;
    final salida = img.Image(width: ancho, height: alto);

    final planoY = imagen.planes[0];
    final planoU = imagen.planes[1];
    final planoV = imagen.planes[2];

    final bytesPorFilaUV = planoU.bytesPerRow;
    final bytesPorPixelUV = planoU.bytesPerPixel ?? 1;

    for (int y = 0; y < alto; y++) {
      for (int x = 0; x < ancho; x++) {
        final indiceY = y * planoY.bytesPerRow + x;
        final indiceUV =
            (y ~/ 2) * bytesPorFilaUV + (x ~/ 2) * bytesPorPixelUV;

        final valY = planoY.bytes[indiceY];
        final valU = planoU.bytes[indiceUV];
        final valV = planoV.bytes[indiceUV];

        int r = (valY + valV * 1436 ~/ 1024 - 179).clamp(0, 255);
        int g = (valY -
            valU * 46549 ~/ 131072 +
            44 -
            valV * 93604 ~/ 131072 +
            91)
            .clamp(0, 255);
        int b = (valY + valU * 1814 ~/ 1024 - 227).clamp(0, 255);

        salida.setPixelRgb(x, y, r, g, b);
      }
    }
    return salida;
  }

  @override
  void dispose() {
    _controlador?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _controlador == null || !_controlador!.value.isInitialized
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            AppBar(title: const Text('Cámara en vivo')),
            Expanded(
              child: Center(
                child: CameraPreview(_controlador!),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.black87,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _resultados
                    .map((r) => Text(r,
                    style: const TextStyle(
                        fontSize: 18, color: Colors.white)))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}