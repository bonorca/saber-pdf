import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';
import 'package:saber/components/canvas/canvas_preview.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/components/theming/saber_theme.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:saber/i18n/strings.g.dart';

class EditorPageManager extends StatefulWidget {
  const new({
    super.key,
    required this.coreInfo,
    required this.currentPageIndex,
    required this.redrawAndSave,
    required this.insertPageAfter,
    required this.duplicatePage,
    required this.clearPage,
    required this.deletePage,
    required this.transformationController,
  });

  final EditorCoreInfo coreInfo;
  final int? currentPageIndex;
  final VoidCallback redrawAndSave;

  final void Function(int) insertPageAfter;
  final void Function(int) duplicatePage;
  final void Function(int) clearPage;
  final void Function(int) deletePage;

  final TransformationController transformationController;

  static const _previewMaxHeight = 250.0;
  static double _previewMaxWidth(bool cupertino) => cupertino ? 100 : 150;

  /// How much a page is scaled down for its preview.
  static double previewScale(Size pageSize, {required bool cupertino}) => min(
    _previewMaxWidth(cupertino) / pageSize.width,
    _previewMaxHeight / pageSize.height,
  );

  /// The height of one list item, matching the layout in [build]:
  /// padding, the preview row (at least as tall as the drag handle),
  /// then a row of [IconButton]s.
  static double itemHeight(Size pageSize, {required bool cupertino}) {
    final previewHeight =
        pageSize.height * previewScale(pageSize, cupertino: cupertino);
    return 8 + max(previewHeight, 40) + kMinInteractiveDimension + 8;
  }

  /// Scroll offset at which the item for [pageIndex] starts.
  static double scrollOffsetOf(
    int pageIndex,
    List<Size> pageSizes, {
    required bool cupertino,
  }) => pageSizes
      .take(pageIndex)
      .fold(0.0, (sum, size) => sum + itemHeight(size, cupertino: cupertino));

  @override
  State<EditorPageManager> createState() => _EditorPageManagerState();
}

class _EditorPageManagerState extends State<EditorPageManager> {
  void scrollToPage(int pageIndex) => CanvasGestureDetector.scrollToPage(
    pageIndex: pageIndex,
    pages: widget.coreInfo.pages,
    screenWidth: MediaQuery.sizeOf(context).width,
    transformationController: widget.transformationController,
  );

  ScrollController? _scrollController;

  @override
  void dispose() {
    _scrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final cupertino = platform.isCupertino;
    final mediaQuery = MediaQuery.of(context);
    _scrollController ??= ScrollController(
      initialScrollOffset: EditorPageManager.scrollOffsetOf(
        widget.currentPageIndex ?? 0,
        [for (final page in widget.coreInfo.pages) page.size],
        cupertino: cupertino,
      ),
    );
    return SizedBox(
      width: cupertino ? null : 300,
      height: cupertino ? 600 : null,
      child: ReorderableListView.builder(
        scrollController: _scrollController,
        buildDefaultDragHandles: false,
        // Known heights let the list jump straight to the current page
        // instead of building every preview before it (which ran out of memory).
        itemExtentBuilder: (index, _) => index < widget.coreInfo.pages.length
            ? EditorPageManager.itemHeight(
                widget.coreInfo.pages[index].size,
                cupertino: cupertino,
              )
            : null,
        itemCount: widget.coreInfo.pages.length,
        itemBuilder: (context, pageIndex) {
          final isEmptyLastPage =
              pageIndex == widget.coreInfo.pages.length - 1 &&
              widget.coreInfo.pages[pageIndex].isEmpty;
          final scale = EditorPageManager.previewScale(
            widget.coreInfo.pages[pageIndex].size,
            cupertino: cupertino,
          );
          return InkWell(
            key: ValueKey(pageIndex),
            onTap: () => scrollToPage(pageIndex),
            child: Padding(
              padding: const .all(8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: .spaceAround,
                    children: [
                      Text(
                        '${pageIndex + 1} / ${widget.coreInfo.pages.length}',
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: EditorPageManager._previewMaxWidth(
                            cupertino,
                          ),
                          maxHeight: EditorPageManager._previewMaxHeight,
                        ),
                        child: FittedBox(
                          // The preview is laid out at full page size, so
                          // lower the pixel ratio to render pdfs at the
                          // size they're shown instead of full resolution.
                          child: MediaQuery(
                            data: mediaQuery.copyWith(
                              devicePixelRatio:
                                  mediaQuery.devicePixelRatio * scale,
                            ),
                            child: CanvasPreview(
                              pageIndex: pageIndex,
                              height: null,
                              coreInfo: widget.coreInfo,
                              // Full quality pencil strokes need a GPU pass
                              // each, which ran out of memory on long notes.
                              currentScale: scale,
                            ),
                          ),
                        ),
                      ),
                      MouseRegion(
                        cursor: SystemMouseCursors.resizeUpDown,
                        child: ReorderableDragStartListener(
                          index: pageIndex,
                          child: const Padding(
                            padding: .all(8),
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: .center,
                    children: [
                      IconButton(
                        tooltip: t.editor.menu.insertPage,
                        icon: const AdaptiveIcon(
                          icon: Icons.insert_page_break,
                          cupertinoIcon: CupertinoIcons.add,
                        ),
                        onPressed: () => setState(() {
                          widget.insertPageAfter(pageIndex);
                          scrollToPage(pageIndex + 1);
                        }),
                      ),
                      IconButton(
                        tooltip: t.editor.menu.duplicatePage,
                        icon: const AdaptiveIcon(
                          icon: Icons.content_copy,
                          cupertinoIcon: CupertinoIcons.doc_on_clipboard,
                        ),
                        onPressed: () => setState(() {
                          widget.duplicatePage(pageIndex);
                          scrollToPage(pageIndex + 1);
                        }),
                      ),
                      IconButton(
                        tooltip: t.editor.menu.clearPage(
                          page: pageIndex + 1,
                          totalPages: widget.coreInfo.pages.length,
                        ),
                        icon: const Icon(Icons.cleaning_services),
                        onPressed: isEmptyLastPage
                            ? null
                            : () => setState(() {
                                widget.clearPage(pageIndex);
                                scrollToPage(pageIndex);
                              }),
                      ),
                      IconButton(
                        tooltip: t.editor.menu.deletePage,
                        icon: const AdaptiveIcon(
                          icon: Icons.delete,
                          cupertinoIcon: CupertinoIcons.delete,
                        ),
                        onPressed: isEmptyLastPage
                            ? null
                            : () => setState(() {
                                widget.deletePage(pageIndex);
                                scrollToPage(pageIndex);
                              }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
        onReorderItem: (oldIndex, newIndex) {
          if (oldIndex == newIndex) return;
          widget.coreInfo.pages.insert(
            newIndex,
            widget.coreInfo.pages.removeAt(oldIndex),
          );

          // reassign pageIndex of pages' strokes and images
          for (int i = 0; i < widget.coreInfo.pages.length; i++) {
            final page = widget.coreInfo.pages[i];
            page.updatePageIndex(i);
          }

          widget.redrawAndSave();
        },
      ),
    );
  }
}
