import 'dart:io';

import 'package:image/image.dart' as img;

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/generate_windows_ico.dart <input_png> <output_ico>');
    exitCode = 64;
    return;
  }

  final input = File(args[0]);
  final output = File(args[1]);

  if (!input.existsSync()) {
    stderr.writeln('Input not found: ${input.path}');
    exitCode = 66;
    return;
  }

  final bytes = await input.readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    stderr.writeln('Failed to decode image: ${input.path}');
    exitCode = 65;
    return;
  }

  final sizes = <int>[16, 24, 32, 48, 64, 128, 256];
  final frames = <img.Image>[];
  for (final s in sizes) {
    frames.add(
      img.copyResize(
        decoded,
        width: s,
        height: s,
        interpolation: img.Interpolation.average,
      ),
    );
  }
  final icoBytes = img.IcoEncoder().encodeImages(frames);

  await output.parent.create(recursive: true);
  await output.writeAsBytes(icoBytes);
  stdout.writeln('Wrote: ${output.path}');
}

