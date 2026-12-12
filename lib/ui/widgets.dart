import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import '../core/settings.dart';

Tokens get tk => Look.I.t;
Look get lk => Look.I;

TextStyle ts({double? size, FontWeight? w, Color? c, bool mono = false, bool tab = false}) => TextStyle(
      fontSize: size ?? lk.fontSize,
      fontWeight: w,
      color: c ?? tk.text,
      fontFamily: mono ? 'JetBrains Mono' : (lk.font == 'Inter' ? 'Inter' : lk.font),
      fontFeatures: tab ? const [FontFeature.tabularFigures()] : null,
      height: 1.25,
    );

enum BtnKind { primary, normal, ghost, dangerGhost, danger }

class Btn extends StatefulWidget {
  const Btn(this.label,
      {super.key, this.onTap, this.icon, this.kind = BtnKind.normal, this.tooltip, this.dense = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final BtnKind kind;
  final String? tooltip;
  final bool dense;

  const Btn.primary(this.label, {super.key, this.onTap, this.icon, this.tooltip, this.dense = false})
      : kind = BtnKind.primary;
  const Btn.ghost(this.label, {super.key, this.onTap, this.icon, this.tooltip, this.dense = false})
      : kind = BtnKind.ghost;

  @override
  State<Btn> createState() => _BtnState();
}

class _BtnState extends State<Btn> {
  bool hover = false;
  bool focus = false;

  @override
  Widget build(BuildContext context) {
    final k = widget.kind;
    final enabled = widget.onTap != null;
    Color fg;
    Color? bg;
    Gradient? grad;
    Border? border;
    switch (k) {
      case BtnKind.primary:
        grad = lk.grad;
        fg = lk.onAcc;
      case BtnKind.normal:
        bg = hover ? tk.raised2 : tk.raised;
        fg = tk.text;
        border = Border.all(color: tk.line);
      case BtnKind.ghost:
        bg = hover ? tk.raised : null;
        fg = tk.sec;
      case BtnKind.dangerGhost:
        bg = hover ? tk.danger.withValues(alpha: 0.1) : null;
        fg = tk.danger;
        border = Border.all(color: tk.danger.withValues(alpha: 0.4));
      case BtnKind.danger:
        bg = tk.danger;
        fg = Colors.white;
    }
    final child = Container(
      height: widget.dense ? lk.hControl - 4 : lk.hControl,
      padding: EdgeInsets.symmetric(horizontal: widget.label.isEmpty ? 6 : 10),
      decoration: BoxDecoration(
        color: bg,
        gradient: grad,
        border: focus ? Border.all(color: lk.outline, width: lk.outlineWidth) : border,
        borderRadius: BorderRadius.circular(lk.rControl),
        boxShadow: lk.buttons == 'glow' && k == BtnKind.primary
            ? [BoxShadow(color: lk.acc.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0, 4))]
            : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (widget.icon != null) Icon(widget.icon, size: 16, color: fg),
        if (widget.icon != null && widget.label.isNotEmpty) const SizedBox(width: 6),
        if (widget.label.isNotEmpty)
          Text(widget.label, style: ts(w: FontWeight.w600, c: fg), overflow: TextOverflow.ellipsis),
      ]),
    );
    Widget w = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (v) => setState(() => focus = v),
        onShowHoverHighlight: (v) => setState(() => hover = v),
        mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(onTap: widget.onTap, child: child),
      ),
    );
    if (widget.tooltip != null) w = Tooltip(message: widget.tooltip!, child: w);
    return w;
  }
}

class IconBtn extends StatelessWidget {
  const IconBtn(this.icon, {super.key, this.onTap, this.tooltip, this.active = false, this.color, this.size = 16, this.box});
  final IconData icon;

  /// The square it sits in (default: the control height).
  final double? box;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool active;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return _Hover(
      builder: (h) => Tooltip(
        message: tooltip ?? '',
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
            child: Container(
              width: box ?? lk.hControl,
              height: box ?? lk.hControl,
              decoration: BoxDecoration(
                color: active ? lk.tint(tk.raised, 0.2) : (h ? tk.raised2 : null),
                borderRadius: BorderRadius.circular(lk.rControl),
              ),
              child: Icon(icon, size: size, color: color ?? (active ? lk.acc : tk.sec)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hover extends StatefulWidget {
  const _Hover({required this.builder});
  final Widget Function(bool hover) builder;
  @override
  State<_Hover> createState() => _HoverState();
}

class _HoverState extends State<_Hover> {
  bool h = false;
  // While the wheel is scrolling, things passing under a still pointer don't
  // light up one after another (as in a web browser); moving the mouse does.
  void _on() {
    if (!h && !SmoothScroll.wheeling) setState(() => h = true);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => _on(),
        onHover: (_) => _on(),
        onExit: (_) {
          if (h) setState(() => h = false);
        },
        child: widget.builder(h),
      );
}

class Hoverable extends StatelessWidget {
  const Hoverable({super.key, required this.builder});
  final Widget Function(bool hover) builder;
  @override
  Widget build(BuildContext context) => _Hover(builder: builder);
}

/// Segmented control: a field-coloured track; the chosen segment is raised2.
class Seg<T> extends StatelessWidget {
  const Seg({super.key, required this.value, required this.items, required this.onChanged});
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: lk.hControl,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: tk.field, borderRadius: BorderRadius.circular(lk.rControl),
          border: Border.all(color: tk.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final it in items)
          GestureDetector(
            onTap: () => onChanged(it.$1),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: it.$1 == value ? tk.raised2 : null,
                  borderRadius: BorderRadius.circular(lk.rControl - 1),
                ),
                child: Text(it.$2,
                    style: ts(w: FontWeight.w600, c: it.$1 == value ? tk.text : tk.sec, size: lk.fontSize - 1)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// A drop-down styled like the other controls.
class Drop<T> extends StatelessWidget {
  const Drop({super.key, required this.value, required this.items, required this.onChanged, this.width});
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final label = items.where((e) => e.$1 == value).map((e) => e.$2).firstOrNull ?? '';
    return PopupMenuButton<T>(
      tooltip: '',
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final it in items)
          PopupMenuItem<T>(
            value: it.$1,
            height: lk.hControl + 4,
            child: Text(it.$2, style: ts(c: it.$1 == value ? lk.acc : tk.text)),
          ),
      ],
      child: Container(
        height: lk.hControl,
        width: width,
        padding: const EdgeInsets.only(left: 10, right: 6),
        decoration: BoxDecoration(color: tk.raised, borderRadius: BorderRadius.circular(lk.rControl),
            border: Border.all(color: tk.line)),
        child: Row(mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max, children: [
          Flexible(child: Text(label, style: ts(), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 4),
          Icon(Icons.expand_more, size: 14, color: tk.sec),
        ]),
      ),
    );
  }
}

/// Text box: a little taller than buttons, with the icon, text and hint on one centred line.
class Field extends StatefulWidget {
  const Field({super.key, this.controller, this.hint, this.onChanged, this.onSubmitted, this.focusNode,
      this.width, this.icon, this.autofocus = false, this.mono = false});
  final TextEditingController? controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final double? width;
  final IconData? icon;
  final bool autofocus;
  final bool mono;

  static double get height => lk.hControl + 6;

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late final FocusNode _own = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _own;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: Container(
        height: Field.height,
        width: widget.width,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: tk.field,
          borderRadius: BorderRadius.circular(lk.rControl),
          border: Border.all(color: focused ? lk.outline : tk.line, width: focused ? lk.outlineWidth : 1),
        ),
        child: Row(children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 16, color: focused ? tk.sec : tk.faint),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: ts(mono: widget.mono),
              cursorColor: lk.acc,
              cursorHeight: lk.fontSize + 3,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration.collapsed(hintText: widget.hint, hintStyle: ts(c: tk.faint, mono: widget.mono)),
            ),
          ),
        ]),
      ),
    );
  }
}

class PanelBox extends StatelessWidget {
  const PanelBox({super.key, required this.child, this.padding = const EdgeInsets.all(10)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: tk.panel, borderRadius: BorderRadius.circular(lk.rPanel),
            border: Border.all(color: tk.line)),
        child: child,
      );
}

/// 24 px round pill, for filters.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.active = false, this.negative = false, this.onTap, this.onClose, this.color});
  final String label;
  final bool active;
  final bool negative;
  final VoidCallback? onTap;
  final VoidCallback? onClose;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? (negative ? tk.danger : lk.acc);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: Container(
          height: 24,
          padding: EdgeInsets.only(left: 10, right: onClose == null ? 10 : 4),
          decoration: BoxDecoration(
            color: active ? Color.lerp(tk.raised, c, 0.2) : tk.raised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? c.withValues(alpha: 0.6) : tk.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (negative) Text('not ', style: ts(size: lk.fontSize - 1, c: tk.danger, w: FontWeight.w600)),
            Text(label, style: ts(size: lk.fontSize - 1, c: active ? tk.text : tk.sec, w: FontWeight.w600)),
            if (onClose != null)
              GestureDetector(onTap: onClose, child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.close, size: 13, color: tk.sec),
              )),
          ]),
        ),
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  const TagChip(this.name, this.color, {super.key, this.onTap, this.onRemove});
  final String name;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 20,
          padding: EdgeInsets.only(left: 8, right: onRemove == null ? 8 : 3),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.7))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(name, style: ts(size: lk.fontSize - 2, c: color, w: FontWeight.w600)),
            if (onRemove != null)
              GestureDetector(onTap: onRemove, child: Icon(Icons.close, size: 12, color: color)),
          ]),
        ),
      );
}

/// Half-star rating, 0.5 to 5. Tapping the current value clears it.
class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.onChanged, this.size = 18});
  final double value;
  final ValueChanged<double>? onChanged;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        SizedBox(
          width: size,
          height: size,
          child: Stack(children: [
            Icon(
              value >= i ? Icons.star_rounded : (value >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
              size: size,
              color: value >= i - 0.5 ? lk.acc : tk.faint,
            ),
            if (onChanged != null)
              Row(children: [
                Expanded(child: _starHit(i - 0.5)),
                Expanded(child: _starHit(i.toDouble())),
              ]),
          ]),
        ),
    ]);
  }

  Widget _starHit(double v) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged!(value == v ? 0 : v),
        ),
      );
}

class Progress extends StatelessWidget {
  const Progress({super.key, required this.value, this.height = 6});
  final double? value; // null = sliding bar
  final double height;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: tk.raised2,
        child: value == null
            ? const _Sliding()
            : FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value!.clamp(0.0, 1.0),
                child: DecoratedBox(decoration: BoxDecoration(gradient: lk.grad)),
              ),
      ),
    );
  }
}

class _Sliding extends StatefulWidget {
  const _Sliding();
  @override
  State<_Sliding> createState() => _SlidingState();
}

class _SlidingState extends State<_Sliding> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, _) => FractionallySizedBox(
          alignment: Alignment(-1.4 + 2.8 * c.value, 0),
          widthFactor: 0.3,
          child: DecoratedBox(decoration: BoxDecoration(gradient: lk.grad)),
        ),
      );
}

// ---------------- dialogs and toasts ----------------

Future<bool> confirm(BuildContext context, String title, String body,
    {String confirmLabel = 'OK', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (c) => AppDialog(
      title: title,
      body: Text(body, style: ts(c: tk.sec)),
      actions: [
        Btn(confirmLabel, kind: danger ? BtnKind.danger : BtnKind.primary, onTap: () => Navigator.pop(c, true)),
        Btn('Cancel', onTap: () => Navigator.pop(c, false)),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> ask(BuildContext context, String title, {String? body, String initial = '', String confirmLabel = 'OK'}) async {
  final ctl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black54,
    builder: (c) => AppDialog(
      title: title,
      focusActions: false,
      body: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (body != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(body, style: ts(c: tk.sec))),
        Field(controller: ctl, autofocus: true, onSubmitted: (v) => Navigator.pop(c, v.trim())),
      ]),
      actions: [
        Btn.primary(confirmLabel, onTap: () => Navigator.pop(c, ctl.text.trim())),
        Btn('Cancel', onTap: () => Navigator.pop(c)),
      ],
    ),
  );
}

/// Every dialog: the first button starts selected, ← → (and Tab) move
/// between buttons, Enter or Space presses the selected one, Esc closes.
class AppDialog extends StatefulWidget {
  const AppDialog({super.key, required this.title, required this.body, required this.actions, this.width = 440,
      this.focusActions = true});
  final String title;
  final Widget body;
  final List<Widget> actions;
  final double width;
  /// False when a text box should have the keyboard instead.
  final bool focusActions;
  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog> {
  final FocusScopeNode _buttons = FocusScopeNode(debugLabel: 'dialog buttons');
  late final FocusHighlightStrategy _was = FocusManager.instance.highlightStrategy;

  @override
  void initState() {
    super.initState();
    // Show which button is selected even if the dialog was opened with the mouse.
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    if (widget.focusActions) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _buttons.requestFocus();
        _buttons.nextFocus();
      });
    }
  }

  @override
  void dispose() {
    FocusManager.instance.highlightStrategy = _was;
    _buttons.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: tk.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(lk.rPanel), side: BorderSide(color: tk.line2)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.width),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title, style: ts(size: lk.fontSize + 2, w: FontWeight.w700)),
            const SizedBox(height: 10),
            Flexible(child: widget.body),
            const SizedBox(height: 16),
            Shortcuts(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.arrowLeft): PreviousFocusIntent(),
                SingleActivator(LogicalKeyboardKey.arrowRight): NextFocusIntent(),
                SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
                SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
              },
              child: FocusScope(
                node: _buttons,
                child: FocusTraversalGroup(
                  policy: OrderedTraversalPolicy(),
                  child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    for (var i = 0; i < widget.actions.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FocusTraversalOrder(order: NumericFocusOrder(i.toDouble()), child: widget.actions[i]),
                      ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

enum ToastKind { ok, error, info }

class Toasts extends ChangeNotifier {
  Toasts._();
  static final Toasts I = Toasts._();
  final List<(String, ToastKind, int)> items = [];
  int _id = 0;
  void show(String msg, [ToastKind kind = ToastKind.ok]) {
    final id = ++_id;
    items.add((msg, kind, id));
    notifyListeners();
    Timer(Duration(seconds: msg.length > 60 ? 7 : 4), () {
      items.removeWhere((e) => e.$3 == id);
      notifyListeners();
    });
  }
}

void toast(String msg, [ToastKind kind = ToastKind.ok]) => Toasts.I.show(msg, kind);

class ToastLayer extends StatelessWidget {
  const ToastLayer({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Toasts.I,
      builder: (_, _) => Positioned(
        right: 16,
        bottom: 52,
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final t in Toasts.I.items)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: tk.panel,
                borderRadius: BorderRadius.circular(lk.rPanel),
                border: Border.all(color: tk.line2),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 16, offset: Offset(0, 6))],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  switch (t.$2) {
                    ToastKind.ok => Icons.check_circle_outline,
                    ToastKind.error => Icons.error_outline,
                    ToastKind.info => Icons.info_outline,
                  },
                  size: 16,
                  color: switch (t.$2) {
                    ToastKind.ok => tk.ok,
                    ToastKind.error => tk.danger,
                    ToastKind.info => lk.acc,
                  },
                ),
                const SizedBox(width: 8),
                Flexible(child: Text(t.$1, style: ts())),
              ]),
            ),
        ]),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 28, color: tk.faint),
          const SizedBox(height: 10),
          Text(text, style: ts(c: tk.sec), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ]),
      );
}

class Banner1 extends StatelessWidget {
  const Banner1({super.key, required this.icon, required this.lead, required this.text, this.action});
  final IconData icon;
  final String lead;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Color.lerp(tk.panel, lk.acc, 0.06),
          borderRadius: BorderRadius.circular(lk.rPanel),
          border: Border.all(color: lk.acc.withValues(alpha: 0.26)),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: lk.acc),
          const SizedBox(width: 8),
          Text(lead, style: ts(w: FontWeight.w600)),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: ts(c: tk.sec), overflow: TextOverflow.ellipsis)),
          if (action != null) action!,
        ]),
      );
}

String dateText(int epochSec) {
  if (epochSec <= 0) return 'date unknown';
  final d = DateTime.fromMillisecondsSinceEpoch(epochSec * 1000);
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

String timeText(int epochSec) {
  final d = DateTime.fromMillisecondsSinceEpoch(epochSec * 1000);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}


/// Draws everything inside at [scale]: text, icons and spacing grow together.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.scale, required this.child});
  final double scale;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if ((scale - 1).abs() < 0.001) return child;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth / scale, h = c.maxHeight / scale;
      final mq = MediaQuery.of(context);
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: w,
          maxWidth: w,
          minHeight: h,
          maxHeight: h,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: MediaQuery(data: mq.copyWith(size: Size(w, h)), child: SizedBox(width: w, height: h, child: child)),
          ),
        ),
      );
    });
  }
}

/// A thin handle to drag a panel or column wider or narrower.
class DragHandle extends StatelessWidget {
  const DragHandle({super.key, required this.onDrag, this.onEnd, this.width = 6, this.line = true});
  final ValueChanged<double> onDrag;
  final VoidCallback? onEnd;
  final double width;
  final bool line;
  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => onDrag(d.delta.dx),
          onHorizontalDragEnd: (_) => onEnd?.call(),
          child: SizedBox(
            width: width,
            child: line ? Center(child: Container(width: 1, color: tk.line)) : null,
          ),
        ),
      );
}

/// One column of a list view.
class Col {
  const Col(this.key, this.label, this.width, {this.min = 40, this.sort, this.right = false});
  final String key;
  final String label;
  final double width;
  final double min;
  final String? sort; // sort key, when clicking the header sorts
  final bool right;
}

/// Columns whose widths can be dragged and are remembered (Settings.widths).
/// Columns keep their widths when the window is wide, so a row's details
/// stay close together instead of spreading across the screen. Header and
/// rows use exactly the same widths and padding, everything is left-aligned,
/// and a thin line separates the columns.
class ColumnSet {
  const ColumnSet(this.table, this.cols);
  final String table;
  final List<Col> cols;

  static const pad = 8.0;

  double w(Col c) => Settings.I.width('$table.${c.key}', c.width).clamp(c.min, 2400);
  double get total => cols.fold<double>(0, (a, c) => a + w(c));

  Widget header({String? sort, bool desc = false, ValueChanged<String>? onSort}) {
    return ListenableBuilder(
      listenable: Settings.I,
      builder: (_, _) => Container(
        height: 32,
        decoration: BoxDecoration(color: tk.panel, border: Border(bottom: BorderSide(color: tk.line))),
        child: Row(children: [
          for (final (i, c) in cols.indexed)
            SizedBox(
              width: w(c),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: c.sort == null || onSort == null ? null : () => onSort(c.sort!),
                    child: MouseRegion(
                      cursor: c.sort == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: pad),
                        decoration: BoxDecoration(border: i == cols.length - 1 ? null : Border(right: BorderSide(color: tk.line))),
                        child: Row(children: [
                          Flexible(
                              child: Text(c.label,
                                  style: ts(size: 12, w: FontWeight.w600, c: c.sort != null && c.sort == sort ? tk.text : tk.sec),
                                  overflow: TextOverflow.ellipsis)),
                          if (c.sort != null && c.sort == sort)
                            Icon(desc ? Icons.arrow_drop_down : Icons.arrow_drop_up, size: 16, color: lk.acc),
                        ]),
                      ),
                    ),
                  ),
                ),
                // A wider grab area centred on the line.
                Positioned(
                  right: -4,
                  top: 0,
                  bottom: 0,
                  width: 8,
                  child: DragHandle(
                    width: 8,
                    line: false,
                    onDrag: (dx) => Settings.I.setWidth('$table.${c.key}', (w(c) + dx).clamp(c.min, 2400)),
                    onEnd: Settings.I.save,
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }

  /// Cells in the same widths as the header. Pass one widget per column.
  Widget row(List<Widget> cells) => Row(children: [
        for (var i = 0; i < cols.length; i++)
          Container(
            width: w(cols[i]),
            height: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: pad),
            decoration: BoxDecoration(
                border: i == cols.length - 1 ? null : Border(right: BorderSide(color: tk.line.withValues(alpha: 0.55)))),
            alignment: Alignment.centerLeft,
            child: cells[i],
          ),
      ]);
}

/// Row background: every other row a shade lighter, plus hover and selection.
Color? rowColor(int i, {bool hover = false, bool selected = false, bool cursor = false}) {
  if (selected) return lk.tint(tk.field, 0.17);
  if (cursor) return lk.tint(tk.field, 0.1);
  if (hover) return tk.raised;
  return i.isOdd ? Color.lerp(tk.field, tk.raised, 0.45) : null;
}


/// Mouse-wheel scrolling like a web browser: each notch moves about 120
/// pixels, glided over a few frames; spinning the wheel quickly piles the
/// notches up so it covers ground fast, and the motion never restarts or
/// stutters between notches. Each step lands on a whole screen pixel, so
/// covers don't shimmer as they move. Touch, trackpads and dragging work as
/// usual. (The same scrolling as Sable.)
class SmoothScroll extends ScrollController {
  SmoothScroll({this.speed = 2.2, this.ctrlZooms = true});

  /// True while a wheel scroll is gliding (and a moment after).
  static bool wheeling = false;
  static Timer? _wheelEnd;
  static void _wheel() {
    wheeling = true;
    _wheelEnd?.cancel();
    _wheelEnd = Timer(const Duration(milliseconds: 350), () => wheeling = false);
  }

  final double speed;

  /// Ctrl+wheel is used for something else (such as cover size).
  final bool ctrlZooms;

  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) =>
      _SmoothPosition(this, physics: physics, context: context, oldPosition: oldPosition, debugLabel: debugLabel);
}

class _SmoothPosition extends ScrollPositionWithSingleContext {
  _SmoothPosition(this.owner, {required super.physics, required super.context, super.oldPosition, super.debugLabel});
  final SmoothScroll owner;
  Ticker? _ticker;
  double _goal = 0;
  Duration _last = Duration.zero;
  bool _gliding = false;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) return;
    if (owner.ctrlZooms && HardwareKeyboard.instance.isControlPressed) return;
    if (!hasContentDimensions) return;
    SmoothScroll._wheel();
    // Turning the other way starts from where it is now.
    if (!_gliding || (delta > 0) != (_goal > pixels)) _goal = pixels;
    _goal = (_goal + delta * owner.speed).clamp(minScrollExtent, maxScrollExtent);
    if ((_goal - pixels).abs() < 0.5) return;
    _ticker ??= context.vsync.createTicker(_tick);
    if (!_ticker!.isActive) {
      _last = Duration.zero;
      _gliding = true;
      _ticker!.start();
    }
  }

  void _tick(Duration now) {
    // Something else took over (a drag, the scrollbar, a jump).
    if (!_gliding || activity is! IdleScrollActivity || !hasContentDimensions) return _stop();
    final dt = _last == Duration.zero ? 16.0 : (now - _last).inMicroseconds / 1000.0;
    _last = now;
    final goal = _snap(_goal.clamp(minScrollExtent, maxScrollExtent));
    final left = goal - pixels;
    if (left.abs() < 0.75) {
      jumpTo(goal);
      return _stop();
    }
    // Eases toward the goal: about 90% of the way in 150 ms.
    final f = 1 - math.exp(-dt.clamp(1, 50) / 65);
    SmoothScroll._wheel();
    var next = _snap(pixels + left * f);
    if (next == pixels) next = _snap(pixels + left.sign / _dpr);
    jumpTo(next);
  }

  double get _dpr => WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
  double _snap(double v) => (v * _dpr).roundToDouble() / _dpr;

  void _stop() {
    _gliding = false;
    _ticker?.stop();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }
}

/// Gives a scrollable its own [SmoothScroll] (kept across rebuilds).
class Smooth extends StatefulWidget {
  const Smooth({super.key, required this.builder, this.speed = 2.2});
  final Widget Function(ScrollController controller) builder;
  final double speed;
  @override
  State<Smooth> createState() => _SmoothState();
}

class _SmoothState extends State<Smooth> {
  late final SmoothScroll c = SmoothScroll(speed: widget.speed);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(c);
}


/// Shiori's logo: a light bookmark on a crimson square (the same as the app
/// icon). Fixed colours, so it stays Shiori's whatever the accent colour.
class ShioriLogo extends StatelessWidget {
  const ShioriLogo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LogoPainter()));
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size sz) {
    final s = sz.width / 1024;
    final r = RRect.fromRectAndRadius(Offset.zero & sz, Radius.circular(230 * s));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF5C61), Color(0xFFDB1A3D), Color(0xFF8C0833)],
          stops: [0, 0.55, 1],
        ).createShader(Offset.zero & sz),
    );
    const w = 430.0, h = 600.0, notch = 150.0, rad = 46.0;
    final x = (1024 - w) / 2, y = (1024 - h) / 2 - 10;
    final path = Path()
      ..moveTo((x + rad) * s, y * s)
      ..lineTo((x + w - rad) * s, y * s)
      ..arcToPoint(Offset((x + w) * s, (y + rad) * s), radius: Radius.circular(rad * s))
      ..lineTo((x + w) * s, (y + h) * s)
      ..lineTo((x + w / 2) * s, (y + h - notch) * s)
      ..lineTo(x * s, (y + h) * s)
      ..lineTo(x * s, (y + rad) * s)
      ..arcToPoint(Offset((x + rad) * s, y * s), radius: Radius.circular(rad * s))
      ..close();
    canvas.drawPath(path.shift(Offset(0, 14 * s)), Paint()..color = const Color(0x40000000));
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFF5F0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// One line of a [showQuickMenu]: null for a divider.
class QuickItem<T> {
  const QuickItem(this.value, this.label, {this.icon, this.enabled = true});
  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
}

/// A right-click menu that opens instantly (no animation), with short rows
/// and icons. Esc or a click outside closes it; arrows and Enter work too.
Future<T?> showQuickMenu<T>(BuildContext context, Offset at, List<QuickItem<T>?> items) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'menu',
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (c, _, _) => _QuickMenu<T>(at: at, items: items),
  );
}

class _QuickMenu<T> extends StatefulWidget {
  const _QuickMenu({required this.at, required this.items});
  final Offset at;
  final List<QuickItem<T>?> items;
  @override
  State<_QuickMenu<T>> createState() => _QuickMenuState<T>();
}

class _QuickMenuState<T> extends State<_QuickMenu<T>> {
  int hi = -1;
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  List<int> get _choosable => [
        for (final (i, it) in widget.items.indexed)
          if (it != null && it.enabled) i,
      ];

  @override
  Widget build(BuildContext context) {
    const rowH = 30.0;
    final h = widget.items.fold<double>(8, (a, it) => a + (it == null ? 9 : rowH));
    final screen = MediaQuery.of(context).size;
    const w = 240.0;
    final left = math.min(widget.at.dx, screen.width - w - 6).clamp(6.0, screen.width);
    final top = (widget.at.dy + h > screen.height - 6 ? widget.at.dy - h : widget.at.dy).clamp(6.0, screen.height);
    return Focus(
      focusNode: focus,
      autofocus: true,
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent) return KeyEventResult.ignored;
        final ch = _choosable;
        if (ch.isEmpty) return KeyEventResult.ignored;
        if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
          setState(() => hi = ch[(ch.indexOf(hi) + 1) % ch.length]);
        } else if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
          final k = ch.indexOf(hi);
          setState(() => hi = ch[(k <= 0 ? ch.length : k) - 1]);
        } else if ((e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter) && hi >= 0) {
          Navigator.pop(context, widget.items[hi]!.value);
        } else {
          return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
      child: Stack(children: [
        Positioned(
          left: left,
          top: top,
          width: w,
          child: Material(
            color: tk.raised,
            elevation: 10,
            shadowColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(lk.rControl + 2), side: BorderSide(color: tk.line)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final (i, it) in widget.items.indexed)
                  if (it == null)
                    Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 4), color: tk.line)
                  else
                    MouseRegion(
                      cursor: it.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
                      onEnter: (_) => setState(() => hi = it.enabled ? i : -1),
                      onExit: (_) => setState(() => hi = -1),
                      child: GestureDetector(
                        onTap: it.enabled ? () => Navigator.pop(context, it.value) : null,
                        child: Container(
                          height: rowH,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: hi == i ? tk.raised2 : null,
                            borderRadius: BorderRadius.circular(lk.rControl),
                          ),
                          child: Row(children: [
                            SizedBox(
                              width: 24,
                              child: it.icon == null ? null : Icon(it.icon, size: 16, color: it.enabled ? tk.sec : tk.faint),
                            ),
                            Expanded(
                              child: Text(it.label,
                                  style: ts(c: it.enabled ? tk.text : tk.faint), overflow: TextOverflow.ellipsis),
                            ),
                          ]),
                        ),
                      ),
                    ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
