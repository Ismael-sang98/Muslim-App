import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/external_links.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_update/application/app_update.dart';
import 'widgets/about_rows.dart';

/// About page (docs/05 §3 `About`): values right-aligned, localized footer
/// (DEF-08).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String appName = 'Muslim';
  static const String source = 'Diyanet İşleri Başkanlığı';
  static const String author = 'Ismael Sanogo';
  static const String platform = 'Android';
  static const String repositoryUrl =
      'https://github.com/Ismael-sang98/Muslim-App';
  static const String contactUrl = 'mailto:ismaelsang98@gmail.com';
  static const String copyright = '© 2026 $author';

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Column(
            children: [
              AppTopBar.page(title: l10n.about),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  children: [
                    const _Identity(),
                    const SizedBox(height: AppSpacing.space24),
                    GlassCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        children: [
                          AboutInfoRow(
                            icon: Icons.dataset_outlined,
                            label: l10n.dataSource,
                            value: source,
                          ),
                          AboutInfoRow(
                            icon: Icons.person_outline_rounded,
                            label: l10n.developer,
                            value: author,
                          ),
                          AboutInfoRow(
                            icon: Icons.smartphone_rounded,
                            label: l10n.aboutPlatform,
                            value: platform,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space16),
                    GlassCard(
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      child: Column(
                        children: [
                          AboutLinkRow(
                            icon: Icons.code_rounded,
                            label: 'GitHub',
                            onTap: () => unawaited(openExternal(repositoryUrl)),
                          ),
                          AboutLinkRow(
                            icon: Icons.email_outlined,
                            label: l10n.contact,
                            onTap: () => unawaited(openExternal(contactUrl)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space32),
                    Text(
                      '$copyright\n${l10n.aboutRights}',
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: AppPalette.of(context).textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Identity extends ConsumerWidget {
  const _Identity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final version = ref.watch(installedVersionProvider).value;
    return Column(
      children: [
        ExcludeSemantics(
          child: Image.asset(
            'assets/Logo.png',
            height: AppArtwork.cityLogo / 2,
            // The artwork is white; tint it so it reads on the light theme.
            color: palette.textPrimary,
            colorBlendMode: BlendMode.srcIn,
          ),
        ),
        const SizedBox(height: AppSpacing.space12),
        Text(
          AboutScreen.appName,
          style: AppTypography.titleLarge.copyWith(color: palette.textPrimary),
        ),
        if (version != null)
          Text(
            'v$version',
            style: AppTypography.bodySmall.copyWith(
              color: palette.textSecondary,
            ),
          ),
      ],
    );
  }
}
