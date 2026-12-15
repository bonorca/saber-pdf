import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/page.dart';

/// The index of the note page showing page [pdfPageNumber] (1-based)
/// of the same PDF as [source], or null if that page isn't in the note.
int? notePageOfPdfPage(
  List<EditorPage> pages,
  PdfEditorImage source,
  int pdfPageNumber,
) {
  final i = pages.indexWhere(
    (page) => switch (page.backgroundImage) {
      final PdfEditorImage image =>
        image.pdfSource == source.pdfSource &&
            image.pdfPage == pdfPageNumber - 1,
      _ => false,
    },
  );
  return i < 0 ? null : i;
}

/// The link under [position] (in note page coordinates), if any.
Future<PdfLink?> pdfLinkAt(
  PdfEditorImage image,
  Size notePageSize,
  Offset position,
) async {
  final document = await image.pdfDocument;
  final pdfPage = document.pages[image.pdfPage];
  await pdfPage.ensureLoaded();
  // shortcut: assumes the pdf fills the note page (true for imported pdfs),
  // switch to the image's dstRect if users can resize pdf backgrounds.
  for (final link in await pdfPage.loadLinks()) {
    for (final rect in link.rects) {
      if (rect
          .toRect(page: pdfPage, scaledPageSize: notePageSize)
          .contains(position)) {
        return link;
      }
    }
  }
  return null;
}

/// Links come from untrusted PDFs: only open harmless schemes.
bool isOpenableLinkUrl(Uri url) =>
    const {'http', 'https', 'mailto'}.contains(url.scheme.toLowerCase());
