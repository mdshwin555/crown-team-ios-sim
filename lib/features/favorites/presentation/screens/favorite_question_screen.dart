import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../exams/data/exam_models.dart';
import '../../../exams/presentation/widgets/question_view.dart';

/// A saved question, shown with its correct answer. The lamp at the top shows
/// (or hides) its hint, the explanation, in place under the answers.
class FavoriteQuestionScreen extends StatefulWidget {
  const FavoriteQuestionScreen({super.key, required this.question});

  final Question question;

  @override
  State<FavoriteQuestionScreen> createState() => _FavoriteQuestionScreenState();
}

class _FavoriteQuestionScreenState extends State<FavoriteQuestionScreen> {
  bool _showHint = false;

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    // Reveal the correct choice: show it as answered with the right choice.
    final revealed = question.correctChoice == null
        ? question
        : question.copyWith(selectedChoiceId: question.selectedChoiceId ?? question.correctChoice!.id);
    final hint = question.explanation?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(
        // The exam it came from names the page.
        title: Text((question.examTitle ?? '').trim().isEmpty ? 'سؤال من المفضلة' : question.examTitle!.trim()),
        actions: [
          // Only when the question has an explanation to show.
          if (hint.isNotEmpty)
            IconButton(
              tooltip: _showHint ? 'إخفاء التلميح' : 'تلميح',
              isSelected: _showHint,
              icon: const Icon(Iconsax.lamp_on),
              selectedIcon: const Icon(Iconsax.lamp_on5),
              onPressed: () => setState(() => _showHint = !_showHint),
            ),
          SizedBox(width: 4.w),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(20.r),
        children: [
          // The explanation comes only from the lamp, never twice.
          QuestionView(question: revealed, showExplanation: false),
          // The hint, in place under the answers.
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _showHint && hint.isNotEmpty
                ? Padding(padding: EdgeInsets.only(top: 14.h), child: ExplanationNote(text: hint))
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
