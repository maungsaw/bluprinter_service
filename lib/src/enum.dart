enum PrinterPaperSize { mm58, mm72, mm80 }

extension PrinterPaperSizeExt on PrinterPaperSize {
  String get label {
    switch (this) {
      case PrinterPaperSize.mm58:
        return '58 mm';
      case PrinterPaperSize.mm72:
        return '72 mm';
      case PrinterPaperSize.mm80:
        return '80 mm';
    }
  }
}
