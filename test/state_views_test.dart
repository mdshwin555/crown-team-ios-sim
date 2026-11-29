import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:med_team2/core/widgets/state_views.dart';

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(home: Scaffold(body: child)),
    );

/// Home shows its guest, error and empty states inside SliverFillRemaining,
/// which measures its child's height. The scrolling MessageView uses a
/// LayoutBuilder that cannot be measured, and threw on the phone (debug build).
void main() {
  testWidgets('non-scrolling MessageView lays out inside SliverFillRemaining', (tester) async {
    await tester.pumpWidget(_host(
      CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 200)),
          SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Iconsax.book,
              title: 'لا توجد مواد متاحة حالياً',
              actionLabel: 'إعادة المحاولة',
              onAction: () {},
              scrollable: false,
            ),
          ),
        ],
      ),
    ));

    expect(tester.takeException(), isNull);
    expect(find.text('لا توجد مواد متاحة حالياً'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('the default MessageView still fills and scrolls as a page body', (tester) async {
    await tester.pumpWidget(_host(const MessageView(icon: Iconsax.book, title: 'فارغ')));

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
