import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/routing/routes.dart';
import '../../../core/state/resource_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/accent_tile.dart';
import '../../../core/widgets/state_views.dart';
import '../../archive/presentation/widgets/archive_folder.dart';
import '../data/review_sheet.dart';
import 'cubit/reviews_cubit.dart';

/// Review sheets of one subject, due ones first, as slivers inside the
/// subject page's scroll. Needs a [ReviewsCubit] above it.
class SliverReviewSheets extends StatelessWidget {
  const SliverReviewSheets({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReviewsCubit, ResourceState<List<ReviewSheet>>>(
      builder: (context, state) {
        final cubit = context.read<ReviewsCubit>();
        if (!state.hasData) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: state.status == LoadStatus.failure
                ? MessageView.error(message: state.error!, onRetry: cubit.load, scrollable: false)
                : const LoadingView(),
          );
        }
        final sheets = [...state.data!]..sort((a, b) => a.reviewAt.compareTo(b.reviewAt));
        if (sheets.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Iconsax.note_text,
              title: 'لا توجد أوراق مراجعة',
              subtitle: 'أضف ورقة مراجعة من داخل أي محاضرة لتذكيرك بمراجعتها.',
              scrollable: false,
            ),
          );
        }
        return SliverPadding(
          padding: padding,
          sliver: SliverList.builder(
            itemCount: sheets.length,
            itemBuilder: (context, i) => ReviewSheetTile(
              sheet: sheets[i],
              onTap: () async {
                await context.push(Routes.review, extra: sheets[i]);
                await cubit.load();
              },
            ),
          ),
        );
      },
    );
  }
}

class ReviewSheetTile extends StatelessWidget {
  const ReviewSheetTile({super.key, required this.sheet, required this.onTap});

  final ReviewSheet sheet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final due = sheet.isDue;
    return AccentTile(
      icon: due ? Iconsax.timer_1 : Iconsax.note_text,
      // Peach when due, sky otherwise.
      color: ArchiveFolderPalette.of(due ? 3 : 4),
      title: sheet.title,
      subtitle: due ? 'مستحقة للمراجعة الآن' : 'المراجعة في ${Formatters.date(sheet.reviewAt)}',
      subtitleColor: due ? AppColors.warning : null,
      onTap: onTap,
    );
  }
}
