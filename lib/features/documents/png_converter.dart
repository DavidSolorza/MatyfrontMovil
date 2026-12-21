import 'dart:typed_data';
import 'dart:ui' as ui;

Future<Uint8List> convertToPngBytes(Uint8List rawBytes) async {
  final codec = await ui.instantiateImageCodec(rawBytes);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) {
    throw Exception('No se pudo convertir la imagen a PNG.');
  }
  return data.buffer.asUint8List();
}
