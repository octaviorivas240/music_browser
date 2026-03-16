import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/download_task_model.dart';
import '../providers/download_provider.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key});

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitUrl(DownloadProvider dl) {
    final url = _controller.text.trim();
    if (url.isEmpty) return;
    dl.addDownload(url);
    _controller.clear();
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Descargar Música'),
        actions: [
          if (dl.completed.isNotEmpty)
            TextButton(
              onPressed: dl.clearCompleted,
              child: const Text('Limpiar'),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Binary install banner ────────────────────────────────
          if (dl.isInstallingBinary) ...[
            Container(
              padding: const EdgeInsets.all(16),
              color: theme.colorScheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.download_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                          'Instalando motor de descarga... '
                          '${(dl.binaryInstallProgress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: dl.binaryInstallProgress),
                ],
              ),
            ),
          ],

          // ── URL input ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pega un enlace de Spotify, YouTube, SoundCloud\no Bandcamp',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.white54),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: InputDecoration(
                          hintText: 'https://open.spotify.com/track/...',
                          prefixIcon: const Icon(Icons.link),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: theme.colorScheme.surface
                              .withValues(alpha: 0.5),
                          suffixIcon: _controller.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _controller.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submitUrl(dl),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => _submitUrl(dl),
                      icon: const Icon(Icons.download),
                      label: const Text('Descargar'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),

                // Supported sources chips
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    _SourceChip(label: '🎵 Spotify', color: const Color(0xFF1DB954)),
                    _SourceChip(label: '▶ YouTube', color: Colors.red),
                    _SourceChip(label: '☁ SoundCloud', color: Colors.deepOrange),
                    _SourceChip(label: '🎸 Bandcamp', color: Colors.teal),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 0),

          // ── Download queue ───────────────────────────────────────
          Expanded(
            child: dl.tasks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.download_for_offline_outlined,
                            size: 72,
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.3)),
                        const SizedBox(height: 16),
                        Text('Sin descargas aún',
                            style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white38)),
                        const SizedBox(height: 6),
                        Text(
                          'Pega un enlace de Spotify o YouTube\npara comenzar',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: Colors.white30),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: dl.tasks.length,
                    separatorBuilder: (_, __) => const Divider(height: 0),
                    itemBuilder: (context, i) =>
                        _DownloadTaskTile(task: dl.tasks[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  final String label;
  final Color color;
  const _SourceChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _DownloadTaskTile extends StatelessWidget {
  final DownloadTaskModel task;
  const _DownloadTaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color statusColor;
    Widget statusIcon;

    switch (task.status) {
      case DownloadStatus.pending:
      case DownloadStatus.fetchingMeta:
        statusColor = Colors.white54;
        statusIcon = const SizedBox(
          width: 20, height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case DownloadStatus.downloading:
        statusColor = theme.colorScheme.primary;
        statusIcon = SizedBox(
          width: 20, height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2, value: task.progress,
            color: theme.colorScheme.primary,
          ),
        );
      case DownloadStatus.completed:
        statusColor = Colors.greenAccent;
        statusIcon = const Icon(Icons.check_circle, color: Colors.greenAccent, size: 22);
      case DownloadStatus.error:
        statusColor = Colors.redAccent;
        statusIcon = const Icon(Icons.error_outline, color: Colors.redAccent, size: 22);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: task.localCoverPath != null && File(task.localCoverPath!).existsSync()
              ? Image.file(
                  File(task.localCoverPath!),
                  width: 52, height: 52, fit: BoxFit.cover,
                )
              : task.coverUrl != null
                  ? CachedNetworkImage(
                      imageUrl: task.coverUrl!,
                      width: 52, height: 52, fit: BoxFit.cover,
                      placeholder: (_, __) => _CoverPlaceholder(color: theme.colorScheme.primary),
                      errorWidget: (_, __, ___) => _CoverPlaceholder(color: theme.colorScheme.primary),
                    )
                  : _CoverPlaceholder(color: theme.colorScheme.primary),
        ),
        title: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.artist.isNotEmpty)
              Text(task.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 6),
            if (task.status == DownloadStatus.downloading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: task.progress,
                  minHeight: 4,
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                  color: statusColor,
                ),
              ),
            ] else if (task.status == DownloadStatus.error && task.errorMessage != null)
              Text(task.errorMessage!,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            statusIcon,
            const SizedBox(height: 4),
            Text(task.statusLabel,
                style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  final Color color;
  const _CoverPlaceholder({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48, height: 48,
      color: color.withValues(alpha: 0.2),
      child: Icon(Icons.music_note, color: color.withValues(alpha: 0.6)),
    );
  }
}
