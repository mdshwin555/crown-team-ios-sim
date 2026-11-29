import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';

/// Scans a subscription card's QR and returns the code to the caller.
class QrScanScreen extends StatelessWidget {
  const QrScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The scanner reports the same code several times in a row; pop once.
    var handled = false;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('مسح كود الاشتراك'),
        foregroundColor: Colors.white,
        backgroundColor: Colors.black,
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            onDetect: (capture) {
              final value = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstWhere(
                    (v) => v.trim().isNotEmpty,
                    orElse: () => '',
                  );
              if (handled || value.isEmpty || !context.canPop()) return;
              handled = true;
              context.pop(value.trim());
            },
          ),
          Container(
            width: 250.r,
            height: 250.r,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primarySoft, width: 3),
              borderRadius: BorderRadius.circular(22.r),
            ),
          ),
          Positioned(
            bottom: 60.h,
            child: Text(
              'وجّه الكاميرا نحو رمز الـQR على البطاقة',
              style: TextStyle(color: Colors.white, fontSize: 15.sp, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
