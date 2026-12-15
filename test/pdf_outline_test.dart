import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:saber/components/canvas/pdf_links.dart';
import 'package:saber/components/toolbar/pdf_outline_dialog.dart';
import 'package:saber/data/editor/page.dart';

PdfOutlineNode node(
  String title,
  int? pageNumber, [
  List<PdfOutlineNode> children = const [],
]) => PdfOutlineNode(
  title: title,
  dest: pageNumber == null
      ? null
      : PdfDest(pageNumber, PdfDestCommand.unknown, null),
  children: children,
);

void main() {
  test('pdfRectInNotePage centres the pdf with a margin on each side', () {
    const a4 = Size(595, 842);
    final notePage = EditorPage.normalizePageSize(
      a4.width * pdfPageWidthFactor,
      a4.height,
    );
    final rect = pdfRectInNotePage(a4, notePage);

    expect(rect.height, moreOrLessEquals(notePage.height));
    expect(rect.width / rect.height, moreOrLessEquals(a4.width / a4.height));
    expect(rect.left, moreOrLessEquals(rect.width * 0.25));
    expect(notePage.width - rect.right, moreOrLessEquals(rect.width * 0.25));
  });

  test('isOpenableLinkUrl only allows harmless schemes', () {
    expect(isOpenableLinkUrl(Uri.parse('https://example.com')), isTrue);
    expect(isOpenableLinkUrl(Uri.parse('HTTP://example.com')), isTrue);
    expect(isOpenableLinkUrl(Uri.parse('mailto:a@b.c')), isTrue);
    expect(isOpenableLinkUrl(Uri.parse('file:///C:/Windows')), isFalse);
    expect(isOpenableLinkUrl(Uri.parse('javascript:alert(1)')), isFalse);
    expect(isOpenableLinkUrl(Uri.parse('intent://x#Intent;end')), isFalse);
  });

  test('flattenPdfOutline maps pdf pages to note pages with depth', () {
    final outline = [
      node('Chapter 1', 1, [node('1.1', 2), node('1.2 (deleted page)', 3)]),
      node('No destination', null, [node('2.1', 4)]),
    ];
    // Note starts with one blank page; pdf page 3 was deleted.
    int? toNotePage(int pdfPageNumber) =>
        pdfPageNumber == 3 ? null : pdfPageNumber;

    expect(flattenPdfOutline(outline, toNotePage), [
      (title: 'Chapter 1', depth: 0, notePageIndex: 1),
      (title: '1.1', depth: 1, notePageIndex: 2),
      (title: '2.1', depth: 1, notePageIndex: 4),
    ]);
  });
}
