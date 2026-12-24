// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/attachment_file.dart';
import '../domain/attachment_guardrail.dart';
import '../domain/compose_message.dart';
import '../domain/file_processor.dart';

/// A file as the platform picker returned it: a path on disk, or the bytes when there is none.
@immutable
class PickedAttachment {
  final String name;
  final String? path;
  final List<int>? bytes;

  const PickedAttachment({required this.name, this.path, this.bytes});
}

/// Attachments pending in the composer.
@immutable
class AttachmentState {
  final List<AttachedFile> attachments;
  final bool isProcessing;

  /// One `file: reason` line per file rejected in the latest batch.
  final List<String> rejections;

  const AttachmentState({
    this.attachments = const [],
    this.isProcessing = false,
    this.rejections = const [],
  });

  AttachmentState copyWith({
    List<AttachedFile>? attachments,
    bool? isProcessing,
    List<String>? rejections,
  }) {
    return AttachmentState(
      attachments: attachments ?? this.attachments,
      isProcessing: isProcessing ?? this.isProcessing,
      rejections: rejections ?? this.rejections,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttachmentState &&
        listEquals(other.attachments, attachments) &&
        other.isProcessing == isProcessing &&
        listEquals(other.rejections, rejections);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(attachments),
    isProcessing,
    Object.hashAll(rejections),
  );
}

/// Owns the composer's pending attachments: processing picked files through the injected
/// [AttachmentFileProcessor], guardrail rejections, RAG toggles, and composing the message.
class AttachmentCubit extends Cubit<AttachmentState> {
  final AttachmentFileProcessor _fileProcessor;
  final ComposeMessageWithAttachments _compose;

  AttachmentCubit({
    required this._fileProcessor,
    this._compose = const ComposeMessageWithAttachments(),
  }) : super(const AttachmentState());

  /// Processes [files] and adds the accepted ones; a file already attached (same name and path)
  /// is replaced. Rejected files are reported in [AttachmentState.rejections].
  Future<void> addFiles(List<PickedAttachment> files) async {
    emit(state.copyWith(isProcessing: true, rejections: const []));

    final accepted = <AttachedFile>[];
    final rejections = <String>[];
    for (final file in files) {
      try {
        accepted.add(await _process(file));
      } on AttachmentGuardrailException catch (e) {
        rejections.add('${file.name}: ${e.reason}');
      } on _UnreadableFile {
        rejections.add('${file.name}: Unable to read file bytes or path');
      } catch (e) {
        rejections.add('${file.name}: $e');
      }
    }

    // The cubit may have been closed while files were processing (the composer went away).
    if (isClosed) return;

    // Merge into the current state, not a snapshot: toggles made meanwhile are kept.
    final merged = [...state.attachments];
    for (final file in accepted) {
      merged.removeWhere(
        (existing) =>
            existing.fileName == file.fileName &&
            existing.originalPath == file.originalPath,
      );
      merged.add(file);
    }
    emit(
      AttachmentState(
        attachments: List.unmodifiable(merged),
        rejections: List.unmodifiable(rejections),
      ),
    );
  }

  Future<AttachedFile> _process(PickedAttachment file) {
    final path = file.path;
    if (path != null) return _fileProcessor.processFile(path);
    final bytes = file.bytes;
    if (bytes != null) return _fileProcessor.processBytes(file.name, bytes);
    throw const _UnreadableFile();
  }

  void toggleRag(AttachedFile file, bool addToRag) {
    final index = state.attachments.indexOf(file);
    if (index == -1) return;
    final updated = [...state.attachments];
    updated[index] = file.copyWith(addToRag: addToRag);
    emit(state.copyWith(attachments: List.unmodifiable(updated)));
  }

  void remove(AttachedFile file) {
    emit(
      state.copyWith(
        attachments: List.unmodifiable(
          state.attachments.where((f) => f != file),
        ),
      ),
    );
  }

  void clear() => emit(state.copyWith(attachments: const []));

  /// Composes [text] with the pending attachments and empties the tray. Returns null, changing
  /// nothing, when there is nothing to send.
  ComposedMessage? composeAndClear(String text) {
    final message = _compose(text, state.attachments);
    if (message != null) clear();
    return message;
  }
}

/// A picked file with neither a path nor bytes.
class _UnreadableFile implements Exception {
  const _UnreadableFile();
}
