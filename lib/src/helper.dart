import 'dart:typed_data' show Uint8List;

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart' show PaperSize, CapabilityProfile, Generator, PosAlign, PosTextSize, PosStyles, PosColumn;
import 'package:image/image.dart' as img;

class PrinterHelper {
  final PaperSize paperSize;
  late CapabilityProfile _profile;
  late Generator _generator;

  PrinterHelper({this.paperSize = PaperSize.mm80});

  Future<void> init() async {
    _profile = await CapabilityProfile.load();
    _generator = Generator(paperSize, _profile);
  }

  List<int> getLogo(Uint8List imageBytes, {int width = 200}) {
    final img.Image? image = img.decodeImage(imageBytes);
    if (image != null) {
      final resized = img.copyResize(image, width: width);
      return _generator.imageRaster(resized);
    }
    return [];
  }

  /// Dynamic Header: Change alignment or size per call
  List<int> getHeader(String title, {String? subtitle, PosAlign align = PosAlign.center, PosTextSize size = PosTextSize.size2}) {
    List<int> bytes = [];
    bytes += _generator.text(
      title,
      styles: PosStyles(align: align, height: size, width: size, bold: true),
    );
    if (subtitle != null) {
      bytes += _generator.text(subtitle, styles: PosStyles(align: align));
    }
    bytes += _generator.hr();
    return bytes;
  }

  List<int> getDivider(String char, int? length) {
    return _generator.hr(ch: char, len: length);
  }

  List<int> getSpace(int line) {
    return _generator.feed(line);
  }

  /// Dynamic Row: Pass custom widths and styles for each column
  List<int> getRow({
    required String label,
    required String value,
    int labelWidth = 8,
    int valueWidth = 4,
    PosStyles labelStyle = const PosStyles(align: PosAlign.left),
    PosStyles valueStyle = const PosStyles(align: PosAlign.right),
  }) {
    // Ensure widths always equal 12 for ESC/POS grids
    assert(labelWidth + valueWidth == 12, "Total width must be 12");

    return _generator.row([PosColumn(text: label, width: labelWidth, styles: labelStyle), PosColumn(text: value, width: valueWidth, styles: valueStyle)]);
  }

  /// Dynamic Text: For anything that isn't a header or row
  List<int> addText(String text, {PosStyles style = const PosStyles()}) {
    return _generator.text(text, styles: style);
  }

  List<int> getFooter() {
    List<int> bytes = [];
    bytes += _generator.feed(1);
    bytes += _generator.cut();
    return bytes;
  }

  /// 5. Helper for Three-Column Rows (e.g., "Qty   Item Name    Price")
  List<int> getTripleRow({
    required String col1,
    required String col2,
    required String col3,
    int width1 = 2,
    int width2 = 7,
    int width3 = 3,
    PosStyles style1 = const PosStyles(align: PosAlign.left),
    PosStyles style2 = const PosStyles(align: PosAlign.left),
    PosStyles style3 = const PosStyles(align: PosAlign.right),
  }) {
    // Safety check for the 12-column grid
    assert(width1 + width2 + width3 == 12, "Total width must equal 12");

    return _generator.row([
      PosColumn(text: col1, width: width1, styles: style1),
      PosColumn(text: col2, width: width2, styles: style2),
      PosColumn(text: col3, width: width3, styles: style3),
    ]);
  }
}
