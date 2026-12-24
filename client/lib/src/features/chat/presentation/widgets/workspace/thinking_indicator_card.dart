// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jun_client/src/core/theme/theme.dart';

/// A calm, peaceful thinking indicator grounded in "The River of Thoughts".
///
/// Replaces robotic spinners and AI sparkles with a serene river emblem and gentle flowing status.
class ThinkingIndicatorCard extends StatelessWidget {
  const ThinkingIndicatorCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          // Natural River Emblem (Forest Pine & Pine Dew)
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: JunTheme.primaryLight,
              border: Border.all(
                color: JunTheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.water_drop_outlined,
                color: JunTheme.primary,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: JunTheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Thoughts are flowing...',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: JunTheme.textMedium,
            ),
          ),
        ],
      ),
    );
  }
}
