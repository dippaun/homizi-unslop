import 'package:flutter/material.dart';
import 'package:homizi/core/l10n/translate.dart';
import 'package:homizi/ui/kit/mix/homizi_styles.dart';
import 'package:homizi/ui/kit/mix/homizi_tokens.dart';
import 'package:mix/mix.dart';

/// A short status card for a list: a failed page, or a list with nothing in
/// it. The card is a Mix style, so the error look is a variant, not a
/// second widget.
class HomiziStateCard extends StatelessWidget {
  const HomiziStateCard({
    required this.title,
    required this.message,
    this.icon = Icons.info_outline,
    this.actionLabel,
    this.onAction,
    this.isError = false,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final style = HomiziStyles.card().applyVariants([
      if (isError) HomiziVariants.error,
    ]);
    return HomiziMixScope.ensure(
      context,
      Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Box(
            style: style,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  color: (isError ? HomiziTokens.error : HomiziTokens.accent)
                      .resolve(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StyledText(
                        homiziText(context, title),
                        style: TextStyler()
                            .fontWeight(.w800)
                            .color(HomiziTokens.ink()),
                      ),
                      const SizedBox(height: 4),
                      StyledText(
                        homiziText(context, message),
                        style: TextStyler().color(HomiziTokens.inkSoft()),
                      ),
                      if (actionLabel != null && onAction != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: onAction,
                          child: Text(homiziText(context, actionLabel!)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
