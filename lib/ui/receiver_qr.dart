import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// Paints a QR code locally. The phone camera needs a light quiet zone
/// and crisp modules, so each module is an integer number of pixels.
class ReceiverQrCode extends StatelessWidget {
  const ReceiverQrCode({
    super.key,
    required this.data,
    this.modulePixels = 5,
  });

  final String data;
  final int modulePixels;

  static QrImage imageFor(String data) {
    return QrImage(
      QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = imageFor(data);
    const quiet = 4;
    final side = ((image.moduleCount + quiet * 2) * modulePixels).toDouble();
    return Semantics(
      label: '接收網址 QR code',
      child: CustomPaint(
        key: const Key('receiver-qr'),
        size: Size.square(side),
        painter: _QrPainter(data: data, image: image, modulePixels: modulePixels),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter({
    required this.data,
    required this.image,
    required this.modulePixels,
  });

  final String data;
  final QrImage image;
  final int modulePixels;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()
      ..color = Colors.white
      ..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, background);
    final modules = image.moduleCount;
    if (modules <= 0 || modulePixels <= 0) {
      return;
    }
    const quiet = 4;
    final cell = modulePixels.toDouble();
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var row = 0; row < modules; row++) {
      for (var col = 0; col < modules; col++) {
        if (!image.isDark(row, col)) {
          continue;
        }
        canvas.drawRect(
          Rect.fromLTWH((col + quiet) * cell, (row + quiet) * cell, cell, cell),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.modulePixels != modulePixels;
  }
}
