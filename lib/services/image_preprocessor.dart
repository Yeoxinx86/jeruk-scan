import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PreprocessRequest {
  final Uint8List imageBytes;
  final int inputSize;
  final List<double> mean;
  final List<double> std;

  const PreprocessRequest({
    required this.imageBytes,
    required this.inputSize,
    required this.mean,
    required this.std,
  });
}

/// Decodes raw image bytes, applies EXIF orientation correction, resizes to
/// [inputSize] x [inputSize] with bilinear interpolation (matching model
/// training preprocessing), and converts to normalized NCHW Float32List.
Float32List preprocessImageBytes(PreprocessRequest req) {
  final decoded = img.decodeImage(req.imageBytes);
  if (decoded == null) {
    throw const FormatException('Gagal membaca file gambar. Gunakan foto JPG atau PNG.');
  }

  final oriented = img.bakeOrientation(decoded);
  final resized = (oriented.width == req.inputSize && oriented.height == req.inputSize)
      ? oriented
      : img.copyResize(
          oriented,
          width: req.inputSize,
          height: req.inputSize,
          interpolation: img.Interpolation.linear,
        );

  final size = req.inputSize;
  final planeSize = size * size;
  final tensor = Float32List(3 * planeSize);

  final m0 = req.mean[0];
  final m1 = req.mean[1];
  final m2 = req.mean[2];
  final s0 = req.std[0];
  final s1 = req.std[1];
  final s2 = req.std[2];

  const inv255 = 1.0 / 255.0;
  var idx = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = resized.getPixel(x, y);
      final r = p.r * inv255;
      final g = p.g * inv255;
      final b = p.b * inv255;

      tensor[idx] = (r - m0) / s0;
      tensor[planeSize + idx] = (g - m1) / s1;
      tensor[2 * planeSize + idx] = (b - m2) / s2;
      idx++;
    }
  }

  return tensor;
}
