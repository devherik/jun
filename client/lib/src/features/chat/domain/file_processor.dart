// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'attachment_file.dart';

/// Contract interface for inspecting and converting files into text or semantic JSON.
abstract class AttachmentFileProcessor {
  /// Reads and processes a file located on the local disk.
  Future<AttachedFile> processFile(String filePath, {bool addToRag = true});

  /// Processes raw file bytes given a filename.
  Future<AttachedFile> processBytes(
    String fileName,
    List<int> bytes, {
    String? filePath,
    bool addToRag = true,
  });
}
