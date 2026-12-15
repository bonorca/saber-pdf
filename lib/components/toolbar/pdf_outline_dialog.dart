import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/components/canvas/pdf_links.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/data/editor/page.dart';
import 'package:saber/i18n/strings.g.dart';

typedef PdfOutlineEntry = ({String title, int depth, int notePageIndex});

/// Flattens [nodes] into a list, keeping only entries whose destination
/// is still a page of the note ([toNotePage] returns null otherwise).
@visibleForTesting
List<PdfOutlineEntry> flattenPdfOutline(
  List<PdfOutlineNode> nodes,
  int? Function(int pdfPageNumber) toNotePage, [
  int depth = 0,
]) => [
  for (final node in nodes) ...[
    if (node.dest != null)
      if (toNotePage(node.dest!.pageNumber) case final notePageIndex?)
        (title: node.title, depth: depth, notePageIndex: notePageIndex),
    ...flattenPdfOutline(node.children, toNotePage, depth + 1),
  ],
];

/// Outline entries of every PDF imported into [pages], in page order.
Future<List<PdfOutlineEntry>> loadPdfOutline(List<EditorPage> pages) async {
  final seenSources = <Object>{};
  final entries = <PdfOutlineEntry>[];
  for (final image
      in pages
          .map((page) => page.backgroundImage)
          .whereType<PdfEditorImage>()) {
    if (!seenSources.add(image.pdfSource)) continue;
    final document = await image.pdfDocument;
    entries.addAll(
      flattenPdfOutline(
        await document.loadOutline(),
        (pdfPageNumber) => notePageOfPdfPage(pages, image, pdfPageNumber),
      ),
    );
  }
  return entries;
}

Future<void> showPdfOutlineDialog(
  BuildContext context, {
  required List<EditorPage> pages,
  required void Function(int notePageIndex) onSelect,
}) => showDialog(
  context: context,
  builder: (context) => AdaptiveAlertDialog(
    title: Text(t.editor.tableOfContents),
    content: SizedBox(
      width: 400,
      height: 500,
      child: FutureBuilder(
        future: loadPdfOutline(pages),
        builder: (context, snapshot) {
          final entries = snapshot.data;
          if (snapshot.hasError)
            return Center(child: Text('${snapshot.error}'));
          if (entries == null) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }
          if (entries.isEmpty) {
            return Center(child: Text(t.editor.noTableOfContents));
          }
          return Material(
            type: MaterialType.transparency,
            child: ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsetsDirectional.only(
                    start: 8 + 16.0 * entry.depth,
                    end: 8,
                  ),
                  title: Text(entry.title),
                  trailing: Text('${entry.notePageIndex + 1}'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelect(entry.notePageIndex);
                  },
                );
              },
            ),
          );
        },
      ),
    ),
    actions: const [],
  ),
);
