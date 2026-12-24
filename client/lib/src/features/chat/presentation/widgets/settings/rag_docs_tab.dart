// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jun_client/src/core/theme/theme.dart';
import 'package:jun_client/src/features/chat/presentation/config_state.dart';
import 'package:jun_client/src/features/chat/presentation/rag_bloc.dart';
import 'package:jun_client/src/features/chat/presentation/rag_event.dart';
import 'package:jun_client/src/features/chat/presentation/rag_state.dart';

class RagDocsTab extends StatefulWidget {
  final ConfigState state;
  const RagDocsTab({super.key, required this.state});

  @override
  State<RagDocsTab> createState() => _RagDocsTabState();
}

class _RagDocsTabState extends State<RagDocsTab> {
  @override
  void initState() {
    super.initState();
    context.read<RAGBloc>().add(const LoadDocumentsEvent());
  }

  Future<void> _pickAndIndexDocuments() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md', 'json', 'csv'],
      );

      if (files.isNotEmpty) {
        for (final file in files) {
          final path = file.path;
          final name = file.name;
          if (path != null) {
            final fileObj = File(path);
            final content = await fileObj.readAsString();

            if (mounted) {
              context.read<RAGBloc>().add(
                IndexDocumentEvent(name: name, content: content),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error reading file: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RAGBloc, RAGState>(
      listener: (context, state) {
        if (state is RAGSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: JunTheme.primary,
            ),
          );
        } else if (state is RAGFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.error.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Context Ingestion (RAG)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: JunTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload local documents to expand the model\'s contextual workspace memory.',
              style: TextStyle(fontSize: 11, color: JunTheme.textMedium),
            ),
            const SizedBox(height: 16),

            if (state is RAGLoading)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: JunTheme.primaryLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: JunTheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: JunTheme.primary,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Indexing document chunks...',
                        style: TextStyle(
                          fontSize: 12,
                          color: JunTheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            InkWell(
              onTap: () => _pickAndIndexDocuments(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: JunTheme.bgCanvas,
                  border: Border.all(color: JunTheme.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      color: JunTheme.primary,
                      size: 28,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Index Documents',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Supports .txt, .md, .json, .csv',
                      style: TextStyle(fontSize: 10, color: JunTheme.textLight),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                const Text(
                  'Indexed Documents',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: JunTheme.textDark,
                  ),
                ),
                if (state.documents.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: JunTheme.primaryLight.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${state.documents.length}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: JunTheme.primary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (state.documents.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      context.read<RAGBloc>().add(const ClearDocumentsEvent());
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Clear All',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            if (state.documents.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  border: Border.all(color: JunTheme.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'No documents indexed yet',
                    style: TextStyle(fontSize: 12, color: JunTheme.textLight),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.documents.length,
                itemBuilder: (context, idx) {
                  final doc = state.documents[idx];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: JunTheme.border),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            color: JunTheme.textMedium,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.name,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: JunTheme.textDark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (doc.chunkCount > 0) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${doc.chunkCount} ${doc.chunkCount == 1 ? 'chunk' : 'chunks'}${doc.createdAt.isNotEmpty ? ' • ${doc.createdAt}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: JunTheme.textLight,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: JunTheme.textMedium,
                            ),
                            tooltip: 'Delete document',
                            splashRadius: 16,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                            onPressed: () {
                              context.read<RAGBloc>().add(
                                DeleteDocumentEvent(name: doc.name),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
