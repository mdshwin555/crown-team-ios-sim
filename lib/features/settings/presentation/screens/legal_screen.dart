import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../legal_texts.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen.privacy({super.key})
      : title = 'سياسة الخصوصية',
        sections = LegalTexts.privacy;

  const LegalScreen.terms({super.key})
      : title = 'الشروط والأحكام',
        sections = LegalTexts.terms;

  final String title;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.builder(
        padding: EdgeInsets.all(20.r),
        itemCount: sections.length,
        itemBuilder: (_, i) => Padding(
          padding: EdgeInsets.only(bottom: 18.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sections[i].$1, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
              SizedBox(height: 6.h),
              Text(sections[i].$2, style: TextStyle(fontSize: 14.sp, height: 1.8)),
            ],
          ),
        ),
      ),
    );
  }
}
