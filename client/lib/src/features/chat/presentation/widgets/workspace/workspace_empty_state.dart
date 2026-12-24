// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jun_client/src/core/theme/theme.dart';

import '../left_sidebar/dialogs/new_conversation_dialog.dart';

/// A serene, inviting empty state grounded in "The River of Thoughts" metaphor.
///
/// Welcomes non-technical thinkers with unhurried typography, pebble action buttons,
/// and starter thought cards.
class WorkspaceEmptyState extends StatelessWidget {
  final VoidCallback? onNewConversation;
  final ValueChanged<String>? onSelectPrompt;

  const WorkspaceEmptyState({
    super.key,
    this.onNewConversation,
    this.onSelectPrompt,
  });

  void _handleNewConversation(BuildContext context) {
    if (onNewConversation != null) {
      onNewConversation!();
    } else {
      showNewConversationDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thoughtStarters = const [
      (
        icon: Icons.spa_outlined,
        title: 'Draft a thoughtful reflection',
        subtitle: 'Explore an idea, journal entry, or creative draft quietly.',
      ),
      (
        icon: Icons.explore_outlined,
        title: 'Plan a calm, unhurried journey',
        subtitle:
            'Organize destinations, pacing, and essentials without stress.',
      ),
      (
        icon: Icons.auto_stories_outlined,
        title: 'Distill notes into key takeaways',
        subtitle:
            'Summarize articles or documents with clear, human simplicity.',
      ),
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Natural river emblem (Forest Pine & River Stone)
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: JunTheme.primaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: JunTheme.primary.withValues(alpha: 0.15),
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.water_drop_outlined,
                    color: JunTheme.primary,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Poetic, welcoming headline
              Text(
                'Where shall our thoughts flow today?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: JunTheme.textDark,
                  letterSpacing: -0.02,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),

              // 3. Gentle subtext
              Text(
                'A quiet space to write, reflect, and explore with AI companions.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: JunTheme.textMedium,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

              // 4. Primary River Pebble action button
              InkWell(
                onTap: () => _handleNewConversation(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: JunTheme.riverStone,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: JunTheme.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Begin a Conversation',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '⌘ N',
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // 5. Thought Starter Pebbles
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Text(
                    'GENTLE STARTING POINTS',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: JunTheme.textLight,
                      letterSpacing: 0.05,
                    ),
                  ),
                ),
              ),
              Column(
                children: thoughtStarters.map((starter) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        if (onSelectPrompt != null) {
                          onSelectPrompt!(starter.title);
                        } else {
                          _handleNewConversation(context);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: JunTheme.border),
                          boxShadow: JunTheme.softShadow,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: JunTheme.primaryLight.withValues(
                                  alpha: 0.5,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                starter.icon,
                                size: 18,
                                color: JunTheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    starter.title,
                                    style: GoogleFonts.inter(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: JunTheme.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    starter.subtitle,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: JunTheme.textMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: JunTheme.textLight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
