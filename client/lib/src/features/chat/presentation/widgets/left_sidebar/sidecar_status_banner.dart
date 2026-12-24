// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_bloc.dart';
import 'package:jun_client/src/core/sidecar/sidecar_event.dart';
import 'package:jun_client/src/core/sidecar/sidecar_state.dart';
import 'package:jun_client/src/core/theme/theme.dart';

/// Renders the local Go sidecar daemon health badge and connection state.
class SidecarStatusBanner extends StatelessWidget {
  final bool isCollapsed;

  const SidecarStatusBanner({super.key, required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SidecarBloc, SidecarState>(
      builder: (context, sidecarState) {
        Color dotColor = Colors.grey;
        String label = 'Sidecar: Offline';
        bool isActionable = false;

        if (sidecarState is SidecarConnected) {
          dotColor = Colors.green;
          label = 'Sidecar: 127.0.0.1:${sidecarState.port}';
        } else if (sidecarState is SidecarStarting ||
            sidecarState is SidecarChecking) {
          dotColor = Colors.amber;
          label = 'Sidecar: Starting...';
        } else if (sidecarState is SidecarDisconnected ||
            sidecarState is SidecarError) {
          dotColor = Colors.red;
          label = 'Sidecar: Offline';
          isActionable = true;
        }

        if (isCollapsed) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
              child: Tooltip(
                message: isActionable ? '$label (Click to retry)' : label,
                child: InkWell(
                  onTap: isActionable
                      ? () {
                          context.read<SidecarBloc>().add(
                            const StartSidecarEvent(),
                          );
                        }
                      : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: JunTheme.bgCanvas,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: JunTheme.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: JunTheme.textMedium,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isActionable)
                  InkWell(
                    onTap: () {
                      context.read<SidecarBloc>().add(
                        const StartSidecarEvent(),
                      );
                    },
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
