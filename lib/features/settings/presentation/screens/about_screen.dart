import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/platform_features.dart';
import '../../../../core/theme/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: ListView(
        padding: EdgeInsets.all(24.r),
        children: [
          Image.asset(AppImages.logoFull, height: 120.h),
          SizedBox(height: 20.h),
          Text(
            PlatformFeatures.freeContentOnly
                ? 'Crown Team لطلاب طب الأسنان: محاضرات مجانية مقروءة داخل التطبيق، ملاحظات وتظليل، أوراق مراجعة بتذكير، ومهام يومية بتنبيهات.'
                : 'Crown Team منصة لطلاب طب الأسنان: محاضرات مقروءة داخل التطبيق، اختبارات بتصحيح فوري وشرح، '
                      'أوراق مراجعة بتذكير، ومهام يومية بتنبيهات.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.sp, height: 1.8),
          ),
          SizedBox(height: 24.h),
          if (!PlatformFeatures.freeContentOnly)
            Card(
              child: ListTile(
                leading: const Icon(Iconsax.send_2, color: AppColors.primary),
                title: Text(
                  'تيليغرام',
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
                ),
                subtitle: Text('@${AppConfig.telegramHandle}', textDirection: TextDirection.ltr),
                onTap: () => launchUrl(
                  Uri.parse('https://t.me/${AppConfig.telegramHandle}'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
