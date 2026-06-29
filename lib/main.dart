import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_litert/flutter_litert.dart';
import 'pantalla_camara.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clasificador Bichos',
      theme: ThemeData(primarySwatch: Colors.green),
      home: const PantallaInicio(),
    );
  }
}

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});
  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  Interpreter? _interprete;
  List<String> _etiquetas = [];
  File? _imagen;
  List<String> _resultados = [];
  bool _cargando = false;

  void _abrirCamara() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PantallaCamara(
          interprete: _interprete!,
          etiquetas: _etiquetas,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _cargarModelo();
  }

  // Carga modelo y etiquetas (una sola vez)
  Future<void> _cargarModelo() async {
    _interprete = await Interpreter.fromAsset('assets/modelo_bichos.tflite');
    final texto = await rootBundle.loadString('assets/etiquetas.txt');
    _etiquetas = texto.trim().split('\n').map((e) => e.trim()).toList();
    setState(() {});
  }

  Future<void> _elegirYClasificar() async {
    final picker = ImagePicker();
    final foto = await picker.pickImage(source: ImageSource.gallery);
    if (foto == null) return;

    setState(() {
      _cargando = true;
      _imagen = File(foto.path);
      _resultados = [];
    });

    final bytes = await File(foto.path).readAsBytes();
    final original = img.decodeImage(bytes)!;
    final redim = img.copyResize(original, width: 224, height: 224);

    // Pixeles CRUDOS a float (0..255). El modelo normaliza por dentro (Rescaling).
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

    // Salida: 5 categorias
    final salida = List.filled(1 * 5, 0.0).reshape([1, 5]);
    _interprete!.run(entrada, salida);

    // Ordena las 5 de mayor a menor
    final List<double> probs = List<double>.from(salida[0]);
    final indices = List<int>.generate(5, (k) => k);
    indices.sort((a, b) => probs[b].compareTo(probs[a]));

    final lista = <String>[];
    for (final idx in indices) {
      final pct = (probs[idx] * 100).toStringAsFixed(1);
      lista.add('${_etiquetas[idx]}: $pct%');
    }

    setState(() {
      _resultados = lista;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clasificador de Bichos')),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              if (_imagen != null) Image.file(_imagen!, height: 250),
              const SizedBox(height: 20),
              if (_cargando)
                const CircularProgressIndicator()
              else ...[
                ElevatedButton(
                  onPressed: _interprete == null ? null : _elegirYClasificar,
                  child: const Text('Subir foto'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _interprete == null ? null : _abrirCamara,
                  child: const Text('Cámara en vivo'),
                ),
              ],
              const SizedBox(height: 20),
              ..._resultados.map((r) => Text(r,
                  style: const TextStyle(fontSize: 18))),
            ],
          ),
        ),
      ),
    );
  }
}