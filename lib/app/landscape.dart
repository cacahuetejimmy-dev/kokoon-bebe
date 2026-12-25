import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fullscreen_io.dart' if (dart.library.js_interop) 'fullscreen_web.dart';
import 'theme.dart';

/// Disposition du téléphone couché.
enum LandLayout {
  /// Menu à gauche, titre et actions de l'écran à droite.
  sides,

  /// Tout du même côté, sous le pouce droit.
  thumb,

  /// Rien à l'écran : les deux côtés s'ouvrent depuis les bords.
  edges,
}

/// Mode paysage : l'appli occupe tout l'écran et range sur les côtés ce qui
/// est en haut et en bas quand le téléphone est debout.
abstract final class Land {
  /// `?paysage=1|2|3` compare les dispositions sur la version web.
  static LandLayout layout = switch (Uri.base.queryParameters['paysage']) {
    '2' => LandLayout.thumb,
    '3' => LandLayout.edges,
    _ => LandLayout.sides,
  };

  /// Côtés cachés ouverts en ce moment : ce qui flotte leur laisse la place.
  static final openSides = ValueNotifier<int>(0);

  static const railWidth = 84.0;
  static const panelWidth = 172.0;

  /// Téléphone couché (une tablette ou un ordinateur gardent l'autre vue).
  /// Le clavier ouvert ne change pas la taille lue ici.
  static bool of(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    return s.width > s.height && s.height < 500;
  }

  /// Largeurs occupées à gauche et à droite, pour ce qui flotte par-dessus.
  static (double, double) reserved(
    BuildContext context, {
    required bool shell,
  }) {
    if (!of(context)) return (0, 0);
    final p = MediaQuery.paddingOf(context);
    final rail = shell ? railWidth : 0.0;
    return switch (layout) {
      LandLayout.sides => (p.left + rail, p.right + panelWidth),
      LandLayout.thumb => (p.left, p.right + rail + panelWidth),
      LandLayout.edges => (p.left + 24, p.right + 24),
    };
  }

  /// Deux colonnes en paysage : [children] coupés à [at], ou un sur deux.
  static List<Widget> columns(
    BuildContext context,
    List<Widget> children, {
    int? at,
  }) {
    if (!of(context)) return children;
    // Petit téléphone : une seule colonne, sinon les cartes sont écrasées.
    final (l, r) = reserved(context, shell: true);
    if (MediaQuery.sizeOf(context).width - l - r < 540) return children;
    final a = <Widget>[], b = <Widget>[];
    for (final (i, c) in children.indexed) {
      ((at == null ? i.isEven : i < at) ? a : b).add(c);
    }
    Widget column(List<Widget> l) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: l,
      ),
    );
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [column(a), const SizedBox(width: 12), column(b)],
      ),
    ];
  }
}

/// Passe en plein écran quand le téléphone est couché, et rend les barres du
/// système quand il est redressé.
class LandscapeFullscreen extends StatefulWidget {
  const LandscapeFullscreen({super.key, required this.child});
  final Widget child;

  static const _key = 'paysage:pleinEcran';

  /// Bouton des côtés : le choix est gardé pour la prochaine rotation.
  static void toggle() {
    final on = !Fullscreen.active.value;
    Fullscreen.set(on);
    SharedPreferences.getInstance().then((p) => p.setBool(_key, on)).ignore();
  }

  @override
  State<LandscapeFullscreen> createState() => _LandscapeFullscreenState();
}

class _LandscapeFullscreenState extends State<LandscapeFullscreen> {
  bool? _land;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final land = Land.of(context);
    if (land == _land) return;
    final first = _land == null;
    _land = land;
    if (!Fullscreen.automatic || (first && !land)) return;
    if (land) {
      _enter().ignore();
    } else {
      Fullscreen.set(false);
    }
  }

  Future<void> _enter() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted || _land != true) return;
    if (p.getBool(LandscapeFullscreen._key) ?? true) Fullscreen.set(true);
  }

  @override
  void dispose() {
    if (Fullscreen.automatic) Fullscreen.set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Scaffold de tous les écrans. Debout : le Scaffold habituel. Couché : la
/// barre du haut, les onglets et les boutons passent dans un panneau latéral.
class KScaffold extends StatefulWidget {
  const KScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.side = const [],
    this.sideAction,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.backgroundColor,
  });
  final AppBar? appBar;
  final Widget body;

  /// Contenu du panneau en paysage ; remplace `appBar.bottom`.
  final List<Widget> side;

  /// Bouton principal du panneau ; remplace celui du bas de l'écran.
  final Widget? sideAction;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;

  @override
  State<KScaffold> createState() => _KScaffoldState();
}

class _KScaffoldState extends State<KScaffold> {
  /// Garde le défilement et les saisies quand on tourne le téléphone.
  final _body = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final body = KeyedSubtree(key: _body, child: widget.body);
    if (!Land.of(context)) {
      return Scaffold(
        appBar: widget.appBar,
        backgroundColor: widget.backgroundColor,
        floatingActionButton: widget.floatingActionButton,
        bottomNavigationBar: widget.bottomNavigationBar,
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      body: LandSide(
        right: true,
        width: Land.panelWidth,
        icon: Icons.more_horiz,
        label: 'Actions de l’écran',
        side: _panel(context),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            // L'en-tête n'est plus au-dessus de la liste.
            padding: EdgeInsets.only(top: widget.appBar == null ? 0 : 12),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final bar = widget.appBar;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final fg = bar?.foregroundColor ?? KColors.ink;
    final side = widget.side.isNotEmpty ? widget.side : [?bar?.bottom];
    return Material(
      color: bar?.backgroundColor ?? KColors.card,
      child: SafeArea(
        left: false,
        child: IconTheme.merge(
          data: IconThemeData(color: fg),
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - 16).clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (canPop) BackButton(color: fg),
                            const Spacer(),
                            _FullscreenButton(color: fg),
                          ],
                        ),
                        if (bar?.title case final t?)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontSize: 17,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                              child: t,
                            ),
                          ),
                        for (final w in side)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: w,
                          ),
                        if (bar?.actions case final a? when a.isNotEmpty)
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: a,
                          ),
                      ],
                    ),
                    if (widget.sideAction != null ||
                        widget.floatingActionButton != null ||
                        widget.bottomNavigationBar != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child:
                            widget.sideAction ??
                            widget.floatingActionButton ??
                            // Les marges prévues pour le bas de l'écran sont
                            // trop larges pour le panneau.
                            MediaQuery.removePadding(
                              context: context,
                              removeBottom: true,
                              removeRight: true,
                              child: widget.bottomNavigationBar!,
                            ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FullscreenButton extends StatelessWidget {
  const _FullscreenButton({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => !Fullscreen.supported
      ? const SizedBox(height: 40)
      : ValueListenableBuilder<bool>(
          valueListenable: Fullscreen.active,
          builder: (context, on, _) => IconButton(
            tooltip: on ? 'Quitter le plein écran' : 'Plein écran',
            onPressed: LandscapeFullscreen.toggle,
            icon: Icon(
              on ? Icons.fullscreen_exit : Icons.fullscreen,
              color: color,
            ),
          ),
        );
}

/// Un choix vient d'être fait dans le panneau : s'il est caché, il se range.
class _SideDone extends Notification {
  const _SideDone();
}

/// Pose [side] à gauche ou à droite de [child]. Avec [LandLayout.edges], le
/// côté est caché : une languette (toucher ou glisser) le fait venir.
class LandSide extends StatefulWidget {
  const LandSide({
    super.key,
    required this.right,
    required this.width,
    required this.icon,
    required this.label,
    required this.side,
    required this.child,
    this.closeOn,
  });
  final bool right;
  final double width;
  final IconData icon;
  final String label;
  final Widget side, child;

  /// Le côté caché se referme quand cette valeur change (onglet choisi).
  final Object? closeOn;

  @override
  State<LandSide> createState() => _LandSideState();
}

class _LandSideState extends State<LandSide> {
  /// Ouvert un instant à l'arrivée, pour montrer que le côté existe.
  bool _open = true;
  Timer? _peek;

  /// Déjà compté dans [Land.openSides].
  bool _counted = false;

  void _count() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final on = mounted && _open && Land.layout == LandLayout.edges;
      if (on == _counted) return;
      _counted = on;
      Land.openSides.value += on ? 1 : -1;
    });
  }

  @override
  void initState() {
    super.initState();
    _peek = Timer(const Duration(milliseconds: 1600), () => _set(false));
    _count();
  }

  @override
  void didUpdateWidget(LandSide old) {
    super.didUpdateWidget(old);
    if (old.closeOn != widget.closeOn) _open = false;
    _count();
  }

  void _set(bool open) {
    _peek?.cancel();
    if (!mounted || open == _open) return;
    setState(() => _open = open);
    _count();
  }

  @override
  void dispose() {
    _peek?.cancel();
    _count();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.right;
    final pad = MediaQuery.paddingOf(context);
    final width = widget.width + (r ? pad.right : pad.left);
    final line = BorderSide(color: KColors.line);
    final side = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          left: r ? line : BorderSide.none,
          right: r ? BorderSide.none : line,
        ),
      ),
      child: widget.side,
    );
    if (Land.layout != LandLayout.edges) {
      final inner = Expanded(
        key: const ValueKey('page'),
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: !r,
          removeRight: r,
          child: widget.child,
        ),
      );
      final box = SizedBox(width: width, child: side);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: r ? [inner, box] : [box, inner],
      );
    }
    void drag(DragUpdateDetails d) {
      if (d.delta.dx.abs() < 2) return;
      _set((d.delta.dx < 0) == r);
    }

    const time = Duration(milliseconds: 280);
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (_open)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _set(false),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.12)),
            ),
          ),
        AnimatedPositioned(
          duration: time,
          curve: Curves.easeOutCubic,
          top: 0,
          bottom: 0,
          width: width,
          left: r ? null : (_open ? 0 : -width),
          right: r ? (_open ? 0 : -width) : null,
          child: NotificationListener<_SideDone>(
            onNotification: (_) {
              _set(false);
              return true;
            },
            child: GestureDetector(onHorizontalDragUpdate: drag, child: side),
          ),
        ),
        AnimatedPositioned(
          duration: time,
          curve: Curves.easeOutCubic,
          top: 0,
          bottom: 0,
          width: 26,
          left: r ? null : (_open ? width : pad.left),
          right: r ? (_open ? width : pad.right) : null,
          child: Center(
            child: Semantics(
              button: true,
              label: widget.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _set(!_open),
                onHorizontalDragUpdate: drag,
                child: Container(
                  height: 84,
                  decoration: BoxDecoration(
                    color: KColors.accent,
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(r ? 14 : 0),
                      right: Radius.circular(r ? 0 : 14),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _open
                        ? (r ? Icons.chevron_right : Icons.chevron_left)
                        : widget.icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Onglets d'un écran, en colonne dans le panneau latéral. [select] nul :
/// suit le DefaultTabController de l'écran.
class SideTabs extends StatelessWidget {
  const SideTabs(this.labels, {super.key, this.index, this.select, this.wrap});
  final List<String> labels;
  final int? index;
  final ValueChanged<int>? select;

  /// Habille un onglet (cible d'une leçon).
  final Widget Function(int i, Widget tab)? wrap;

  @override
  Widget build(BuildContext context) {
    void done(int i, ValueChanged<int> go) {
      const _SideDone().dispatch(context);
      go(i);
    }

    if (select != null) return _list(index ?? 0, (i) => done(i, select!));
    final c = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => _list(c.index, (i) => done(i, c.animateTo)),
    );
  }

  Widget _list(int current, ValueChanged<int> go) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, l) in labels.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: (wrap ?? (_, w) => w)(
            i,
            Semantics(
              selected: i == current,
              button: true,
              child: Material(
                color: i == current ? KColors.accent : KColors.soft,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => go(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    child: Text(
                      l,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: i == current ? Colors.white : KColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Raccourci du panneau latéral.
class SideButton extends StatelessWidget {
  const SideButton(
    this.label, {
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  /// Fond plein (action principale).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color == null ? KColors.ink : Colors.white;
    return Material(
      color: color ?? KColors.soft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap == null
            ? null
            : () {
                const _SideDone().dispatch(context);
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w800, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
