My Printer Library 🖨️
A robust, reusable Flutter wrapper for thermal Bluetooth printing. This library abstracts the complexity of ESC/POS commands, Bluetooth connection management, and permission handling into a simple, job-based architecture.

🚀 Features
Singleton Service: Global access via PrinterService.instance.

Dynamic Helper: Easy construction of headers, 2-column, and 3-column rows.

Job Queueing: Prevents data collisions using a processing lock.

Auto-reconnect: Remembers the last connected MAC address.

Flexible Layouts: Full control over 12-column grid widths and styles.

📦 Installation
Add this to your project's pubspec.yaml:

YAML
dependencies:
  my_printer_lib:
    path: ../path_to_your_library # Or use git url
🛠️ Implementation Guide
1. Initialization & Scanning

Initialize permissions and start listening for Bluetooth states in your main.dart or home page.

Dart
import 'package:my_printer_lib/my_printer_lib.dart';

void setup() async {
  bool isReady = await PrinterService.instance.initialize();
  if (isReady) {
    // Listen to devices
    PrinterService.instance.devices.addListener(() {
      print("Found ${PrinterService.instance.devices.value.length} devices");
    });
  }
}
2. Building a Print Job

Use the PrinterHelper to design your receipt and add it to a PrintJob.

Dart
Future<void> printInvoice() async {
  // Setup Helper (mm58 or mm80)
  final helper = PrinterHelper(paperSize: PaperSize.mm58);
  await helper.init();

  // Build the Job
  final job = PrintJob();
  
  job.add(helper.getHeader("MAMMA MIA PIZZA", subtitle: "Order #552"));
  job.add(helper.getFeed(1));
  
  // 3-Column Item List (Qty | Item | Price)
  job.add(helper.getTripleRow(col1: "1", col2: "Pepperoni Large", col3: "15.00"));
  job.add(helper.getTripleRow(col1: "2", col2: "Coke Zero", col3: "4.00"));
  
  job.add(helper.getHr("-", null));
  
  // Dynamic Row for Total
  job.add(helper.getRow(
    label: "TOTAL DUE", 
    value: "\$19.00",
    labelStyle: const PosStyles(bold: true)
  ));
  
  job.add(helper.getFooter());

  // Send to Printer
  await PrinterService.instance.sendJob(job);
}
🔧 Helper Methods Reference
Method	Parameters	Description
getHeader	title, subtitle, align, size	Centered bold header with auto-HR.
getRow	label, value, labelWidth, valueWidth	Standard 2-column row (Total = 12).
getTripleRow	col1, col2, col3, widths	Standard 3-column row (Total = 12).
getDivider	char, length	Draws a separator line.
getSpace	lines	Adds vertical empty space.
getFooter	-	Adds spacing and executes paper cut.
⚠️ Requirements & Permissions
Android

Ensure your AndroidManifest.xml includes:

XML
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
iOS

Add these to Info.plist:

NSBluetoothAlwaysUsageDescription

NSBluetoothPeripheralUsageDescription

📝 Troubleshooting
Printer Busy: The PrinterService includes a _isProcessing lock. If a job is sent while another is printing, it will return false.

Column Misalignment: Ensure that width1 + width2 (+ width3) always equals exactly 12.

No Devices Found: Ensure Location Services (GPS) are turned ON; many Android versions require GPS for Bluetooth scanning.